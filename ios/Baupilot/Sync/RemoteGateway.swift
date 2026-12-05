import Foundation

/// The remote tables and buckets as the sync engine sees them. Every error thrown is a `RemoteError`.
/// Rows are the raw JSON objects of the server, `$id` and `$updatedAt` included; `RowCodec` reads them.
protocol RemoteGateway: Sendable {
    /// `nil` only for a `row_not_found`.
    func getRow(table: SyncSchema.Table, id: String) async throws -> [String: WireJSON]?

    func upsertRow(table: SyncSchema.Table, id: String, data: [String: WireJSON]) async throws

    func listRows(table: SyncSchema.Table, queries: [String]) async throws -> [[String: WireJSON]]

    /// A `row_not_found` is handled as success by the engine.
    func deleteRow(table: SyncSchema.Table, id: String) async throws

    /// An existing file id (409) is success.
    func uploadFile(bucket: SyncSchema.Bucket, fileId: String, name: String, mime: String, url: URL) async throws

    /// M9 W9: the bytes of a stored file.
    func downloadFile(bucket: SyncSchema.Bucket, fileId: String) async throws -> Data

    func currentUserId() async throws -> String

    /// True when the session is authenticated as `userId` and `userId` has a live member row of `projectId`.
    func hasLiveMembership(projectId: String, userId: String) async throws -> Bool

    /// M9 S2 (R8): the server merges `data` (the stored row form) into its row with the field rule of `FieldMerge`
    /// (Function `merge-row`) and returns the merged row (with `$id`). `nil` when the function is not available (not
    /// deployed, refused, a bad answer): the caller then falls back to `getRow` + local merge + `upsertRow`. A network
    /// failure or an expired session throws as usual.
    func mergeRow(table: SyncSchema.Table, id: String, data: [String: WireJSON]) async throws -> [String: WireJSON]?
}

extension RemoteGateway {
    func mergeRow(table: SyncSchema.Table, id: String, data: [String: WireJSON]) async throws -> [String: WireJSON]? { nil }
}
