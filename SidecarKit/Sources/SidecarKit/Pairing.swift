import CryptoKit
import Foundation
import Network

/// Wi-Fi traffic is encrypted with TLS using a pre-shared key derived from a pairing code.
/// The Mac shows the code; the phone asks for it once and remembers it. A wrong code makes the
/// TLS handshake fail, so nobody on the network can watch the screen or send input without it.
public enum Pairing {
    /// Unambiguous characters only (no 0/O, 1/I/L), so the code is easy to read and type.
    static let alphabet = Array("23456789ABCDEFGHJKMNPQRSTUVWXYZ")

    /// A new random code like "K7QM-29XD" (8 characters, ~39 bits).
    public static func makeCode() -> String {
        var generator = SystemRandomNumberGenerator()
        let characters = (0..<8).map { _ in alphabet.randomElement(using: &generator)! }
        return String(characters[0..<4]) + "-" + String(characters[4..<8])
    }

    /// Uppercases and drops spaces/dashes, so "k7qm 29xd" and "K7QM-29XD" match.
    public static func normalize(_ code: String) -> String {
        code.uppercased().filter { alphabet.contains($0) }
    }

    public static func isPlausible(_ code: String) -> Bool {
        normalize(code).count == 8
    }

    /// TCP + TLS 1.2 PSK parameters for both ends of a Wi-Fi connection.
    public static func parameters(code: String) -> NWParameters {
        let tls = NWProtocolTLS.Options()
        let key = SymmetricKey(data: Data(normalize(code).utf8))
        let psk = Data(HMAC<SHA256>.authenticationCode(for: Data("sidecarmini-psk-v1".utf8), using: key))
        let identity = Data("sidecarmini".utf8)
        sec_protocol_options_add_pre_shared_key(tls.securityProtocolOptions,
                                                psk.withUnsafeBytes { DispatchData(bytes: $0) } as __DispatchData,
                                                identity.withUnsafeBytes { DispatchData(bytes: $0) } as __DispatchData)
        sec_protocol_options_append_tls_ciphersuite(tls.securityProtocolOptions,
                                                    tls_ciphersuite_t(rawValue: UInt16(TLS_PSK_WITH_AES_128_GCM_SHA256))!)
        return NWParameters(tls: tls, tcp: FramedConnection.tcpOptions())
    }
}
