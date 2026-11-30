import Foundation

/// Locations of all on-device data. Everything lives under one directory in Application Support.
public struct DataPaths: Sendable {
    public let root: URL
    public var vault: URL { root.appendingPathComponent("Vault", isDirectory: true) }
    public var knowledge: URL { root.appendingPathComponent("Knowledge", isDirectory: true) }
    public var backups: URL { root.appendingPathComponent("Backups", isDirectory: true) }

    public init(root: URL) { self.root = root }

    public static var `default`: DataPaths {
        if let override = ProcessInfo.processInfo.environment["STILLPOINT_DATA_DIR"], !override.isEmpty {
            return DataPaths(root: URL(fileURLWithPath: override, isDirectory: true))
        }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return DataPaths(root: base.appendingPathComponent("Stillpoint", isDirectory: true))
    }

    public func ensureExists() throws {
        for dir in [root, vault, knowledge, backups] {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true,
                                                    attributes: [.posixPermissions: 0o700])
        }
    }
}

public enum IntegrityState: String, Codable, Sendable {
    case ok, missing, restoredFromBackup, corrupted
}

public struct IntegrityReport: Sendable, Identifiable {
    public var id: String { name }
    public let name: String
    public let state: IntegrityState
    public let bytes: Int
    public let detail: String?
}

/// Stores Codable values as individually encrypted files with atomic writes, automatic
/// last-known-good backups (`.bak`) and authenticated integrity verification on every read.
public final class EncryptedFileStore: @unchecked Sendable {
    public let directory: URL
    private let crypto: VaultCrypto
    private let fm = FileManager.default
    private let queue = DispatchQueue(label: "stillpoint.store")
    public static let fileExtension = "spv"

    public init(directory: URL, crypto: VaultCrypto) throws {
        self.directory = directory
        self.crypto = crypto
        try fm.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    }

    private func url(_ name: String) -> URL { directory.appendingPathComponent("\(name).\(Self.fileExtension)") }
    private func backupURL(_ name: String) -> URL { directory.appendingPathComponent("\(name).\(Self.fileExtension).bak") }

    private static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .epochSeconds
        return e
    }()
    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .epochSeconds
        return d
    }()

    public func save<T: Encodable>(_ value: T, name: String) throws {
        let plain = try Self.encoder.encode(value)
        let sealed = try crypto.seal(plain, purpose: name)
        try queue.sync {
            let target = url(name)
            if fm.fileExists(atPath: target.path) {
                // Keep the previous version only if it is itself valid (last-known-good).
                if let old = try? Data(contentsOf: target), (try? crypto.open(old, purpose: name)) != nil {
                    try? old.write(to: backupURL(name), options: .atomic)
                    try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: backupURL(name).path)
                }
            }
            try sealed.write(to: target, options: [.atomic])
            try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: target.path)
        }
    }

    /// Loads a value; returns nil when it was never written. Falls back to the backup if the
    /// primary file fails authentication, and repairs the primary from it.
    public func load<T: Decodable>(_ type: T.Type, name: String) throws -> T? {
        try queue.sync {
            let target = url(name)
            guard fm.fileExists(atPath: target.path) else {
                if let bak = try? Data(contentsOf: backupURL(name)),
                   let plain = try? crypto.open(bak, purpose: name) {
                    try? bak.write(to: target, options: .atomic)
                    return try Self.decoder.decode(T.self, from: plain)
                }
                return nil
            }
            do {
                let data = try Data(contentsOf: target)
                let plain = try crypto.open(data, purpose: name)
                return try Self.decoder.decode(T.self, from: plain)
            } catch {
                if let bak = try? Data(contentsOf: backupURL(name)),
                   let plain = try? crypto.open(bak, purpose: name),
                   let value = try? Self.decoder.decode(T.self, from: plain) {
                    // Quarantine the corrupt file and restore the last-known-good copy.
                    let quarantine = directory.appendingPathComponent("\(name).corrupt-\(Int(Date().timeIntervalSince1970))")
                    try? fm.moveItem(at: target, to: quarantine)
                    try? bak.write(to: target, options: .atomic)
                    return value
                }
                throw error
            }
        }
    }

    public func exists(_ name: String) -> Bool { fm.fileExists(atPath: url(name).path) }

    public func delete(_ name: String) {
        queue.sync {
            try? fm.removeItem(at: url(name))
            try? fm.removeItem(at: backupURL(name))
        }
    }

    public func names() -> [String] {
        let items = (try? fm.contentsOfDirectory(atPath: directory.path)) ?? []
        return items.filter { $0.hasSuffix(".\(Self.fileExtension)") }
            .map { String($0.dropLast(Self.fileExtension.count + 1)) }
            .sorted()
    }

    /// Verifies the authentication tag of every file (no decoding of contents needed).
    public func verifyAll() -> [IntegrityReport] {
        names().map { verify($0) }
    }

    public func verify(_ name: String) -> IntegrityReport {
        queue.sync {
            let target = url(name)
            guard let data = try? Data(contentsOf: target) else {
                return IntegrityReport(name: name, state: .missing, bytes: 0, detail: nil)
            }
            if (try? crypto.open(data, purpose: name)) != nil {
                return IntegrityReport(name: name, state: .ok, bytes: data.count, detail: nil)
            }
            if let bak = try? Data(contentsOf: backupURL(name)), (try? crypto.open(bak, purpose: name)) != nil {
                let quarantine = directory.appendingPathComponent("\(name).corrupt-\(Int(Date().timeIntervalSince1970))")
                try? fm.moveItem(at: target, to: quarantine)
                try? bak.write(to: target, options: .atomic)
                return IntegrityReport(name: name, state: .restoredFromBackup, bytes: bak.count,
                                       detail: "Primary copy failed authentication; restored last-known-good backup.")
            }
            return IntegrityReport(name: name, state: .corrupted, bytes: data.count,
                                   detail: "Authentication failed and no valid backup exists.")
        }
    }

    /// Raw encrypted bytes (for encrypted backup export).
    public func rawFiles() -> [String: Data] {
        var out: [String: Data] = [:]
        for n in names() { out[n] = try? Data(contentsOf: url(n)) }
        return out
    }

    public func writeRaw(_ data: Data, name: String) throws {
        _ = try crypto.open(data, purpose: name) // validate before accepting
        try data.write(to: url(name), options: .atomic)
    }
}

