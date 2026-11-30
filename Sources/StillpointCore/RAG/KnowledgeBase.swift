import Foundation
import Accelerate

public enum IngestStatus: String, Codable, Sendable {
    case queued, extracting, chunking, embedding, indexing, ready, failed
    public var label: String {
        switch self {
        case .queued: return "Queued"; case .extracting: return "Extracting text"; case .chunking: return "Chunking"
        case .embedding: return "Embedding on-device"; case .indexing: return "Indexing"; case .ready: return "Ready"; case .failed: return "Failed"
        }
    }
    public var isActive: Bool { ![.ready, .failed].contains(self) }
}

public struct BookRecord: Codable, Identifiable, Hashable, Sendable {
    public var id = UUID()
    public var title: String
    public var author: String
    public var format: BookFormat
    public var sourceFileName: String
    public var sourceHash: String
    public var importedAt = Date()
    public var status: IngestStatus = .queued
    public var progress: Double = 0
    public var chunkCount = 0
    public var wordCount = 0
    public var sectionCount = 0
    public var pageCount: Int? = nil
    public var embeddingModelID: String = ""
    public var errorMessage: String? = nil
    public var enabled = true
    public var isFoundational = false
    public var skippedSections: [String] = []

    public init(title: String, author: String, format: BookFormat, sourceFileName: String, sourceHash: String) {
        self.title = title; self.author = author; self.format = format; self.sourceFileName = sourceFileName; self.sourceHash = sourceHash
    }
}

struct StoredBook: Codable {
    var record: BookRecord
    var chunks: [BookChunk]
    var embeddingModelID: String
    var dimension: Int
    var vectors: Data   // Float32 little-endian, row-major chunks × dimension
}

public struct RetrievedPassage: Sendable, Hashable, Identifiable {
    public var id: String { "\(book.id.uuidString)-\(chunk.index)" }
    public let book: BookRecord
    public let chunk: BookChunk
    public var score: Double
    public var vectorScore: Double
    public var keywordScore: Double

    public func citation(excerptWords: Int = 60) -> Citation {
        let words = chunk.text.split(whereSeparator: { $0.isWhitespace })
        let excerpt = words.prefix(excerptWords).joined(separator: " ") + (words.count > excerptWords ? "…" : "")
        return Citation(bookID: book.id, bookTitle: book.title, author: book.author, location: chunk.location,
                        excerpt: excerpt, chunkIndex: chunk.index, score: score)
    }
}

public struct SearchOptions: Sendable {
    public var limit = 5
    public var bookIDs: Set<UUID>? = nil
    public var diversity: Double = 0.72      // MMR λ (1 = pure relevance)
    public var maxPerBook = 3
    public var vectorWeight = 1.0
    public var keywordWeight = 1.0
    public init(limit: Int = 5) { self.limit = limit }
}

