import Foundation
import Security

/// One generic-password item per account. Listing only requests the attributes.
struct Vault {
    let service: String
    init(service: String = "io.github.harshakvs.CodeSprig.totp.v1") { self.service = service }

    private func query(_ id: UUID? = nil) -> [String: Any] {
        var fields: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrSynchronizable as String: false
        ]
        if let id { fields[kSecAttrAccount as String] = id.uuidString }
        return fields
    }

    private func check(_ status: OSStatus) throws {
        if status != errSecSuccess { throw Issue("Keychain error (\(status)). Check that your login keychain is unlocked.") }
    }

    func list() throws -> [Account] {
        var fields = query()
        fields[kSecReturnAttributes as String] = true
        fields[kSecMatchLimit as String] = kSecMatchLimitAll
        var result: CFTypeRef?
        let status = SecItemCopyMatching(fields as CFDictionary, &result)
        if status == errSecItemNotFound { return [] }
        try check(status)
        guard let records = result as? [[String: Any]] else { throw Issue("Couldn’t read your list of accounts.") }
        return records.compactMap { attributes -> Account? in
            guard let raw = attributes[kSecAttrComment as String] as? String,
                  let account = try? JSONDecoder().decode(Account.self, from: Data(raw.utf8)),
                  attributes[kSecAttrAccount as String] as? String == account.id.uuidString,
                  (15...120).contains(account.period) else { return nil }
            return account
        }.sorted { $0.label.localizedStandardCompare($1.label) == .orderedAscending }
    }

    func add(_ item: Authenticator) throws {
        var fields = query(item.account.id)
        fields[kSecAttrLabel as String] = "CodeSprig · " + item.account.label
        fields[kSecAttrComment as String] = String(decoding: try JSONEncoder().encode(item.account), as: UTF8.self)
        fields[kSecValueData as String] = try JSONEncoder().encode(item)
        try check(SecItemAdd(fields as CFDictionary, nil))
    }

    func read(_ account: Account) throws -> Authenticator {
        var fields = query(account.id)
        fields[kSecReturnData as String] = true
        fields[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        try check(SecItemCopyMatching(fields as CFDictionary, &result))
        guard let raw = result as? Data,
              let item = try? JSONDecoder().decode(Authenticator.self, from: raw),
              item.account == account else { throw Issue("Account changed. Reopen CodeSprig and try again.") }
        return item
    }

    func delete(_ account: Account) throws {
        try check(SecItemDelete(query(account.id) as CFDictionary))
    }
}