// MARK: - Rolling Background Encrypted Snapshot Manager

public struct VaultSnapshotInfo: Identifiable, Hashable, Sendable {
    public var id: String { url.lastPathComponent }
    public let url: URL
    public let createdAt: Date
    public let bytes: Int
    public let containerCount: Int
}

public final class VaultBackupManager: @unchecked Sendable {
    public let directory: URL
    private let crypto: VaultCrypto
    private let fm = FileManager.default
    private let queue = DispatchQueue(label: "stillpoint.backup")
    public static let snapshotExtension = "spvault"
    private static let purpose = "vault-snapshot"

    private struct SnapshotPayload: Codable {
        let createdAt: Date
        let files: [String: Data]
    }

    public init(directory: URL, crypto: VaultCrypto) throws {
        self.directory = directory
        self.crypto = crypto
        try fm.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    }

    /// Creates an AES-256-GCM encrypted snapshot of all containers in `store` and prunes older snapshots beyond `maxKeep`.
    @discardableResult
    public func createSnapshot(from store: EncryptedFileStore, maxKeep: Int = 12) throws -> VaultSnapshotInfo? {
        let files = store.rawFiles()
        guard !files.isEmpty else { return nil }
        let now = Date()
        let payload = SnapshotPayload(createdAt: now, files: files)
        let encoded = try JSONEncoder().encode(payload)
        let sealed = try crypto.seal(encoded, purpose: Self.purpose)

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let stamp = formatter.string(from: now)
        let target = directory.appendingPathComponent("stillpoint-\(stamp).\(Self.snapshotExtension)")

        try queue.sync {
            try sealed.write(to: target, options: .atomic)
            try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: target.path)
            pruneLocked(maxKeep: maxKeep)
        }
        return VaultSnapshotInfo(url: target, createdAt: now, bytes: sealed.count, containerCount: files.count)
    }

    public func listSnapshots() -> [VaultSnapshotInfo] {
        queue.sync {
            let items = (try? fm.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.creationDateKey, .fileSizeKey], options: [.skipsHiddenFiles])) ?? []
            return items
                .filter { $0.pathExtension == Self.snapshotExtension }
                .compactMap { url -> VaultSnapshotInfo? in
                    let attrs = try? fm.attributesOfItem(atPath: url.path)
                    let size = (attrs?[.size] as? Int) ?? 0
                    let date = (attrs?[.modificationDate] as? Date) ?? (attrs?[.creationDate] as? Date) ?? Date.distantPast
                    return VaultSnapshotInfo(url: url, createdAt: date, bytes: size, containerCount: 0)
                }
                .sorted { $0.createdAt > $1.createdAt }
        }
    }

    public func restoreSnapshot(at url: URL, into store: EncryptedFileStore) throws -> Int {
        let sealed = try Data(contentsOf: url)
        let plain = try crypto.open(sealed, purpose: Self.purpose)
        let payload = try JSONDecoder().decode(SnapshotPayload.self, from: plain)
        for (name, rawData) in payload.files {
            try store.writeRaw(rawData, name: name)
        }
        return payload.files.count
    }

    private func pruneLocked(maxKeep: Int) {
        let items = (try? fm.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.contentModificationDateKey], options: [.skipsHiddenFiles])) ?? []
        let snapshots = items.filter { $0.pathExtension == Self.snapshotExtension }
            .sorted {
                let d0 = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                let d1 = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                return d0 > d1
            }
        if snapshots.count > maxKeep {
            for old in snapshots.dropFirst(maxKeep) {
                try? fm.removeItem(at: old)
            }
        }
    }
}

extension JSONEncoder.DateEncodingStrategy {
    static let epochSeconds = JSONEncoder.DateEncodingStrategy.custom { date, encoder in
        var c = encoder.singleValueContainer()
        try c.encode(date.timeIntervalSince1970)
    }
}

extension JSONDecoder.DateDecodingStrategy {
    static let epochSeconds = JSONDecoder.DateDecodingStrategy.custom { decoder in
        let c = try decoder.singleValueContainer()
        return Date(timeIntervalSince1970: try c.decode(Double.self))
    }
}
