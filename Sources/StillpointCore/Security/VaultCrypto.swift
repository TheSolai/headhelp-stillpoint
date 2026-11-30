import Foundation
import CryptoKit

/// Errors raised by the vault encryption layer.
public enum VaultCryptoError: Error, LocalizedError, Equatable {
    case badHeader
    case unsupportedVersion(UInt8)
    case decryptionFailed
    case compressionFailed
    case keyUnavailable(String)

    public var errorDescription: String? {
        switch self {
        case .badHeader: return "The file is not a Stillpoint encrypted container."
        case .unsupportedVersion(let v): return "Unsupported container version \(v)."
        case .decryptionFailed: return "Decryption failed — the data was tampered with, corrupted, or encrypted with a different key."
        case .compressionFailed: return "Could not (de)compress the payload."
        case .keyUnavailable(let why): return "Encryption key unavailable: \(why)"
        }
    }
}

/// AES-256-GCM authenticated encryption with per-purpose HKDF sub-keys.
///
/// Container layout:  `"SPV1"` (4 bytes) | version (1) | flags (1) | AES-GCM combined box (nonce 12 | ciphertext | tag 16)
/// The *purpose* string (e.g. the file name) is bound as additional authenticated data, so an
/// encrypted file cannot be swapped for another one without detection.
public struct VaultCrypto: Sendable {
    public static let magic = Data("SPV1".utf8)
    public static let version: UInt8 = 1
    private static let flagCompressed: UInt8 = 0x01
    private static let salt = Data("com.stillpoint.vault.v1".utf8)

    private let masterKey: SymmetricKey

    public init(masterKey: SymmetricKey) {
        self.masterKey = masterKey
    }

    /// Derive an independent 256-bit key for a purpose (domain separation).
    public func subkey(for purpose: String) -> SymmetricKey {
        HKDF<SHA256>.deriveKey(inputKeyMaterial: masterKey,
                               salt: Self.salt,
                               info: Data(purpose.utf8),
                               outputByteCount: 32)
    }

    public func seal(_ plaintext: Data, purpose: String, compress: Bool = true) throws -> Data {
        var payload = plaintext
        var flags: UInt8 = 0
        if compress, plaintext.count > 256 {
            if let c = try? (plaintext as NSData).compressed(using: .lzfse) as Data, c.count < plaintext.count {
                payload = c
                flags |= Self.flagCompressed
            }
        }
        let box = try AES.GCM.seal(payload, using: subkey(for: purpose), authenticating: Data(purpose.utf8))
        guard let combined = box.combined else { throw VaultCryptoError.decryptionFailed }
        var out = Data()
        out.reserveCapacity(combined.count + 6)
        out.append(Self.magic)
        out.append(Self.version)
        out.append(flags)
        out.append(combined)
        return out
    }

    public func open(_ container: Data, purpose: String) throws -> Data {
        guard container.count > 6 + 28, container.prefix(4) == Self.magic else { throw VaultCryptoError.badHeader }
        let bytes = [UInt8](container.prefix(6))
        guard bytes[4] == Self.version else { throw VaultCryptoError.unsupportedVersion(bytes[4]) }
        let flags = bytes[5]
        let combined = container.subdata(in: (container.startIndex + 6)..<container.endIndex)
        let plain: Data
        do {
            let box = try AES.GCM.SealedBox(combined: combined)
            plain = try AES.GCM.open(box, using: subkey(for: purpose), authenticating: Data(purpose.utf8))
        } catch {
            throw VaultCryptoError.decryptionFailed
        }
        if flags & Self.flagCompressed != 0 {
            guard let d = try? (plain as NSData).decompressed(using: .lzfse) as Data else { throw VaultCryptoError.compressionFailed }
            return d
        }
        return plain
    }

    /// Generates a fresh random 256-bit key.
    public static func generateKey() -> SymmetricKey { SymmetricKey(size: .bits256) }

    /// SHA-256 hex digest helper (used for de-duplicating imported books and integrity manifests).
    public static func sha256Hex(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - Passphrase based encryption (for portable encrypted backups)

import CommonCrypto

public enum PassphraseCrypto {
    public static let rounds: UInt32 = 310_000

    public static func deriveKey(passphrase: String, salt: Data, rounds: UInt32 = rounds) throws -> SymmetricKey {
        var derived = [UInt8](repeating: 0, count: 32)
        let pw = Array(passphrase.utf8)
        let status = salt.withUnsafeBytes { saltPtr -> Int32 in
            CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2),
                                 pw.map { Int8(bitPattern: $0) }, pw.count,
                                 saltPtr.bindMemory(to: UInt8.self).baseAddress, salt.count,
                                 CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), rounds,
                                 &derived, derived.count)
        }
        guard status == kCCSuccess else { throw VaultCryptoError.keyUnavailable("PBKDF2 failed (\(status))") }
        return SymmetricKey(data: derived)
    }

    /// Layout: "SPBK" | salt(16) | VaultCrypto container
    public static func encrypt(_ data: Data, passphrase: String) throws -> Data {
        var salt = Data(count: 16)
        _ = salt.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, 16, $0.baseAddress!) }
        let key = try deriveKey(passphrase: passphrase, salt: salt)
        let sealed = try VaultCrypto(masterKey: key).seal(data, purpose: "backup")
        return Data("SPBK".utf8) + salt + sealed
    }

    public static func decrypt(_ data: Data, passphrase: String) throws -> Data {
        guard data.count > 20, data.prefix(4) == Data("SPBK".utf8) else { throw VaultCryptoError.badHeader }
        let salt = data.subdata(in: (data.startIndex + 4)..<(data.startIndex + 20))
        let key = try deriveKey(passphrase: passphrase, salt: salt)
        return try VaultCrypto(masterKey: key).open(data.subdata(in: (data.startIndex + 20)..<data.endIndex), purpose: "backup")
    }
}