/// The on-device knowledge base: ingestion, encrypted persistence, and hybrid (BM25 + dense vector)
/// retrieval with reciprocal-rank fusion and MMR diversification.
public actor KnowledgeBase {
    public typealias ProgressHandler = @Sendable (BookRecord) -> Void

    private let store: EncryptedFileStore
    private let embedder: TextEmbedder
    private let chunker: Chunker
    private var records: [UUID: BookRecord] = [:]
    private var order: [UUID] = []

    // In-memory search index over all ready+enabled books
    private var flatChunks: [(bookID: UUID, chunk: BookChunk)] = []
    private var perBookChunksCache: [UUID: [BookChunk]] = [:]
    private var perBookChaptersCache: [UUID: [BookChapterSection]] = [:]
    private var matrix: [Float] = []
    private var bm25 = BM25Index()
    private var dimension: Int
    private var indexDirty = true

    public var embedderIdentifier: String { embedder.identifier }

    public init(store: EncryptedFileStore, embedder: TextEmbedder, chunker: Chunker = Chunker()) {
        self.store = store
        self.embedder = embedder
        self.chunker = chunker
        self.dimension = embedder.dimension
    }

    // MARK: Library manifest

    public func load() throws {
        let list = (try? store.load([BookRecord].self, name: "library")) ?? []
        records = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
        order = list.map(\.id)
        // Interrupted ingests are marked failed so the user can retry.
        for id in order where records[id]!.status.isActive {
            records[id]!.status = .failed
            records[id]!.errorMessage = "Processing was interrupted. Choose Re-index to retry."
        }
        indexDirty = true
        try rebuildIndex()
    }

    public func allBooks() -> [BookRecord] { order.compactMap { records[$0] } }
    public func book(_ id: UUID) -> BookRecord? { records[id] }
    public var chunkCount: Int { flatChunks.count }

    private func saveManifest() throws { try store.save(allBooks(), name: "library") }

    // MARK: Ingestion

    /// Imports a document. Heavy work (extraction, chunking, embedding) runs off the actor so searches stay responsive.
    @discardableResult
    public func ingest(url: URL, foundational: Bool = false, progress: ProgressHandler? = nil) async throws -> BookRecord {
        let data = try Data(contentsOf: url, options: .mappedIfSafe)
        let hash = VaultCrypto.sha256Hex(data)
        if let existing = records.values.first(where: { $0.sourceHash == hash }), existing.status == .ready {
            return existing
        }
        let parsed = FilenameMetadata.parse(url.lastPathComponent)
        var record = records.values.first(where: { $0.sourceHash == hash })
            ?? BookRecord(title: parsed.title, author: parsed.author ?? "", format: BookFormat.detect(url), sourceFileName: url.lastPathComponent, sourceHash: hash)
        record.isFoundational = record.isFoundational || foundational
        record.status = .extracting
        record.progress = 0.02
        record.errorMessage = nil
        upsert(record); progress?(record)
        try? saveManifest()

        let embedder = self.embedder
        let chunker = self.chunker
        do {
            // Extraction
            let doc = try await Task.detached(priority: .userInitiated) { try DocumentExtractor.extract(url: url) }.value
            record.title = doc.title
            record.author = doc.author
            record.wordCount = doc.wordCount
            record.sectionCount = doc.sections.count
            record.pageCount = doc.pageCount
            record.skippedSections = doc.skippedSections
            record.status = .chunking
            record.progress = 0.15
            upsert(record); progress?(record)

            let chunks = await Task.detached(priority: .userInitiated) { chunker.chunk(doc) }.value
            guard !chunks.isEmpty else { throw ExtractionError.empty }
            record.chunkCount = chunks.count
            record.status = .embedding
            record.progress = 0.2
            upsert(record); progress?(record)

            // Embedding (on-device, ANE/GPU via NaturalLanguage/Core ML)
            let snapshot = record
            let vectors: [Float] = try await Task.detached(priority: .userInitiated) {
                var out: [Float] = []
                out.reserveCapacity(chunks.count * embedder.dimension)
                var lastReport = Date.distantPast
                for (i, c) in chunks.enumerated() {
                    try Task.checkCancellation()
                    let text = (c.section.isEmpty ? "" : c.section + ". ") + c.text
                    out += try embedder.embed(text)
                    if Date().timeIntervalSince(lastReport) > 0.25 {
                        lastReport = Date()
                        var r = snapshot
                        r.progress = 0.2 + 0.75 * Double(i + 1) / Double(chunks.count)
                        progress?(r)
                    }
                }
                return out
            }.value

            record.status = .indexing
            record.progress = 0.97
            record.embeddingModelID = embedder.identifier
            upsert(record); progress?(record)

            record.status = .ready
            record.progress = 1
            let stored = StoredBook(record: record, chunks: chunks, embeddingModelID: embedder.identifier,
                                    dimension: embedder.dimension, vectors: vectors.withUnsafeBufferPointer { Data(buffer: $0) })
            try store.save(stored, name: "book-\(record.id.uuidString)")
            upsert(record)
            try saveManifest()
            indexDirty = true
            try rebuildIndex()
            progress?(record)
            return record
        } catch {
            record.status = .failed
            record.errorMessage = error.localizedDescription
            upsert(record)
            try? saveManifest()
            progress?(record)
            throw error
        }
    }

    private func upsert(_ r: BookRecord) {
        if records[r.id] == nil { order.append(r.id) }
        records[r.id] = r
    }

    public func delete(_ id: UUID) throws {
        records[id] = nil
        order.removeAll { $0 == id }
        store.delete("book-\(id.uuidString)")
        try saveManifest()
        indexDirty = true
        try rebuildIndex()
    }

    public func setEnabled(_ id: UUID, _ enabled: Bool) throws {
        guard var r = records[id] else { return }
        r.enabled = enabled
        records[id] = r
        try saveManifest()
        indexDirty = true
        try rebuildIndex()
    }

    public func rename(_ id: UUID, title: String, author: String) throws {
        guard var r = records[id] else { return }
        r.title = title; r.author = author
        records[id] = r
        try saveManifest()
    }

    /// Re-embeds a stored book with the current embedder (used after an embedding-model change).
    public func reembed(_ id: UUID, progress: ProgressHandler? = nil) async throws {
        guard var stored = try store.load(StoredBook.self, name: "book-\(id.uuidString)") else { return }
        let embedder = self.embedder
        let chunks = stored.chunks
        var r = records[id] ?? stored.record
        r.status = .embedding; r.progress = 0.2
        upsert(r); progress?(r)
        let vectors: [Float] = try await Task.detached {
            var out: [Float] = []
            for c in chunks { out += try embedder.embed((c.section.isEmpty ? "" : c.section + ". ") + c.text) }
            return out
        }.value
        r.status = .ready; r.progress = 1; r.embeddingModelID = embedder.identifier; r.errorMessage = nil
        stored.record = r
        stored.embeddingModelID = embedder.identifier
        stored.dimension = embedder.dimension
        stored.vectors = vectors.withUnsafeBufferPointer { Data(buffer: $0) }
        try store.save(stored, name: "book-\(id.uuidString)")
        upsert(r)
        try saveManifest()
        indexDirty = true
        try rebuildIndex()
        progress?(r)
    }

    /// Books whose stored vectors were produced by a different embedding model.
    public func booksNeedingReembed() -> [UUID] {
        allBooks().filter { $0.status == .ready && $0.embeddingModelID != embedder.identifier }.map(\.id)
    }

    // MARK: Index

    public func rebuildIndex() throws {
        guard indexDirty else { return }
        var flat: [(UUID, BookChunk)] = []
        var cache: [UUID: [BookChunk]] = [:]
        var mat: [Float] = []
        var bm = BM25Index()
        for id in order {
            guard let r = records[id], r.status == .ready else { continue }
            guard let stored = try store.load(StoredBook.self, name: "book-\(id.uuidString)") else { continue }
            cache[id] = stored.chunks
            guard r.enabled else { continue }
            let useVectors = stored.dimension == dimension
            let vecs: [Float] = stored.vectors.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
            for (i, c) in stored.chunks.enumerated() {
                flat.append((id, c))
                bm.add(c.section + " " + c.text)
                if useVectors, (i + 1) * dimension <= vecs.count {
                    mat.append(contentsOf: vecs[(i * dimension)..<((i + 1) * dimension)])
                } else {
                    mat.append(contentsOf: [Float](repeating: 0, count: dimension)) // keyword-only until re-embedded
                }
            }
        }
        bm.finalize()
        flatChunks = flat.map { (bookID: $0.0, chunk: $0.1) }
        perBookChunksCache = cache
        perBookChaptersCache.removeAll()
        matrix = mat
        bm25 = bm
        indexDirty = false
    }

    /// Full text of a chunk's neighbourhood (for "read more" in the UI).
    public func context(bookID: UUID, chunkIndex: Int, radius: Int = 1) throws -> [BookChunk] {
        let all = try chunks(for: bookID)
        let lo = max(0, chunkIndex - radius), hi = min(all.count - 1, chunkIndex + radius)
        guard lo <= hi, !all.isEmpty else { return [] }
        return Array(all[lo...hi])
    }

    /// Returns all chunks of a book in reading order (served from memory cache when loaded).
    public func chunks(for bookID: UUID) throws -> [BookChunk] {
        if let cached = perBookChunksCache[bookID] { return cached }
        guard let stored = try store.load(StoredBook.self, name: "book-\(bookID.uuidString)") else { return [] }
        perBookChunksCache[bookID] = stored.chunks
        return stored.chunks
    }

    /// Groups a book's chunks into ordered, reader-friendly chapters/sections.
    /// Tiny adjacent sections (<120 words) are coalesced when a book has >35 micro-sections so the
    /// Table of Contents stays clean and navigable.
    public func chapters(for bookID: UUID) throws -> [BookChapterSection] {
        if let cached = perBookChaptersCache[bookID] { return cached }
        let all = try chunks(for: bookID)
        guard !all.isEmpty else { return [] }

        var rawSections: [(title: String, chunks: [BookChunk])] = []
        var currentTitle = all[0].section.isEmpty ? "Chapter 1" : all[0].section
        var buffer: [BookChunk] = []

        for chunk in all {
            let secTitle = chunk.section.isEmpty ? currentTitle : chunk.section
            if secTitle != currentTitle && !buffer.isEmpty {
                rawSections.append((currentTitle, buffer))
                buffer = [chunk]
                currentTitle = secTitle
            } else {
                buffer.append(chunk)
            }
        }
        if !buffer.isEmpty {
            rawSections.append((currentTitle, buffer))
        }

        // If the book was split into many tiny micro-sections (e.g. single-page workbook sheets),
        // coalesce micro-sections (<90 words) with neighbors when total sections exceed 35.
        var coalesced: [(title: String, chunks: [BookChunk])] = []
        let shouldCoalesce = rawSections.count > 35
        for sec in rawSections {
            let secWords = sec.chunks.reduce(0) { $0 + $1.wordCount }
            if shouldCoalesce,
               let last = coalesced.last,
               let lastWords = Optional(last.chunks.reduce(0) { $0 + $1.wordCount }),
               (secWords < 75 && lastWords < 350) {
                coalesced[coalesced.count - 1].chunks.append(contentsOf: sec.chunks)
            } else {
                coalesced.append(sec)
            }
        }

        let sections = coalesced.enumerated().map { idx, item in
            BookChapterSection(
                index: idx,
                title: item.title,
                startPage: item.chunks.first?.pageLabel,
                chunks: item.chunks
            )
        }
        perBookChaptersCache[bookID] = sections
        return sections
    }

    // MARK: Hybrid search

    public func search(_ query: String, options: SearchOptions = SearchOptions()) throws -> [RetrievedPassage] {
        try rebuildIndex()
        let n = flatChunks.count
        guard n > 0, !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }
        let allowed: ((Int) -> Bool)? = options.bookIDs.map { ids in { ids.contains(self.flatChunks[$0].bookID) } }
        let pool = max(40, options.limit * 8)

        // Dense retrieval: one matrix-vector product on Accelerate (AMX/NEON).
        let q = try embedder.embed(query)
        var sims = [Float](repeating: 0, count: n)
        matrix.withUnsafeBufferPointer { m in
            q.withUnsafeBufferPointer { qp in
                sims.withUnsafeMutableBufferPointer { out in
                    vDSP_mmul(m.baseAddress!, 1, qp.baseAddress!, 1, out.baseAddress!, 1, vDSP_Length(n), 1, vDSP_Length(dimension))
                }
            }
        }
        var denseRanked = Array(0..<n)
        if let allowed { denseRanked = denseRanked.filter(allowed) }
        denseRanked = Array(denseRanked.sorted { sims[$0] > sims[$1] }.prefix(pool))

        // Sparse retrieval
        let sparse = bm25.search(query, limit: pool, allowed: allowed)
        let maxBM = sparse.first?.1 ?? 1

        // Reciprocal rank fusion
        var fused: [Int: Double] = [:]
        let k = 60.0
        for (rank, d) in denseRanked.enumerated() { fused[d, default: 0] += options.vectorWeight / (k + Double(rank + 1)) }
        var kwScore: [Int: Double] = [:]
        for (rank, (d, s)) in sparse.enumerated() {
            fused[d, default: 0] += options.keywordWeight / (k + Double(rank + 1))
            kwScore[d] = s / max(maxBM, 1e-9)
        }
        let candidates = fused.sorted { $0.value > $1.value }.prefix(pool).map(\.key)
        guard !candidates.isEmpty else { return [] }
        let maxFused = fused[candidates[0]] ?? 1

        // Maximal marginal relevance for diversity (+ per-book cap)
        var selected: [Int] = []
        var perBook: [UUID: Int] = [:]
        var remaining = candidates
        while selected.count < options.limit, !remaining.isEmpty {
            var bestIdx = 0
            var bestScore = -Double.infinity
            for (i, c) in remaining.enumerated() {
                let rel = (fused[c] ?? 0) / maxFused
                var redundancy = 0.0
                for s in selected { redundancy = max(redundancy, Double(dot(c, s))) }
                let mmr = options.diversity * rel - (1 - options.diversity) * redundancy
                if mmr > bestScore { bestScore = mmr; bestIdx = i }
            }
            let c = remaining.remove(at: bestIdx)
            let bid = flatChunks[c].bookID
            let cap = (options.bookIDs?.count == 1) ? max(options.limit, options.maxPerBook) : options.maxPerBook
            if perBook[bid, default: 0] >= cap { continue }
            perBook[bid, default: 0] += 1
            selected.append(c)
        }

        return selected.compactMap { idx in
            let fc = flatChunks[idx]
            guard let book = records[fc.bookID] else { return nil }
            return RetrievedPassage(book: book, chunk: fc.chunk, score: (fused[idx] ?? 0) / maxFused,
                                    vectorScore: Double(sims[idx]), keywordScore: kwScore[idx] ?? 0)
        }
    }

    private func dot(_ a: Int, _ b: Int) -> Float {
        var r: Float = 0
        matrix.withUnsafeBufferPointer { m in
            vDSP_dotpr(m.baseAddress! + a * dimension, 1, m.baseAddress! + b * dimension, 1, &r, vDSP_Length(dimension))
        }
        return r
    }

    public func integrityCheck() -> [IntegrityReport] { store.verifyAll() }
}
