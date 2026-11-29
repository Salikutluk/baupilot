import Foundation

/// D25: the role of a user is the highest of `bauherr` > `architekt` > `handwerker` among the team ids; the list
/// order does not matter and ids are compared case-sensitively. Ported from Android's `resolveRole`.
enum RoleResolution {
    private static let byRank: [Role] = [.bauherr, .architekt, .handwerker]

    static func resolve(teamIds: [String]) -> Role? {
        let ids = Set(teamIds)
        return byRank.first { ids.contains($0.rawValue) }
    }
}
