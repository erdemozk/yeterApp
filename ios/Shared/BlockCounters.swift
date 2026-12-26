import Foundation
import Security

/// How many messages Yeter has junked. Totals only, never message content.
///
/// The filter extension cannot write to the App Group container on a device, so
/// it writes to a keychain item in the App Group's access group instead. Whether
/// the filter sandbox allows that is undocumented and still being tested (see
/// STATS_DENEYI.md); the UserDefaults copy only works on the simulator. Because
/// both can stay at zero, the UI must never present zero as a fact.
struct BlockCounters: Codable, Equatable {
    var total = 0
    var byKeyword = 0
    var byML = 0
    var bySample = 0

    enum Source { case keyword, model, sample }

    mutating func add(_ source: Source) {
        total += 1
        switch source {
        case .keyword: byKeyword += 1
        case .model: byML += 1
        case .sample: bySample += 1
        }
    }

    // MARK: - Access

    static func read() -> BlockCounters {
        let keychain = (try? readKeychain()) ?? BlockCounters()
        let fallback = readDefaults()
        return keychain.total >= fallback.total ? keychain : fallback
    }

    /// Called by the filter extension for every junked message.
    static func record(_ source: Source) {
        do {
            var counters = try readKeychain()
            counters.add(source)
            let status = writeKeychain(counters)
            // The device experiment is read from this line in Console.app.
            NSLog("Yeter keychain counter write status: %d", status)
        } catch {
            // Writing now would replace the real totals with 1.
            NSLog("Yeter keychain counter read failed, not writing: %@", String(describing: error))
        }
        var fallback = readDefaults()
        fallback.add(source)
        writeDefaults(fallback)
    }

    static func reset() {
        SecItemDelete(query as CFDictionary)
        SharedStore.defaults?.removeObject(forKey: defaultsKey)
    }

    // MARK: - Keychain

    struct KeychainError: Error { let status: OSStatus }

    /// An App Group ID doubles as a keychain access group on iOS, so this needs
    /// no extra entitlement.
    private static let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "com.ozkokdev.yeter.stats",
        kSecAttrAccount as String: "blockCounters",
        kSecAttrAccessGroup as String: SharedStore.appGroup,
    ]

    /// Zero counters when nothing is stored yet; throws when it cannot tell.
    private static func readKeychain() throws -> BlockCounters {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        let status = SecItemCopyMatching(request as CFDictionary, &result)
        if status == errSecItemNotFound { return BlockCounters() }
        guard status == errSecSuccess, let data = result as? Data else { throw KeychainError(status: status) }
        return try JSONDecoder().decode(BlockCounters.self, from: data)
    }

    private static func writeKeychain(_ counters: BlockCounters) -> OSStatus {
        guard let data = try? JSONEncoder().encode(counters) else { return errSecParam }
        let status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        guard status == errSecItemNotFound else { return status }
        var item = query
        item[kSecValueData as String] = data
        // Messages arrive while the phone is locked, and counters never leave it.
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil)
    }

    // MARK: - UserDefaults fallback

    private static let defaultsKey = "blockCounters"

    private static func readDefaults() -> BlockCounters {
        guard let data = SharedStore.defaults?.data(forKey: defaultsKey) else { return BlockCounters() }
        return (try? JSONDecoder().decode(BlockCounters.self, from: data)) ?? BlockCounters()
    }

    private static func writeDefaults(_ counters: BlockCounters) {
        guard let data = try? JSONEncoder().encode(counters) else { return }
        SharedStore.defaults?.set(data, forKey: defaultsKey)
    }
}
