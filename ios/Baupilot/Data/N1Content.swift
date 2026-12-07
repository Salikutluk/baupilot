import Foundation

/// M10 N1 (I-D32, Entscheidung des Nutzers vom 06.12.2026): the provisional inspection content of
/// `fixtures/n1-content.json`, laid over the fixture's `inspections`. Its checks join `byTrade.<trade>.checks` (a fixture
/// key is never replaced), and each guide's `fixtureRow` gets the guide's `route` where the fixture row says
/// `"route": null`. Texts and pixels of the fixture stay as they are; `patches` are proposals and are not applied.
/// Any shape error is a `RepositoryError.decoding` naming the N1 path. Port of Android's `N1Content.kt`.
nonisolated enum N1Content {
    static let resourceName = "n1-content"

    /// The bundled N1 file, or `nil` when the build carries none (then the app shows the fixture alone).
    static func bundled(_ bundle: Bundle = .main) -> Data? {
        bundle.url(forResource: resourceName, withExtension: "json").flatMap { try? Data(contentsOf: $0) }
    }

    /// The parsed file; an unreadable one is `.null`, which `overlay` rejects as `n1`.
    static func parse(_ data: Data) -> JSONValue {
        (try? JSONDecoder().decode(JSONValue.self, from: data)) ?? .null
    }

    static func overlay(_ inspections: JSONValue, _ n1: JSONValue) throws -> JSONValue {
        guard case let .object(root) = n1 else { throw RepositoryError.decoding("n1") }
        guard case .object = inspections else { throw RepositoryError.decoding("inspections") }
        guard case let .object(n1Inspections)? = root["inspections"] else { throw RepositoryError.decoding("n1.inspections") }
        guard case let .object(trades)? = n1Inspections["byTrade"] else {
            throw RepositoryError.decoding("n1.inspections.byTrade")
        }
        var result = inspections
        for tradeId in trades.keys.sorted() {
            guard case let .object(trade)? = trades[tradeId], case let .object(checks)? = trade["checks"] else {
                throw RepositoryError.decoding("n1.inspections.byTrade.\(tradeId).checks")
            }
            let path = ["byTrade", tradeId, "checks"]
            guard case let .object(existing)? = result.at(path) else {
                throw RepositoryError.decoding("inspections.\(path.joined(separator: "."))")
            }
            result = try result.replacing(path[...], with: .object(existing.merging(checks) { fixture, _ in fixture }))
        }

        guard case let .object(guides)? = root["inspectionGuides"] else { throw RepositoryError.decoding("n1.inspectionGuides") }
        for key in guides.keys.sorted() {
            let field = "n1.inspectionGuides.\(key)"
            guard case let .object(guide)? = guides[key] else { throw RepositoryError.decoding(field) }
            guard case let .string(route)? = guide["route"], case let .string(row)? = guide["fixtureRow"] else { continue }
            _ = try RouteParser.route(route, field: "\(field).route")
            let path = row.split(separator: ".", omittingEmptySubsequences: false).map(String.init) + ["route"]
            guard result.at(path) == .null else { throw RepositoryError.decoding("\(field).fixtureRow") }
            result = try result.replacing(path[...], with: .string(route))
        }
        return result
    }
}

private extension JSONValue {
    func child(_ key: String) -> JSONValue? {
        switch self {
        case let .object(members): return members[key]
        case let .array(values): return Int(key).flatMap { values.indices.contains($0) ? values[$0] : nil }
        default: return nil
        }
    }

    /// The value at `path` (object keys and array indices); `nil` when a step is missing.
    func at(_ path: [String]) -> JSONValue? {
        path.reduce(Optional(self)) { node, key in node?.child(key) }
    }

    /// A copy with `value` at `path`; every step but the last must exist.
    func replacing(_ path: ArraySlice<String>, with value: JSONValue) throws -> JSONValue {
        guard let key = path.first else { return value }
        let rest = path.dropFirst()
        switch self {
        case var .object(members):
            let child: JSONValue
            if rest.isEmpty {
                child = .null
            } else if let existing = members[key] {
                child = existing
            } else {
                throw RepositoryError.decoding("n1.fixtureRow")
            }
            members[key] = try child.replacing(rest, with: value)
            return .object(members)
        case var .array(values):
            guard let index = Int(key), values.indices.contains(index) else { throw RepositoryError.decoding("n1.fixtureRow") }
            values[index] = try values[index].replacing(rest, with: value)
            return .array(values)
        default:
            throw RepositoryError.decoding("n1.fixtureRow")
        }
    }
}
