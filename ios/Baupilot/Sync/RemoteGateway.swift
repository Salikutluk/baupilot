import Foundation

/// The remote tables and buckets as the sync engine sees them. Every error thrown is a `RemoteError`.
/// Rows are the raw JSON objects of the server, `$id` and `$updatedAt` included; `RowCodec` reads them.
protocol RemoteGateway: Sendable {
    /// `nil` only for a `row_not_found`.
    func getRow(table: SyncSchema.Table, id: String) async throws -> [String: WireJSON]?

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

    /// M9 S2 (R8), required since S1: the server merges `data` (the stored row form) into its row with the field rule of
    /// `FieldMerge` (Function `merge-row`), writes it with the project team's permissions and returns the merged row
    /// (with `$id`). A refusal, a missing function or an unreadable answer throws a `RemoteError`; there is no fallback.
    func mergeRow(table: SyncSchema.Table, id: String, data: [String: WireJSON]) async throws -> [String: WireJSON]
}
