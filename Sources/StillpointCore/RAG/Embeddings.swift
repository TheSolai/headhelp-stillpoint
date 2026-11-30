import Foundation
import NaturalLanguage
import Accelerate

/// Produces L2-normalised dense vectors for text, entirely on-device.
public protocol TextEmbedder: AnyObject, Sendable {
    var identifier: String { get }
    var dimension: Int { get }
    func embed(_ text: String) throws -> [Float]
}

public enum EmbeddingError: Error, LocalizedError {
    case unavailable(String)
    public var errorDescription: String? {
        if case .unavailable(let s) = self { return "Embedding model unavailable: \(s)" }
        return nil
    }
}

enum VectorMath {
    static func normalize(_ v: inout [Float]) {
        var norm: Float = 0
        vDSP_svesq(v, 1, &norm, vDSP_Length(v.count))
        norm = sqrt(norm)
        guard norm > 1e-9 else { return }
        var inv = 1 / norm
        vDSP_vsmul(v, 1, &inv, &v, 1, vDSP_Length(v.count))
    }

    static func dot(_ a: [Float], _ b: [Float]) -> Float {
        var r: Float = 0
        vDSP_dotpr(a, 1, b, 1, &r, vDSP_Length(min(a.count, b.count)))
        return r
    }
}

/// Transformer-based contextual embeddings (NaturalLanguage `NLContextualEmbedding`, executed on the
/// Apple Neural Engine / GPU via Core ML), mean-pooled over tokens.
public final class ContextualEmbedder: TextEmbedder, @unchecked Sendable {
    public let identifier: String
    public let dimension: Int
    private let model: NLContextualEmbedding
    private let lock = NSLock()

    public init() throws {
        guard let m = NLContextualEmbedding(language: .english) else { throw EmbeddingError.unavailable("no contextual model for English") }
        guard m.hasAvailableAssets else { throw EmbeddingError.unavailable("contextual embedding assets not downloaded") }
        try m.load()
        model = m
        dimension = m.dimension
        identifier = "nl-contextual-\(m.modelIdentifier)-mean"
    }

    public func embed(_ text: String) throws -> [Float] {
        lock.lock(); defer { lock.unlock() }
        let result = try model.embeddingResult(for: text, language: .english)
        var sum = [Double](repeating: 0, count: dimension)
        var n = 0
        result.enumerateTokenVectors(in: text.startIndex..<text.endIndex) { vec, _ in
            vDSP.add(sum, vec, result: &sum)
            n += 1
            return true
        }
        var v = sum.map { Float($0 / Double(max(n, 1))) }
        VectorMath.normalize(&v)
        return v
    }
}

/// Classic sentence embedding (NaturalLanguage `NLEmbedding.sentenceEmbedding`).
public final class SentenceEmbedder: TextEmbedder, @unchecked Sendable {
    public let identifier = "nl-sentence-en"
    public let dimension: Int
    private let model: NLEmbedding
    private let lock = NSLock()

    public init() throws {
        guard let m = NLEmbedding.sentenceEmbedding(for: .english) else { throw EmbeddingError.unavailable("no sentence embedding") }
        model = m
        dimension = m.dimension
    }

    public func embed(_ text: String) throws -> [Float] {
        lock.lock(); defer { lock.unlock() }
        guard let v = model.vector(for: text) else { return [Float](repeating: 0, count: dimension) }
        var f = v.map(Float.init)
        VectorMath.normalize(&f)
        return f
    }
}

/// Deterministic feature-hashing embedder (unigrams + bigrams). Always available; used as last-resort
/// fallback and in tests.
public final class HashingEmbedder: TextEmbedder, @unchecked Sendable {
    public let identifier: String
    public let dimension: Int

    public init(dimension: Int = 512) {
        self.dimension = dimension
        self.identifier = "hashing-\(dimension)"
    }

    public func embed(_ text: String) throws -> [Float] {
        var v = [Float](repeating: 0, count: dimension)
        let toks = TextTokenizer.terms(text)
        func bucket(_ s: String) -> (Int, Float) {
            var h: UInt64 = 1469598103934665603
            for b in s.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
            return (Int(h % UInt64(dimension)), (h >> 63) == 0 ? 1 : -1)
        }
        for (i, t) in toks.enumerated() {
            let (b, s) = bucket(t); v[b] += s
            if i > 0 { let (b2, s2) = bucket(toks[i - 1] + "_" + t); v[b2] += 0.5 * s2 }
        }
        VectorMath.normalize(&v)
        return v
    }
}

/// Combines several embedders by concatenating their (normalised) vectors with weights.
public final class CompositeEmbedder: TextEmbedder, @unchecked Sendable {
    public let identifier: String
    public let dimension: Int
    private let parts: [(TextEmbedder, Float)]

    public init(_ parts: [(TextEmbedder, Float)]) {
        self.parts = parts
        dimension = parts.reduce(0) { $0 + $1.0.dimension }
        identifier = "composite[" + parts.map { "\($0.0.identifier)*\($0.1)" }.joined(separator: "+") + "]"
    }

    public func embed(_ text: String) throws -> [Float] {
        var out: [Float] = []
        out.reserveCapacity(dimension)
        for (e, w) in parts { out += try e.embed(text).map { $0 * w } }
        VectorMath.normalize(&out)
        return out
    }
}

public enum EmbedderFactory {
    /// Picks the best available on-device embedder.
    /// Defaults to `HashingEmbedder` (1024-d unigram+bigram feature hashing) for instant O(N) ingestion
    /// across large multi-book libraries, paired with BM25 in Reciprocal Rank Fusion.
    /// Override with STILLPOINT_EMBEDDER=hashing|sentence|contextual|composite.
    public static func best() -> TextEmbedder {
        let pref = ProcessInfo.processInfo.environment["STILLPOINT_EMBEDDER"] ?? "hashing-1024"
        switch pref {
        case "hashing": return HashingEmbedder(dimension: 512)
        case "hashing-1024": return HashingEmbedder(dimension: 1024)
        case "sentence": if let s = try? SentenceEmbedder() { return s }
        case "contextual": if let c = try? ContextualEmbedder() { return c }
        case "composite":
            let c = try? ContextualEmbedder()
            let s = try? SentenceEmbedder()
            if let c, let s { return CompositeEmbedder([(c, 1.0), (s, 1.0)]) }
            if let c { return c }
            if let s { return s }
        default:
            return HashingEmbedder(dimension: 1024)
        }
        return HashingEmbedder(dimension: 1024)
    }
}
