import Foundation

/// The `listRows` queries of one pull page: the project filter, the keyset on the VALUES of `$updatedAt` and `$id`
/// when a cursor is given, both orderings and the limit. It never emits `cursorAfter`: a document cursor follows its
/// row's current position, so a row updated or deleted between two drains would skip rows or fail.
/// Ported from Android's `backend/PullQuery.kt`.
struct PullQuery: PullQueryBuilder {
    private static let updatedAt = "$updatedAt"
    private static let id = "$id"

    func page(projectId: String, cursor: PullCursor?, limit: Int) -> [String] {
        var queries = [AppwriteQuery.equal("projectId", projectId)]
        if let cursor {
            queries.append(AppwriteQuery.or([
                AppwriteQuery.greaterThan(Self.updatedAt, cursor.updatedAt),
                AppwriteQuery.and([
                    AppwriteQuery.equal(Self.updatedAt, cursor.updatedAt),
                    AppwriteQuery.greaterThan(Self.id, cursor.id),
                ]),
            ]))
        }
        queries.append(AppwriteQuery.orderAsc(Self.updatedAt))
        queries.append(AppwriteQuery.orderAsc(Self.id))
        queries.append(AppwriteQuery.limit(limit))
        return queries
    }

    /// M10 S1: every readable projects row (row security leaves only the user's own projects).
    func projects(limit: Int) -> [String] {
        [AppwriteQuery.orderAsc(Self.id), AppwriteQuery.limit(limit)]
    }

    /// The member row of `userId` in `projectId` (unique index `projectId, userId`).
    static func member(projectId: String, userId: String) -> [String] {
        [
            AppwriteQuery.equal("projectId", projectId),
            AppwriteQuery.equal("userId", userId),
            AppwriteQuery.limit(1),
        ]
    }
}
