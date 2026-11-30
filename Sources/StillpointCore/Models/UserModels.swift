import Foundation

// MARK: - Mood

public struct MoodCheckIn: Codable, Identifiable, Hashable, Sendable {
    public enum Context: String, Codable, Sendable { case standalone, journal, sessionStart, sessionEnd, homework }
    public var id = UUID()
    public var date = Date()
    /// 1 (very low) … 10 (very good)
    public var mood: Int
    /// Subjective Units of Distress, 0 (calm) … 10 (extreme)
    public var distress: Int
    /// 1 … 10
    public var energy: Int
    public var emotions: [String] = []
    public var bodySensations: [String] = []
    public var note: String = ""
    public var context: Context = .standalone

    public init(id: UUID = UUID(), date: Date = Date(), mood: Int, distress: Int, energy: Int = 5,
                emotions: [String] = [], bodySensations: [String] = [], note: String = "", context: Context = .standalone) {
        self.id = id; self.date = date; self.mood = mood; self.distress = distress; self.energy = energy
        self.emotions = emotions; self.bodySensations = bodySensations; self.note = note; self.context = context
    }
}

public enum EmotionCatalog {
    public static let emotions = ["Calm", "Hopeful", "Grateful", "Content", "Proud", "Connected",
                                  "Anxious", "Sad", "Angry", "Ashamed", "Guilty", "Lonely",
                                  "Overwhelmed", "Numb", "Irritable", "Afraid", "Tired", "Restless"]
    public static let sensations = ["Tight chest", "Racing heart", "Shallow breath", "Knot in stomach",
                                    "Tense shoulders", "Clenched jaw", "Heaviness", "Shaky", "Warmth",
                                    "Lightness", "Numbness", "Headache", "Grounded", "Relaxed"]
    public static let positive: Set<String> = ["Calm", "Hopeful", "Grateful", "Content", "Proud", "Connected", "Grounded", "Relaxed", "Warmth", "Lightness"]
}

// MARK: - Journal

public struct JournalEntry: Codable, Identifiable, Hashable, Sendable {
    public var id = UUID()
    public var createdAt = Date()
    public var updatedAt = Date()
    public var title: String = ""
    /// Rich text as RTF data (encrypted at rest with the rest of the vault).
    public var rtf: Data = Data()
    /// Plain text projection used for search, reflection and statistics.
    public var plainText: String = ""
    public var mood: Int? = nil
    public var emotions: [String] = []
    public var tags: [String] = []
    public var promptUsed: String? = nil
    public var reflection: String? = nil
    public var isFavorite = false

    public init(id: UUID = UUID(), createdAt: Date = Date(), title: String = "", plainText: String = "", rtf: Data = Data(),
                mood: Int? = nil, emotions: [String] = [], tags: [String] = []) {
        self.id = id; self.createdAt = createdAt; self.updatedAt = createdAt; self.title = title
        self.plainText = plainText; self.rtf = rtf; self.mood = mood; self.emotions = emotions; self.tags = tags
    }

    public var wordCount: Int { plainText.split { $0.isWhitespace || $0.isNewline }.count }
    public var displayTitle: String {
        if !title.trimmingCharacters(in: .whitespaces).isEmpty { return title }
        let first = plainText.split(separator: "\n").first.map(String.init) ?? ""
        return first.isEmpty ? "Untitled entry" : String(first.prefix(60))
    }
}

// MARK: - Chat

public struct Citation: Codable, Hashable, Identifiable, Sendable {
    public var id: String { "\(bookID.uuidString)-\(chunkIndex)" }
    public var bookID: UUID
    public var bookTitle: String
    public var author: String
    public var location: String
    public var excerpt: String
    public var chunkIndex: Int
    public var score: Double

    public init(bookID: UUID, bookTitle: String, author: String, location: String, excerpt: String, chunkIndex: Int, score: Double) {
        self.bookID = bookID; self.bookTitle = bookTitle; self.author = author; self.location = location
        self.excerpt = excerpt; self.chunkIndex = chunkIndex; self.score = score
    }

    public var shortReference: String {
        let a = author.isEmpty ? "" : " — \(author)"
        let l = location.isEmpty ? "" : ", \(location)"
        return "\(bookTitle)\(a)\(l)"
    }
}

public struct ChatMessage: Codable, Identifiable, Hashable, Sendable {
    public enum Role: String, Codable, Sendable { case user, assistant, system }
    public var id = UUID()
    public var role: Role
    public var text: String
    public var date = Date()
    public var citations: [Citation] = []
    public var provider: String? = nil
    public var safetyFlag: RiskLevel? = nil
    public var suggestedExerciseID: String? = nil
    public var followUpQuestions: [String] = []
    public var toolInvocations: [ChatToolInvocation] = []
    public var isPinned: Bool = false

