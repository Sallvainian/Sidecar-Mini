import CryptoKit
import Foundation
import Network
import Security

/// One Mac's Wi-Fi key. It lives in iCloud Keychain, so every device signed into the same
/// Apple Account has it and trusts that Mac without any pairing step — like Sidecar.
/// The key is 256 random bits: a recorded Wi-Fi handshake can't be used to guess it.
public struct HostKey: Codable, Equatable {
    /// Stable ID of the Mac, advertised over Bonjour so devices pick the right key.
    public var hostID: String
    public var hostName: String
    public var secret: Data

    public init(hostID: String, hostName: String, secret: Data) {
        self.hostID = hostID
        self.hostName = hostName
        self.secret = secret
    }
}

public enum Trust {
    /// Shared by the Mac and iPhone apps (both declare it in their entitlements).
    static let accessGroup = "W778837A9L.com.frankcottone.sidecarmini.shared"
    static let service = "com.frankcottone.sidecarmini.hostkey"

    public static func makeSecret() -> Data {
        SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) }
    }

    /// Every Mac key that has synced to this device (including this Mac's own).
    public static func allHostKeys() -> [HostKey] {
        var query = baseQuery()
        query[kSecAttrSynchronizable] = kSecAttrSynchronizableAny
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitAll
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let items = result as? [Data] else { return [] }
        return items.compactMap { try? JSONDecoder().decode(HostKey.self, from: $0) }
    }

    /// Which keys to try for a Mac found on the network, in order. Its advertisement normally
    /// carries its ID, which picks out the one key. The ID is only a hint, though: a list entry
    /// can arrive without it (seen on an iPhone right after its USB cable was unplugged). Then
    /// every key is worth trying, because the handshake itself proves which one is right.
    public static func candidateKeys(forHostID hostID: String?, in keys: [HostKey]) -> [HostKey] {
        guard let hostID else { return keys }
        return keys.filter { $0.hostID == hostID }
    }

    /// This Mac's key, created and synced the first time.
    public static func hostKey(hostID: String, hostName: String) -> HostKey {
        if var existing = allHostKeys().first(where: { $0.hostID == hostID }) {
            if existing.hostName != hostName {
                existing.hostName = hostName
                save(existing)
            }
            return existing
        }
        return reset(hostID: hostID, hostName: hostName)
    }

    /// Replaces this Mac's key. Devices pick up the new one as iCloud Keychain syncs; any device
    /// that has left the Apple Account keeps only the old, now useless, key.
    @discardableResult
    public static func reset(hostID: String, hostName: String) -> HostKey {
        let key = HostKey(hostID: hostID, hostName: hostName, secret: makeSecret())
        save(key)
        return key
    }

    @discardableResult
    public static func save(_ key: HostKey) -> Bool {
        guard let data = try? JSONEncoder().encode(key) else { return false }
        var query = baseQuery()
        query[kSecAttrAccount] = key.hostID
        query[kSecAttrSynchronizable] = true
        var status = SecItemUpdate(query as CFDictionary, [kSecValueData: data] as CFDictionary)
        if status == errSecItemNotFound {
            query[kSecValueData] = data
            query[kSecAttrLabel] = "Sidecar Mini – \(key.hostName)"
            // Not "ThisDeviceOnly": the point is for it to sync.
            query[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlock
            status = SecItemAdd(query as CFDictionary, nil)
        }
        return status == errSecSuccess
    }

    private static func baseQuery() -> [CFString: Any] {
        [kSecClass: kSecClassGenericPassword,
         kSecAttrService: service,
         kSecAttrAccessGroup: accessGroup,
         kSecUseDataProtectionKeychain: true]
    }

    // MARK: - TLS

    /// Connecting side: prove we hold `key` (identity = the Mac's ID).
    public static func clientParameters(_ key: HostKey) -> NWParameters {
        parameters(keys: [key])
    }

    /// Listening side: accept any of `keys`; the connecting side's identity selects which must match.
    /// With no keys, a throwaway one makes every handshake fail.
    public static func serverParameters(_ keys: [HostKey]) -> NWParameters {
        parameters(keys: keys.isEmpty ? [HostKey(hostID: "none", hostName: "", secret: makeSecret())] : keys)
    }

    private static func parameters(keys: [HostKey]) -> NWParameters {
        let tls = NWProtocolTLS.Options()
        let options = tls.securityProtocolOptions
        for key in keys {
            sec_protocol_options_add_pre_shared_key(options,
                                                    key.secret.withUnsafeBytes { DispatchData(bytes: $0) } as __DispatchData,
                                                    Data(key.hostID.utf8).withUnsafeBytes { DispatchData(bytes: $0) } as __DispatchData)
        }
        // ECDHE-PSK: a fresh key exchange per connection (forward secrecy), authenticated by the PSK.
        sec_protocol_options_append_tls_ciphersuite(options,
                                                    tls_ciphersuite_t(rawValue: UInt16(TLS_ECDHE_PSK_WITH_CHACHA20_POLY1305_SHA256))!)
        sec_protocol_options_set_min_tls_protocol_version(options, .TLSv12)
        sec_protocol_options_set_max_tls_protocol_version(options, .TLSv12)
        return NWParameters(tls: tls, tcp: FramedConnection.tcpOptions())
    }
}
