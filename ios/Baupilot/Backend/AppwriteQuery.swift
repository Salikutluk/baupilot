import Foundation

/// Appwrite query strings, the JSON the SDKs emit (Android SDK 25.2.0's Gson): key order `method`, `attribute`,
/// `values`, an absent key left out. Built by hand because `CanonicalJSON` would sort the keys.
enum AppwriteQuery {
    static func equal(_ attribute: String, _ value: String) -> String {
        compare("equal", attribute, value)
    }

    static func greaterThan(_ attribute: String, _ value: String) -> String {
        compare("greaterThan", attribute, value)
    }

    static func or(_ queries: [String]) -> String {
        logical("or", queries)
    }

    static func and(_ queries: [String]) -> String {
        logical("and", queries)
    }

    static func orderAsc(_ attribute: String) -> String {
        "{\"method\":\"orderAsc\",\"attribute\":\(string(attribute))}"
    }

    static func limit(_ count: Int) -> String {
        "{\"method\":\"limit\",\"values\":[\(count)]}"
    }

    private static func compare(_ method: String, _ attribute: String, _ value: String) -> String {
        "{\"method\":\"\(method)\",\"attribute\":\(string(attribute)),\"values\":[\(string(value))]}"
    }

    /// The values of `or` and `and` are the nested query objects themselves, not strings.
    private static func logical(_ method: String, _ queries: [String]) -> String {
        "{\"method\":\"\(method)\",\"values\":[\(queries.joined(separator: ","))]}"
    }

    private static func string(_ text: String) -> String {
        CanonicalJSON.encode(.string(text))
    }
}