    public init(id: UUID = UUID(), role: Role, text: String, date: Date = Date(), citations: [Citation] = [],
                provider: String? = nil, safetyFlag: RiskLevel? = nil, suggestedExerciseID: String? = nil,
                followUpQuestions: [String] = [], toolInvocations: [ChatToolInvocation] = [], isPinned: Bool = false) {
        self.id = id; self.role = role; self.text = text; self.date = date; self.citations = citations
        self.provider = provider; self.safetyFlag = safetyFlag; self.suggestedExerciseID = suggestedExerciseID
        self.followUpQuestions = followUpQuestions; self.toolInvocations = toolInvocations; self.isPinned = isPinned
    }
}

public struct ChatConversation: Codable, Identifiable, Hashable, Sendable {
    public var id = UUID()
    public var title: String = "New conversation"
    public var createdAt = Date()
    public var updatedAt = Date()
    public var messages: [ChatMessage] = []
    /// Rolling memory of older turns, maintained so long conversations fit the on-device context window.
    public var memorySummary: String = ""
    public var summarizedThroughIndex: Int = 0
    public var focus: TherapeuticFramework? = nil
    /// When non-nil, this conversation is dedicated to a specific book in the reader.
    public var scopedBookID: UUID? = nil
    /// Optional multi-book subset selection for comparative retrieval in Companion Chat.
    public var scopedBookIDs: Set<UUID> = []
    /// Opt-in flag allowing the Companion to include recent Journal titles/snippets in local context.
    public var includePersonalJournalContext: Bool = false

    public init(id: UUID = UUID(), title: String = "New conversation", focus: TherapeuticFramework? = nil, scopedBookID: UUID? = nil, scopedBookIDs: Set<UUID> = []) {
        self.id = id; self.title = title; self.focus = focus; self.scopedBookID = scopedBookID; self.scopedBookIDs = scopedBookIDs
    }
}

// MARK: - Frameworks

public enum TherapeuticFramework: String, Codable, CaseIterable, Identifiable, Sendable {
    case cbt, somatic, mindfulness, traumaInformed, artTherapy, complexPTSD
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .cbt: return "Cognitive Behavioral (CBT)"
        case .somatic: return "Somatic & Body-based"
        case .mindfulness: return "Mindfulness & Self-Compassion"
        case .traumaInformed: return "Trauma-Informed Stabilization"
        case .artTherapy: return "Creative & Art Therapy"
        case .complexPTSD: return "Complex PTSD Skills"
        }
    }
    public var shortTitle: String {
        switch self {
        case .cbt: return "CBT"
        case .somatic: return "Somatic"
        case .mindfulness: return "Mindfulness"
        case .traumaInformed: return "Stabilization"
        case .artTherapy: return "Art therapy"
        case .complexPTSD: return "C-PTSD"
        }
    }
    public var symbol: String {
        switch self {
        case .cbt: return "brain.head.profile"
        case .somatic: return "figure.mind.and.body"
        case .mindfulness: return "leaf"
        case .traumaInformed: return "shield.lefthalf.filled"
        case .artTherapy: return "paintpalette"
        case .complexPTSD: return "heart.text.square"
        }
    }
}

// MARK: - Sessions & course progress

public struct SessionRecord: Codable, Identifiable, Hashable, Sendable {
    public var id = UUID()
    public var courseID: String
    public var moduleID: String
    public var moduleTitle: String
    public var startedAt = Date()
    public var endedAt: Date? = nil
    public var plannedMinutes: Int
    public var activeSeconds: Int = 0
    public var completedStepIDs: [String] = []
    /// Free-text / worksheet responses keyed by "stepID" or "stepID.fieldID".
    public var responses: [String: String] = [:]
    /// PNG drawings created during art steps keyed by step ID.
    public var drawings: [String: Data] = [:]
    public var preMood: Int? = nil
    public var postMood: Int? = nil
    public var preDistress: Int? = nil
    public var postDistress: Int? = nil
    public var completed = false
    public var summary: String? = nil

    public init(courseID: String, moduleID: String, moduleTitle: String, plannedMinutes: Int) {
        self.courseID = courseID; self.moduleID = moduleID; self.moduleTitle = moduleTitle; self.plannedMinutes = plannedMinutes
    }

    public var distressChange: Int? {
        guard let a = preDistress, let b = postDistress else { return nil }
        return b - a
    }
}

public struct CourseProgress: Codable, Hashable, Sendable {
    public var courseID: String
    public var completedModuleIDs: [String] = []
    public var startedAt = Date()
    public var lastActivity = Date()

