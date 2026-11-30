import Foundation
import Security
import CryptoKit

public enum KeychainError: Error, LocalizedError {
    case unexpectedStatus(OSStatus)
    case invalidData

    public var errorDescription: String? {
        switch self {
        case .unexpectedStatus(let s):
            let msg = SecCopyErrorMessageString(s, nil) as String? ?? "OSStatus \(s)"
            return "Keychain error: \(msg)"
        case .invalidData: return "Keychain returned invalid data."
        }
    }
}

/// Thin, typed wrapper around the macOS Keychain (generic password items).
public enum Keychain {
    public static func read(service: String, account: String) throws -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        switch status {
        case errSecSuccess:
            guard let data = item as? Data else { throw KeychainError.invalidData }
            return data
        case errSecItemNotFound:
            return nil
        default:
            throw KeychainError.unexpectedStatus(status)
        }
    }

    public static func write(_ data: Data, service: String, account: String, label: String? = nil) throws {
        let base: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        let update: [String: Any] = [kSecValueData as String: data]
        let status = SecItemUpdate(base as CFDictionary, update as CFDictionary)
        if status == errSecItemNotFound {
            var add = base
            add[kSecValueData as String] = data
            add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            if let label { add[kSecAttrLabel as String] = label }
            add[kSecAttrDescription as String] = "Stillpoint secure item"
            let s2 = SecItemAdd(add as CFDictionary, nil)
            guard s2 == errSecSuccess else { throw KeychainError.unexpectedStatus(s2) }
        } else if status != errSecSuccess {
            throw KeychainError.unexpectedStatus(status)
        }
    }

    public static func delete(service: String, account: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw KeychainError.unexpectedStatus(status) }
    }
}

// MARK: - Master key providers

public protocol KeyProvider: AnyObject, Sendable {
    func masterKey() throws -> SymmetricKey
    func destroyKey() throws
}

/// Stores the 256-bit vault master key in the user's login Keychain. The key never touches disk in plaintext.
public final class KeychainKeyProvider: KeyProvider, @unchecked Sendable {
    public static let defaultService = "com.stillpoint.app.vault"
    private let service: String
    private let account: String
    private var cached: SymmetricKey?
    private let lock = NSLock()

    public init(service: String = KeychainKeyProvider.defaultService, account: String = "master-data-key") {
        self.service = service
        self.account = account
    }

    public func masterKey() throws -> SymmetricKey {
        lock.lock(); defer { lock.unlock() }
        if let cached { return cached }
        do {
            if let data = try Keychain.read(service: service, account: account) {
                guard data.count == 32 else { throw KeychainError.invalidData }
                let key = SymmetricKey(data: data)
                cached = key
                return key
            }
            let key = VaultCrypto.generateKey()
            let raw = key.withUnsafeBytes { Data($0) }
            try Keychain.write(raw, service: service, account: account, label: "Stillpoint vault master key")
            cached = key
            return key
        } catch {
            throw VaultCryptoError.keyUnavailable(error.localizedDescription)
        }
    }

    public func destroyKey() throws {
        lock.lock(); defer { lock.unlock() }
        cached = nil
        try Keychain.delete(service: service, account: account)
    }
}

/// In-memory key provider (tests / previews).
public final class StaticKeyProvider: KeyProvider, @unchecked Sendable {
    private var key: SymmetricKey
    public init(key: SymmetricKey = VaultCrypto.generateKey()) { self.key = key }
    public func masterKey() throws -> SymmetricKey { key }
    public func destroyKey() throws { key = VaultCrypto.generateKey() }
}

// MARK: - API key management

/// Stores third-party API credentials (e.g. MiniMax) in the Keychain. Values are additionally sealed
/// with the vault key (defence in depth), so a raw Keychain export alone does not reveal them.
public final class APIKeyStore: @unchecked Sendable {
    public static let defaultService = "com.stillpoint.app.apikeys"
    private let service: String
    private let crypto: VaultCrypto?

    public init(service: String = APIKeyStore.defaultService, crypto: VaultCrypto?) {
        self.service = service
        self.crypto = crypto
    }

    public func save(_ key: String, for provider: String) throws {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { try delete(provider); return }
        var data = Data(trimmed.utf8)
        if let crypto { data = try crypto.seal(data, purpose: "apikey.\(provider)", compress: false) }
        try Keychain.write(data, service: service, account: provider, label: "Stillpoint \(provider) API key")
    }

    public func load(_ provider: String) throws -> String? {
        guard let data = try Keychain.read(service: service, account: provider) else { return nil }
        if let crypto {
            let plain = try crypto.open(data, purpose: "apikey.\(provider)")
            return String(data: plain, encoding: .utf8)
        }
        return String(data: data, encoding: .utf8)
    }

    public func hasKey(_ provider: String) -> Bool { ((try? load(provider)) ?? nil) != nil }

    public func delete(_ provider: String) throws { try Keychain.delete(service: service, account: provider) }

    /// Masked representation for display, e.g. `sk-a…9F2c`.
    public static func mask(_ key: String) -> String {
        guard key.count > 8 else { return String(repeating: "•", count: key.count) }
        return "\(key.prefix(4))…\(key.suffix(4))"
    }
}
