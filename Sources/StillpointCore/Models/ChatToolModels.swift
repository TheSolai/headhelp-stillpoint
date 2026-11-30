import Foundation

// MARK: - Agentic Chat Tool Definitions & Action Proposals

public enum ChatToolKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case searchLibrary
    case startBreathing
    case thoughtRecord
    case somaticCheckIn
    case assignHomework
    case saveJournalNote
    case startCourseModule
    case compareBooks
    case expressiveWrite
    case partsDialogue

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .searchLibrary: return "Deep Library Search"
        case .startBreathing: return "Interactive Breathing Pacer"
        case .thoughtRecord: return "CBT Thought Record Builder"
        case .somaticCheckIn: return "Somatic & SUDs Check-In"
        case .assignHomework: return "Create Homework Practice"
        case .saveJournalNote: return "Save to Encrypted Journal"
        case .startCourseModule: return "Guided Course Session"
        case .compareBooks: return "Multi-Book Comparison"
        case .expressiveWrite: return "Expressive Writing Sprint"
        case .partsDialogue: return "IFS Parts & Critic Check-In"
        }
    }

    public var slashCommand: String {
        switch self {
        case .searchLibrary: return "/search"
        case .startBreathing: return "/breathe"
        case .thoughtRecord: return "/cbt"
        case .somaticCheckIn: return "/checkin"
        case .assignHomework: return "/homework"
        case .saveJournalNote: return "/journal"
        case .startCourseModule: return "/session"
        case .compareBooks: return "/compare"
        case .expressiveWrite: return "/write"
        case .partsDialogue: return "/parts"
        }
    }

    public var symbol: String {
        switch self {
        case .searchLibrary: return "text.magnifyingglass"
        case .startBreathing: return "wind"
        case .thoughtRecord: return "brain.head.profile"
        case .somaticCheckIn: return "heart.text.square.fill"
        case .assignHomework: return "checkmark.seal.fill"
        case .saveJournalNote: return "book.closed.fill"
        case .startCourseModule: return "play.circle.fill"
        case .compareBooks: return "books.vertical.fill"
        case .expressiveWrite: return "timer"
        case .partsDialogue: return "person.2.wave.2.fill"
        }
    }

    public var summary: String {
        switch self {
        case .searchLibrary: return "Run a targeted hybrid vector + BM25 search across your 22 books"
        case .startBreathing: return "Launch an interactive breathing pacer (Coherent, Extended Exhale, Box, Sigh)"
        case .thoughtRecord: return "Open an interactive CBT Thought Record card right inside the chat"
        case .somaticCheckIn: return "Log your mood (1–10), SUDs distress (0–10), and body sensations inline"
        case .assignHomework: return "Turn the current insight into a tracked between-session homework practice"
        case .saveJournalNote: return "Save a structured reflection entry directly to your encrypted journal"
        case .startCourseModule: return "Recommend and launch the matching guided course session"
        case .compareBooks: return "Synthesize and contrast what multiple books in your library say on a topic"
        case .expressiveWrite: return "Open an inline Pennebaker expressive writing sprint card or launch Writing Studio"
        case .partsDialogue: return "Unblend from an active inner critic or protective part with an IFS dialogue widget"
        }
    }
}

/// A tool execution trace or interactive widget attached to a `ChatMessage`.
public struct ChatToolInvocation: Codable, Identifiable, Hashable, Sendable {
    public var id = UUID()
    public var kind: ChatToolKind
    public var title: String
    public var subtitle: String
    /// Payload fields used by interactive inline widgets (e.g. suggested homework title, breathing pattern, CBT thought, course/module IDs).
    public var parameters: [String: String]
    public var isCompleted: Bool

    public init(
        id: UUID = UUID(),
        kind: ChatToolKind,
        title: String,
        subtitle: String,
        parameters: [String: String] = [:],
        isCompleted: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.parameters = parameters
        self.isCompleted = isCompleted
    }
}