    public init(courseID: String) { self.courseID = courseID }
}

// MARK: - Homework

public struct HomeworkAssignment: Codable, Identifiable, Hashable, Sendable {
    public enum Status: String, Codable, CaseIterable, Sendable { case notStarted, inProgress, completed, skipped
        public var label: String {
            switch self { case .notStarted: return "Not started"; case .inProgress: return "In progress"; case .completed: return "Completed"; case .skipped: return "Skipped" }
        }
    }
    public enum Frequency: String, Codable, CaseIterable, Sendable { case once, daily, weekly
        public var label: String { switch self { case .once: return "Once"; case .daily: return "Daily"; case .weekly: return "Weekly" } }
    }
    public var id = UUID()
    public var title: String
    public var instructions: String
    public var framework: TherapeuticFramework
    public var sourceCourseID: String? = nil
    public var sourceModuleID: String? = nil
    public var assignedAt = Date()
    public var dueDate: Date
    public var frequency: Frequency = .once
    public var status: Status = .notStarted
    public var completedAt: Date? = nil
    public var completionCount: Int = 0
    public var targetCount: Int = 1
    public var notes: String = ""
    public var helpfulness: Int? = nil   // 1–5
    public var difficulty: Int? = nil    // 1–5
    public var feedback: String? = nil
    public var reminderEnabled = false

    public init(title: String, instructions: String, framework: TherapeuticFramework, dueDate: Date,
                frequency: Frequency = .once, targetCount: Int = 1, sourceCourseID: String? = nil, sourceModuleID: String? = nil) {
        self.title = title; self.instructions = instructions; self.framework = framework; self.dueDate = dueDate
        self.frequency = frequency; self.targetCount = max(1, targetCount)
        self.sourceCourseID = sourceCourseID; self.sourceModuleID = sourceModuleID
    }

    public func isOverdue(now: Date = Date()) -> Bool {
        (status == .notStarted || status == .inProgress) && dueDate < now
    }
}

// MARK: - Writing projects

public struct WritingProject: Codable, Identifiable, Hashable, Sendable {
    public var id = UUID()
    public var templateID: String
    public var title: String
    public var createdAt = Date()
    public var updatedAt = Date()
    public var responses: [String: String] = [:]
    public var aiReflections: [String: String] = [:]
    public var scratchpadNotes: String = ""
    public var totalFocusedSeconds: Int = 0
    public var currentPromptIndex: Int = 0
    public var reachedMilestones: [String] = []
    public var completed = false
    public var distressLog: [Int] = []
    public var closingReflectionResponses: [String: String]? = nil

    public init(templateID: String, title: String) { self.templateID = templateID; self.title = title }

    public var totalWords: Int {
        let promptWords = responses.values.reduce(0) { $0 + $1.split { $0.isWhitespace || $0.isNewline }.count }
        let noteWords = scratchpadNotes.split { $0.isWhitespace || $0.isNewline }.count
        return promptWords + noteWords
    }
}

// MARK: - Profile & settings

public enum AIMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case onDevice, offlineRetrieval, minimax
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .onDevice: return "Apple Intelligence (on-device)"
        case .offlineRetrieval: return "Library-only (no generative model)"
        case .minimax: return "MiniMax cloud (optional, opt-in)"
        }
    }
}

public struct UserProfile: Codable, Hashable, Sendable {
    public var name: String = ""
    public var goals: [String] = []
    public var preferredFrameworks: [TherapeuticFramework] = []
    public var onboardingComplete = false
    public var aiMode: AIMode = .onDevice
    public var minimaxModel: String = "MiniMax-M2"
    public var minimaxBaseURL: String = "https://api.minimax.io/v1"
    public var minimaxConsentGiven = false
    public var cloudShareProfileContext = false
    public var usageTrackingEnabled = true
    public var appLockEnabled = false
    public var crisisRegion: String = "US"
    public var dailyReminderEnabled = false
    public var responseLength: ResponseLength = .balanced
    public var clinicalStance: CompanionClinicalStance = .integrativeGuide
    public var readerPaperThemeRaw: String? = nil
    public var readerLineSpacing: Double? = nil
    public var readerMaxWidth: Double? = nil
    public var pinnedSidebarExerciseIDs: [String]? = nil
    public var personalityContextSummary: String? = nil
    /// Folders on this Mac that Stillpoint indexes for the user's own books.
    /// Stillpoint ships with no bundled content — this is the user's library, not ours.
    public var libraryFolders: [String] = []
    public var createdAt = Date()

    public init() {}

