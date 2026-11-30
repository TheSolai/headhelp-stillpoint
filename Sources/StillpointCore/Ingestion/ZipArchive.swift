import Foundation
import Compression

public enum ZipError: Error, LocalizedError {
    case notAZip, corrupt(String), unsupportedCompression(UInt16), entryNotFound(String)
    public var errorDescription: String? {
        switch self {
        case .notAZip: return "The file is not a valid ZIP/EPUB container."
        case .corrupt(let s): return "Corrupt archive: \(s)"
        case .unsupportedCompression(let m): return "Unsupported ZIP compression method \(m)."
        case .entryNotFound(let n): return "Missing archive entry: \(n)"
        }
    }
}

/// Minimal, dependency-free ZIP reader (stored + deflate) used for EPUB containers.
public struct ZipArchive {
    public struct Entry {
        public let path: String
        let method: UInt16
        let compressedSize: Int
        let uncompressedSize: Int
        let localHeaderOffset: Int
    }

    private let data: Data
    public private(set) var entries: [String: Entry] = [:]
    public var paths: [String] { Array(entries.keys).sorted() }

    public init(url: URL) throws { try self.init(data: Data(contentsOf: url, options: .mappedIfSafe)) }

    public init(data: Data) throws {
        self.data = data
        try parseCentralDirectory()
    }

    private func u16(_ o: Int) -> UInt16 {
        guard o + 2 <= data.count else { return 0 }
        return data.withUnsafeBytes { UInt16(littleEndian: $0.loadUnaligned(fromByteOffset: o, as: UInt16.self)) }
    }
    private func u32(_ o: Int) -> UInt32 {
        guard o + 4 <= data.count else { return 0 }
        return data.withUnsafeBytes { UInt32(littleEndian: $0.loadUnaligned(fromByteOffset: o, as: UInt32.self)) }
    }

    private mutating func parseCentralDirectory() throws {
        guard data.count >= 22 else { throw ZipError.notAZip }
        // Find End Of Central Directory record (search back over the max comment length).
        var eocd = -1
        let lower = max(0, data.count - 22 - 65_535)
        var i = data.count - 22
        while i >= lower {
            if u32(i) == 0x06054b50 { eocd = i; break }
            i -= 1
        }
        guard eocd >= 0 else { throw ZipError.notAZip }
        let count = Int(u16(eocd + 10))
        var offset = Int(u32(eocd + 16))
        for _ in 0..<count {
            guard offset + 46 <= data.count, u32(offset) == 0x02014b50 else { throw ZipError.corrupt("central directory") }
            let method = u16(offset + 10)
            let csize = Int(u32(offset + 20))
            let usize = Int(u32(offset + 24))
            let nameLen = Int(u16(offset + 28))
            let extraLen = Int(u16(offset + 30))
            let commentLen = Int(u16(offset + 32))
            let local = Int(u32(offset + 42))
            guard offset + 46 + nameLen <= data.count else { throw ZipError.corrupt("entry name") }
            let nameData = data.subdata(in: (offset + 46)..<(offset + 46 + nameLen))
            let name = String(data: nameData, encoding: .utf8) ?? String(decoding: nameData, as: UTF8.self)
            entries[name] = Entry(path: name, method: method, compressedSize: csize, uncompressedSize: usize, localHeaderOffset: local)
            offset += 46 + nameLen + extraLen + commentLen
        }
    }

    public func contains(_ path: String) -> Bool { entries[path] != nil }

    public func read(_ path: String) throws -> Data {
        guard let e = entries[path] ?? entries.first(where: { $0.key.lowercased() == path.lowercased() })?.value else {
            throw ZipError.entryNotFound(path)
        }
        let lo = e.localHeaderOffset
        guard u32(lo) == 0x04034b50 else { throw ZipError.corrupt("local header for \(path)") }
        let start = lo + 30 + Int(u16(lo + 26)) + Int(u16(lo + 28))
        guard start + e.compressedSize <= data.count else { throw ZipError.corrupt("entry bounds for \(path)") }
        let raw = data.subdata(in: start..<(start + e.compressedSize))
        switch e.method {
        case 0: return raw
        case 8: return try Self.inflate(raw, expectedSize: e.uncompressedSize)
        default: throw ZipError.unsupportedCompression(e.method)
        }
    }

    /// Raw DEFLATE decode using Apple's Compression framework (COMPRESSION_ZLIB is raw deflate).
    static func inflate(_ input: Data, expectedSize: Int) throws -> Data {
        if expectedSize == 0 { return Data() }
        var capacity = max(expectedSize, 64)
        for _ in 0..<3 {
            var out = Data(count: capacity)
            let written = out.withUnsafeMutableBytes { dst -> Int in
                input.withUnsafeBytes { src -> Int in
                    compression_decode_buffer(dst.bindMemory(to: UInt8.self).baseAddress!, capacity,
                                              src.bindMemory(to: UInt8.self).baseAddress!, input.count,
                                              nil, COMPRESSION_ZLIB)
                }
            }
            if written > 0 && written < capacity || written == expectedSize {
                out.count = written
                return out
            }
            capacity *= 4
        }
        throw ZipError.corrupt("inflate failed")
    }
}
