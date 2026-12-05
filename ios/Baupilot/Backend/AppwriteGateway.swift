import Foundation

/// The `RemoteGateway` on `AppwriteHTTP`: TablesDB rows and Storage files. The queries come from `PullQuery`, the
/// column mapping is `RowCodec`. File names follow `<projectId>/photos/<photoId>.jpg`, `<projectId>/documents/<id>.pdf`
/// and `<projectId>/protocols/<id>.pdf`; the caller passes the name and it is sent as the stored file name.
/// Ported from Android's `backend/AppwriteGateway.kt`.
final class AppwriteGateway: RemoteGateway {
    /// Files of this size or more go up in chunks of this size (the SDKs' own).
    static let chunkSize = 5_242_880

    private let http: AppwriteHTTP

    init(http: AppwriteHTTP) {
        self.http = http
    }

    func getRow(table: SyncSchema.Table, id: String) async throws -> [String: WireJSON]? {
        do {
            return try await http.sendObject("GET", rowPath(table, id))
        } catch RemoteError.notFound {
            return nil
        }
    }

    func upsertRow(table: SyncSchema.Table, id: String, data: [String: WireJSON]) async throws {
        _ = try await http.send("PUT", rowPath(table, id), json: .object(["data": .object(data)]))
    }

    func listRows(table: SyncSchema.Table, queries: [String]) async throws -> [[String: WireJSON]] {
        let body = try await http.sendObject("GET", rowsPath(table), query: queries.map { ("queries[]", $0) })
        guard case let .array(items)? = body["rows"] else { return [] }
        return items.compactMap { if case let .object(members) = $0 { members } else { nil } }
    }

    func deleteRow(table: SyncSchema.Table, id: String) async throws {
        do {
            _ = try await http.send("DELETE", rowPath(table, id))
        } catch RemoteError.notFound {
            return
        }
    }

    func uploadFile(bucket: SyncSchema.Bucket, fileId: String, name: String, mime: String, url: URL) async throws {
        let file: Data
        do {
            file = try Data(contentsOf: url, options: .mappedIfSafe)
        } catch {
            throw RemoteError.permanent("Cannot read \(url.lastPathComponent)")
        }
        let path = "/storage/buckets/\(AppwriteHTTP.segment(bucket.rawValue))/files"
        do {
            if file.count < Self.chunkSize {
                try await uploadPart(path, fileId: fileId, name: name, mime: mime, bytes: file, headers: [:])
                return
            }
            var start = 0
            while start < file.count {
                let end = min(start + Self.chunkSize, file.count)
                var headers = ["Content-Range": "bytes \(start)-\(end - 1)/\(file.count)"]
                if start > 0 { headers["x-appwrite-id"] = fileId }
                try await uploadPart(path, fileId: fileId, name: name, mime: mime, bytes: file.subdata(in: start..<end), headers: headers)
                start = end
            }
        } catch RemoteError.conflict {
            return
        }
    }

    func downloadFile(bucket: SyncSchema.Bucket, fileId: String) async throws -> Data {
        try await http.send(
            "GET", "/storage/buckets/\(AppwriteHTTP.segment(bucket.rawValue))/files/\(AppwriteHTTP.segment(fileId))/download")
    }

    func currentUserId() async throws -> String {
        let user = try await http.currentUser()
        guard case let .string(id)? = user["$id"] else { throw RemoteError.permanent("Account has no id") }
        return id
    }

    func hasLiveMembership(projectId: String, userId: String) async throws -> Bool {
        guard try await currentUserId() == userId else { return false }
        let rows = try await listRows(table: .members, queries: PullQuery.member(projectId: projectId, userId: userId))
        return rows.contains { row in
            if case .bool(true)? = row["deleted"] { return false }
            return true
        }
    }

    // MARK: - paths and multipart

    private func rowsPath(_ table: SyncSchema.Table) -> String {
        "/tablesdb/\(AppwriteHTTP.segment(SyncSchema.databaseId))/tables/\(AppwriteHTTP.segment(table.rawValue))/rows"
    }

    private func rowPath(_ table: SyncSchema.Table, _ id: String) -> String {
        "\(rowsPath(table))/\(AppwriteHTTP.segment(id))"
    }

    private func uploadPart(
        _ path: String, fileId: String, name: String, mime: String, bytes: Data, headers: [String: String]
    ) async throws {
        let boundary = "baupilot-\(UUID().uuidString)"
        var body = Data()
        body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"fileId\"\r\n\r\n\(fileId)\r\n".utf8))
        let escaped = name.replacingOccurrences(of: "\"", with: "%22")
        body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"\(escaped)\"\r\nContent-Type: \(mime)\r\n\r\n".utf8))
        body.append(bytes)
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))
        var all = headers
        all["Content-Type"] = "multipart/form-data; boundary=\(boundary)"
        _ = try await http.send("POST", path, rawBody: body, headers: all)
    }
}
