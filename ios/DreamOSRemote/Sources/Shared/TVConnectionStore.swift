import Foundation
import Security

struct StoredTVConnection: Codable {
    let baseURL: URL
    let key: String
}

enum TVConnectionStore {
    private static let service = "com.dreamos.webmote.connection"
    private static let account = "paired-tv"

    @discardableResult
    static func save(baseURL: URL, key: String) -> Bool {
        guard let data = try? JSONEncoder().encode(StoredTVConnection(baseURL: baseURL, key: key)) else { return false }
        var query = baseQuery
        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemDelete(baseQuery as CFDictionary)
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    static func load() -> StoredTVConnection? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(StoredTVConnection.self, from: data)
    }

    static func clear() {
        SecItemDelete(baseQuery as CFDictionary)
    }

    private static var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }
}