    /// Decoding is written out by hand rather than synthesised so that profiles written by an
    /// older build — which may be missing any of these keys — still load instead of throwing and
    /// silently resetting the user's settings.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        goals = try c.decodeIfPresent([String].self, forKey: .goals) ?? []
        preferredFrameworks = try c.decodeIfPresent([TherapeuticFramework].self, forKey: .preferredFrameworks) ?? []
        onboardingComplete = try c.decodeIfPresent(Bool.self, forKey: .onboardingComplete) ?? false
        aiMode = try c.decodeIfPresent(AIMode.self, forKey: .aiMode) ?? .onDevice
        minimaxModel = try c.decodeIfPresent(String.self, forKey: .minimaxModel) ?? "MiniMax-M2"
        minimaxBaseURL = try c.decodeIfPresent(String.self, forKey: .minimaxBaseURL) ?? "https://api.minimax.io/v1"
        minimaxConsentGiven = try c.decodeIfPresent(Bool.self, forKey: .minimaxConsentGiven) ?? false
        cloudShareProfileContext = try c.decodeIfPresent(Bool.self, forKey: .cloudShareProfileContext) ?? false
        usageTrackingEnabled = try c.decodeIfPresent(Bool.self, forKey: .usageTrackingEnabled) ?? true
        appLockEnabled = try c.decodeIfPresent(Bool.self, forKey: .appLockEnabled) ?? false
        crisisRegion = try c.decodeIfPresent(String.self, forKey: .crisisRegion) ?? "US"
        dailyReminderEnabled = try c.decodeIfPresent(Bool.self, forKey: .dailyReminderEnabled) ?? false
        responseLength = try c.decodeIfPresent(ResponseLength.self, forKey: .responseLength) ?? .balanced
        clinicalStance = try c.decodeIfPresent(CompanionClinicalStance.self, forKey: .clinicalStance) ?? .integrativeGuide
        readerPaperThemeRaw = try c.decodeIfPresent(String.self, forKey: .readerPaperThemeRaw)
        readerLineSpacing = try c.decodeIfPresent(Double.self, forKey: .readerLineSpacing)
        readerMaxWidth = try c.decodeIfPresent(Double.self, forKey: .readerMaxWidth)
        pinnedSidebarExerciseIDs = try c.decodeIfPresent([String].self, forKey: .pinnedSidebarExerciseIDs)
        personalityContextSummary = try c.decodeIfPresent(String.self, forKey: .personalityContextSummary)
        libraryFolders = try c.decodeIfPresent([String].self, forKey: .libraryFolders) ?? []
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }

    public enum ResponseLength: String, Codable, CaseIterable, Sendable {
        case brief, balanced, detailed
        public var wordTarget: Int { switch self { case .brief: return 90; case .balanced: return 170; case .detailed: return 280 } }
    }
}

// MARK: - API usage tracking

public struct UsageRecord: Codable, Identifiable, Hashable, Sendable {
    public var id = UUID()
    public var date = Date()
    public var provider: String
    public var model: String
    public var promptTokens: Int
    public var completionTokens: Int
    public var success: Bool
    public var feature: String

    public init(provider: String, model: String, promptTokens: Int, completionTokens: Int, success: Bool, feature: String) {
        self.provider = provider; self.model = model; self.promptTokens = promptTokens
        self.completionTokens = completionTokens; self.success = success; self.feature = feature
    }
}

// MARK: - 30-Day Soft-Delete Recovery Bin

public struct DeletedVaultItem: Codable, Identifiable, Hashable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case journalEntry = "Journal Entry"
        case writingProject = "Clinical Writing"
        case creativePiece = "Creative Piece"
    }

    public var id = UUID()
    public var kind: Kind
    public var title: String
    public var preview: String
    public var deletedAt = Date()
    public var journalEntry: JournalEntry?
    public var writingProject: WritingProject?
    public var creativePiece: CreativeWritingPiece?

    public init(journalEntry: JournalEntry) {
        self.kind = .journalEntry
        self.title = journalEntry.title.isEmpty ? "Untitled Journal Entry" : journalEntry.title
        self.preview = String(journalEntry.plainText.prefix(140))
        self.journalEntry = journalEntry
    }

    public init(writingProject: WritingProject) {
        self.kind = .writingProject
        self.title = writingProject.title
        self.preview = "\(writingProject.totalWords) words · \(writingProject.reachedMilestones.count) milestones"
        self.writingProject = writingProject
    }

    public init(creativePiece: CreativeWritingPiece) {
        self.kind = .creativePiece
        self.title = creativePiece.title
        self.preview = "\(creativePiece.form.shortTitle) · \(creativePiece.wordCount) words"
        self.creativePiece = creativePiece
    }
}
