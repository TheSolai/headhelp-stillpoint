import Foundation

// MARK: - Highlight Color Palette

public enum HighlightColor: String, Codable, CaseIterable, Identifiable, Sendable {
    case amber
    case emerald
    case sky
    case rose
    case lavender

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .amber: return "Key Insight"
        case .emerald: return "Somatic / Practice"
        case .sky: return "Concept / Theory"
        case .rose: return "Personal Resonance"
        case .lavender: return "Question / Explore"
        }
    }

    public var colorName: String {
        switch self {
        case .amber: return "Amber"
        case .emerald: return "Emerald"
        case .sky: return "Sky"
        case .rose: return "Rose"
        case .lavender: return "Lavender"
        }
    }
}

// MARK: - Book Annotation (Highlights + Personal Notes + Cached AI Explanation)

public struct BookAnnotation: Codable, Identifiable, Hashable, Sendable {
    public var id = UUID()
    public var bookID: UUID
    public var bookTitle: String
    public var chapterTitle: String
    public var chunkIndex: Int
    public var pageLabel: String?
    /// Exact passage or selected substring highlighted by the user.
    public var highlightedText: String
    public var color: HighlightColor
    /// User's personal note / reflection attached to this passage.
    public var note: String
    /// Cached AI explanation for this passage or paragraph if requested.
    public var aiExplanation: String?
    public var isBookmarked: Bool
    public var createdAt = Date()
    public var updatedAt = Date()

    public init(
        id: UUID = UUID(),
        bookID: UUID,
        bookTitle: String = "",
        chapterTitle: String,
        chunkIndex: Int,
        pageLabel: String? = nil,
        highlightedText: String,
        color: HighlightColor = .amber,
        note: String = "",
        aiExplanation: String? = nil,
        isBookmarked: Bool = false
    ) {
        self.id = id
        self.bookID = bookID
        self.bookTitle = bookTitle
        self.chapterTitle = chapterTitle
        self.chunkIndex = chunkIndex
        self.pageLabel = pageLabel
        self.highlightedText = highlightedText
        self.color = color
        self.note = note
        self.aiExplanation = aiExplanation
        self.isBookmarked = isBookmarked
    }
}

// MARK: - Reading Progress & Chapter Structure

public struct BookReadingProgress: Codable, Hashable, Sendable {
    public var bookID: UUID
    public var currentChapterIndex: Int
    public var currentChunkIndex: Int
    public var completedChapterIndices: [Int]
    public var fontSize: Double
    public var lastReadAt: Date

    public init(
        bookID: UUID,
        currentChapterIndex: Int = 0,
        currentChunkIndex: Int = 0,
        completedChapterIndices: [Int] = [],
        fontSize: Double = 16
    ) {
        self.bookID = bookID
        self.currentChapterIndex = currentChapterIndex
        self.currentChunkIndex = currentChunkIndex
        self.completedChapterIndices = completedChapterIndices
        self.fontSize = fontSize
        self.lastReadAt = Date()
    }
}

public struct BookChapterSection: Identifiable, Hashable, Sendable {
    public var id: String { "\(index)-\(title)" }
    public let index: Int
    public let title: String
    public let startPage: String?
    public let chunks: [BookChunk]

    public var wordCount: Int {
        chunks.reduce(0) { $0 + $1.wordCount }
    }

    public var estimatedMinutes: Int {
        max(1, Int(ceil(Double(wordCount) / 210.0)))
    }

    public init(index: Int, title: String, startPage: String?, chunks: [BookChunk]) {
        self.index = index
        self.title = title
        self.startPage = startPage
        self.chunks = chunks
    }
}

// MARK: - AI Explanation Scope

public enum ExplanationScope: String, Codable, CaseIterable, Identifiable, Sendable {
    case paragraph
    case chapter
    case selection

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .paragraph: return "Paragraph Explanation"
        case .chapter: return "Chapter Summary & Key Takeaways"
        case .selection: return "Passage Deep-Dive"
        }
    }
}

public struct BookExplanationResult: Codable, Identifiable, Hashable, Sendable {
    public var id = UUID()
    public var bookID: UUID
    public var chapterTitle: String
    public var chunkIndex: Int?
    public var scope: ExplanationScope
    public var targetExcerpt: String
    public var explanationMarkdown: String
    public var keyTakeaways: [String]
    public var therapeuticPractice: String
    public var relatedCitations: [Citation]
    public var provider: String
    public var createdAt = Date()

    public init(
        bookID: UUID,
        chapterTitle: String,
        chunkIndex: Int?,
        scope: ExplanationScope,
        targetExcerpt: String,
        explanationMarkdown: String,
        keyTakeaways: [String],
        therapeuticPractice: String,
        relatedCitations: [Citation],
        provider: String
    ) {
        self.bookID = bookID
        self.chapterTitle = chapterTitle
        self.chunkIndex = chunkIndex
        self.scope = scope
        self.targetExcerpt = targetExcerpt
        self.explanationMarkdown = explanationMarkdown
        self.keyTakeaways = keyTakeaways
        self.therapeuticPractice = therapeuticPractice
        self.relatedCitations = relatedCitations
        self.provider = provider
    }
}
