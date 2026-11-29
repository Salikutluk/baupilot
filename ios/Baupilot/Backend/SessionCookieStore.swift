import Foundation
import Security

/// Where the Appwrite session lives between requests. The value is the `X-Fallback-Cookies` header text, a JSON
/// object such as `{"a_session_<projectId>":"<secret>"}`. URLSession's shared cookie storage is never used.
protocol SessionCookieStore: Sendable {
    func load() -> String?
    func save(_ cookie: String)
    func clear()
}

/// The session in the Keychain: `kSecClassGenericPassword`, service `de.baupilot.session`, readable after the first
/// unlock and never copied to another device.
///
/// `@unchecked Sendable` is justified here and nowhere else: the only state is two immutable strings, and every
/// Keychain call (`SecItem*`) is documented as thread-safe.
final class KeychainCookieStore: SessionCookieStore, @unchecked Sendable {
    static let service = "de.baupilot.session"

    private let account: String

    init(account: String = "appwrite-session") {
        self.account = account
    }

    func load() -> String? {
        var query = baseQuery()
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func save(_ cookie: String) {
        let data = Data(cookie.utf8)
        let update = SecItemUpdate(baseQuery() as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        guard update == errSecItemNotFound else { return }
        var add = baseQuery()
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(add as CFDictionary, nil)
    }

    func clear() {
        SecItemDelete(baseQuery() as CFDictionary)
    }

    private func baseQuery() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.service,
            kSecAttrAccount as String: account,
        ]
    }
}
