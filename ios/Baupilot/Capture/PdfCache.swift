import CryptoKit
import Foundation

/// M9 W9/W10: the local file of a document or protocol PDF. A file already on the device that matches the record's
/// SHA-256 is used as it is; otherwise it is downloaded from the `pdfs` bucket, checked (`%PDF-`, SHA-256) and kept
/// where the orphan sweep knows it (`projects/<id>/documents|protocols/<fileId>.pdf`). `nil` when the record names no
/// file, or (without a backend) when the file is not on the device. Throws a `RemoteError` when the download fails.
struct PdfCache: Sendable {
    let store: LocalStore
    let files: FileStore
    let remote: RemoteGateway?

    /// `id` is the document id, or for `.signedProtocol` the inspection id (the trade).
    func file(_ source: PdfSource, _ id: String) async throws -> URL? {
        guard let row = try await record(source, id), let fileId = LocalStore.string(row.fields["fileId"]) else { return nil }
        let sha = LocalStore.string(row.fields["fileSha256"])
        let target = try files.url(projectId: row.projectId, kind: source == .document ? .documents : .protocols, id: fileId)
        if let data = try? Data(contentsOf: target), sha == nil || Self.sha256(data) == sha { return target }
        guard let remote else { return nil }
        let bytes = try await remote.downloadFile(bucket: .pdfs, fileId: fileId)
        guard bytes.starts(with: Data("%PDF-".utf8)), sha == nil || Self.sha256(bytes) == sha else { return nil }
        try files.write(bytes, to: target)
        return target
    }

    /// Whether a record names a file (no download).
    func hasFile(_ source: PdfSource, _ id: String) async -> Bool {
        guard let row = try? await record(source, id) else { return false }
        return LocalStore.string(row.fields["fileId"]) != nil
    }

    private func record(_ source: PdfSource, _ id: String) async throws -> SyncRecord? {
        switch source {
        case .document:
            guard let row = try await store.record(table: .documents, id: id), !row.deleted else { return nil }
            return row
        case .resolvedReport:
            // UX3-2: made on the device by `RootActions`, never a stored file.
            return nil
        case .signedProtocol:
            // The newest protocol of the inspection; a second sign-off is refused, so there is normally one.
            guard let projectId = try await store.activeProjectId() else { return nil }
            return try await store.records(projectId: projectId, table: .protocols)
                .filter { !$0.deleted && LocalStore.string($0.fields["inspectionId"]) == id }
                .max { (LocalStore.string($0.fields["createdAt"]) ?? "") < (LocalStore.string($1.fields["createdAt"]) ?? "") }
        }
    }

    private static func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
