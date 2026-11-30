import Foundation
import SwiftUI
import StillpointCore

public enum StillpointTab: String, CaseIterable, Identifiable {
    case today
    case courses
    case reader
    case chat
    case journal
    case writing
    case discover
    case homework
    case library
    case progress

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .today: return "Today"
        case .courses: return "Courses"
        case .reader: return "Reader"
        case .chat: return "Companion"
        case .journal: return "Journal"
        case .writing: return "Writing"
        case .discover: return "Discover & Quizzes"
        case .homework: return "Homework"
        case .library: return "Library"
        case .progress: return "Progress"
        }
    }

    public var symbol: String {
        switch self {
        case .today: return "sun.max.fill"
        case .courses: return "book.pages.fill"
        case .reader: return "text.book.closed.fill"
        case .chat: return "bubble.left.and.bubble.right.fill"
        case .journal: return "book.closed.fill"
        case .writing: return "square.and.pencil"
        case .discover: return "circle.hexagongrid.fill"
        case .homework: return "checkmark.seal.fill"
        case .library: return "books.vertical.fill"
        case .progress: return "chart.xyaxis.line"
        }
    }
}

public struct ActiveSessionTarget: Identifiable, Hashable {
    public var id: String { "\(course.id)-\(module.id)" }
    public let course: Course
    public let module: CourseModule
}

@MainActor
public final class AppState: ObservableObject {
    // Core stores
    public let paths: DataPaths
    public let crypto: VaultCrypto
    public let vaultStore: EncryptedFileStore
    public let knowledgeStore: EncryptedFileStore
    public let backupManager: VaultBackupManager
    public let keyStore: APIKeyStore
    public let knowledgeBase: KnowledgeBase
    public let companion: TherapeuticCompanion

    // Navigation & active sheets
    @Published public var selectedTab: StillpointTab = .today
    @Published public var activeSession: ActiveSessionTarget?
    @Published public var activeQuickExercise: Exercise?
    @Published public var showingMoodCheckIn = false
    @Published public var showingCommandPalette = false
    @Published public var writingStudioOpenCreative = false
    @Published public var activeCreativePieceID: UUID? = nil
    private var chatGenerationTask: Task<Void, Never>? = nil

    // Encrypted user domain state
    @Published public var profile = UserProfile()
    @Published public var moodCheckIns: [MoodCheckIn] = []
    @Published public var journalEntries: [JournalEntry] = []
    @Published public var conversations: [ChatConversation] = []
    @Published public var activeConversationID: UUID?
    @Published public var sessionRecords: [SessionRecord] = []
    @Published public var courseProgress: [CourseProgress] = []
    @Published public var homeworkAssignments: [HomeworkAssignment] = []
    @Published public var writingProjects: [WritingProject] = []
    @Published public var creativeWritingPieces: [CreativeWritingPiece] = []
    @Published public var selfDiscoveryResults: [SelfDiscoveryResult] = []
    @Published public var holisticPortraitMarkdown: String = ""
    @Published public var holisticPortraitCitations: [Citation] = []
    @Published public var isSynthesizingPortrait = false
    @Published public var isAssistingCreativeWriting = false
    @Published public var isEvaluatingCreativeWriting = false
    @Published public var usageRecords: [UsageRecord] = []
    @Published public var recentlyDeletedItems: [DeletedVaultItem] = []

    // Book Reader, Annotations, Explanations & Per-Book Chat
    @Published public var activeReaderBookID: UUID?
    @Published public var activeReaderChapters: [BookChapterSection] = []
    @Published public var bookAnnotations: [BookAnnotation] = []
    @Published public var bookReadingProgress: [UUID: BookReadingProgress] = [:]
    @Published public var bookConversations: [UUID: ChatConversation] = [:]
    @Published public var bookExplanations: [BookExplanationResult] = []
    @Published public var activeExplanation: BookExplanationResult?
    @Published public var isExplainingPassage = false
    @Published public var streamingExplanation: String = ""
    @Published public var isGeneratingBookChat = false
    @Published public var streamingBookChatReply: String = ""

    // Knowledge base & AI status
    @Published public var books: [BookRecord] = []
    @Published public var ingestProgress: [UUID: BookRecord] = [:]
    @Published public var isIngestingFoundational = false
    @Published public var isGeneratingChat = false
    @Published public var streamingReply: String = ""
    @Published public var isReflectingJournal = false
    @Published public var integrityReports: [IntegrityReport] = []
    @Published public var availableSnapshots: [VaultSnapshotInfo] = []
    @Published public var lastBackupDate: Date? = nil
    @Published public var statusBanner: String?
    @Published public var errorMessage: String?
    private var hasUnsavedSnapshotChanges = false
    private var backgroundBackupTask: Task<Void, Never>? = nil

    public init(paths: DataPaths = .default, keyProvider: KeyProvider = KeychainKeyProvider()) {
        self.paths = paths
        try? paths.ensureExists()
        let key = (try? keyProvider.masterKey()) ?? VaultCrypto.generateKey()
        let crypto = VaultCrypto(masterKey: key)
        self.crypto = crypto
        self.vaultStore = try! EncryptedFileStore(directory: paths.vault, crypto: crypto)
        self.knowledgeStore = try! EncryptedFileStore(directory: paths.knowledge, crypto: crypto)
        self.backupManager = try! VaultBackupManager(directory: paths.backups, crypto: crypto)
        self.keyStore = APIKeyStore(crypto: crypto)
        let embedder = EmbedderFactory.best()
        self.knowledgeBase = KnowledgeBase(store: knowledgeStore, embedder: embedder)
        self.companion = TherapeuticCompanion(knowledgeBase: knowledgeBase, keyStore: keyStore)

        loadVault()
        refreshSnapshots()
        startBackgroundBackupScheduler()
        Task {
            await loadLibraryAndIngestFoundationalIfNeeded()
        }
    }

    // MARK: - Vault Persistence

    public func loadVault() {
        profile = (try? vaultStore.load(UserProfile.self, name: "profile")) ?? UserProfile()
        moodCheckIns = (try? vaultStore.load([MoodCheckIn].self, name: "moods")) ?? []
        journalEntries = (try? vaultStore.load([JournalEntry].self, name: "journals")) ?? []
        conversations = (try? vaultStore.load([ChatConversation].self, name: "conversations")) ?? []
        sessionRecords = (try? vaultStore.load([SessionRecord].self, name: "sessions")) ?? []
        courseProgress = (try? vaultStore.load([CourseProgress].self, name: "courseProgress")) ?? []
        homeworkAssignments = (try? vaultStore.load([HomeworkAssignment].self, name: "homework")) ?? []
        writingProjects = (try? vaultStore.load([WritingProject].self, name: "writingProjects")) ?? []
        creativeWritingPieces = (try? vaultStore.load([CreativeWritingPiece].self, name: "creativeWritingPieces")) ?? []
        selfDiscoveryResults = (try? vaultStore.load([SelfDiscoveryResult].self, name: "selfDiscoveryResults")) ?? []
        usageRecords = (try? vaultStore.load([UsageRecord].self, name: "usage")) ?? []
        let thirtyDaysAgo = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        recentlyDeletedItems = ((try? vaultStore.load([DeletedVaultItem].self, name: "recentlyDeleted")) ?? [])
            .filter { $0.deletedAt >= thirtyDaysAgo }

        bookAnnotations = (try? vaultStore.load([BookAnnotation].self, name: "bookAnnotations")) ?? []
        let progressList = (try? vaultStore.load([BookReadingProgress].self, name: "bookReadingProgress")) ?? []
        bookReadingProgress = Dictionary(uniqueKeysWithValues: progressList.map { ($0.bookID, $0) })
        let bookChats = (try? vaultStore.load([ChatConversation].self, name: "bookConversations")) ?? []
        bookConversations = Dictionary(uniqueKeysWithValues: bookChats.compactMap { c in
            guard let bid = c.scopedBookID else { return nil }
            return (bid, c)
        })
        bookExplanations = (try? vaultStore.load([BookExplanationResult].self, name: "bookExplanations")) ?? []

        integrityReports = vaultStore.verifyAll()

        if conversations.isEmpty {
            let welcome = ChatConversation(title: "Getting started with Stillpoint", focus: .traumaInformed)
            conversations = [welcome]
            saveConversations()
        }
        if activeConversationID == nil {
            activeConversationID = conversations.first?.id
        }
    }

    public func saveProfile() { try? vaultStore.save(profile, name: "profile"); hasUnsavedSnapshotChanges = true }
    public func saveMoods() { try? vaultStore.save(moodCheckIns, name: "moods"); hasUnsavedSnapshotChanges = true }
    public func saveJournals() { try? vaultStore.save(journalEntries, name: "journals"); hasUnsavedSnapshotChanges = true }
    public func saveConversations() { try? vaultStore.save(conversations, name: "conversations"); hasUnsavedSnapshotChanges = true }
    public func saveSessions() { try? vaultStore.save(sessionRecords, name: "sessions"); hasUnsavedSnapshotChanges = true }
    public func saveCourseProgress() { try? vaultStore.save(courseProgress, name: "courseProgress"); hasUnsavedSnapshotChanges = true }
    public func saveHomework() { try? vaultStore.save(homeworkAssignments, name: "homework"); hasUnsavedSnapshotChanges = true }
    public func saveWritingProjects() { try? vaultStore.save(writingProjects, name: "writingProjects"); hasUnsavedSnapshotChanges = true }
    public func saveCreativeWritingPieces() { try? vaultStore.save(creativeWritingPieces, name: "creativeWritingPieces"); hasUnsavedSnapshotChanges = true }
    public func saveSelfDiscoveryResults() { try? vaultStore.save(selfDiscoveryResults, name: "selfDiscoveryResults"); hasUnsavedSnapshotChanges = true }
    public func saveUsage() { try? vaultStore.save(usageRecords, name: "usage"); hasUnsavedSnapshotChanges = true }
    public func saveRecentlyDeleted() { try? vaultStore.save(recentlyDeletedItems, name: "recentlyDeleted"); hasUnsavedSnapshotChanges = true }
    public func saveBookAnnotations() { try? vaultStore.save(bookAnnotations, name: "bookAnnotations"); hasUnsavedSnapshotChanges = true }
    public func saveBookReadingProgress() { try? vaultStore.save(Array(bookReadingProgress.values), name: "bookReadingProgress"); hasUnsavedSnapshotChanges = true }
    public func saveBookConversations() { try? vaultStore.save(Array(bookConversations.values), name: "bookConversations"); hasUnsavedSnapshotChanges = true }
    public func saveBookExplanations() { try? vaultStore.save(bookExplanations, name: "bookExplanations"); hasUnsavedSnapshotChanges = true }

    // MARK: - Knowledge Base & Foundational Books

    public func loadLibraryAndIngestFoundationalIfNeeded() async {
        try? await knowledgeBase.load()
        books = await knowledgeBase.allBooks()

        if activeReaderBookID == nil, let firstReady = books.first(where: { $0.status == .ready }) {
            await loadBookIntoReader(firstReady.id)
        }

        await indexLibraryFolders()
    }

    /// Indexes every supported document found in the user's registered library folders.
    /// Books already present in the knowledge base are skipped, so this is safe to call
    /// on every launch and after every folder change.
    public func indexLibraryFolders() async {
        let existingNames = Set(books.filter { $0.status == .ready }.map(\.sourceFileName))
        let missingURLs = FoundationalLibrary.availableURLs(registered: profile.libraryFolders)
            .filter { !existingNames.contains($0.lastPathComponent) }
        if !missingURLs.isEmpty {
            await importBooks(urls: missingURLs, foundational: true)
        }
    }

    /// Registers a folder of the user's own books and indexes it straight away.
    public func addLibraryFolder(_ url: URL) {
        let path = url.standardizedFileURL.path
        guard !profile.libraryFolders.contains(path) else { return }
        profile.libraryFolders.append(path)
        saveProfile()
        statusBanner = "Added library folder — indexing"
        Task { await indexLibraryFolders() }
    }

    /// Removes a library folder. Books already indexed are kept in the library until the user
    /// removes them explicitly from the Library tab.
    public func removeLibraryFolder(_ path: String) {
        profile.libraryFolders.removeAll { $0 == path }
        saveProfile()
    }

    public func availableLibraryFolders() -> [URL] {
        FoundationalLibrary.libraryFolders(registered: profile.libraryFolders)
    }

    // MARK: - Free Library

    /// Resources currently being fetched or installed.
    @Published public var installingFreeResources: Set<String> = []
    /// Resource identifiers that are already in the knowledge base.
    @Published public var installedFreeResourceIDs: Set<String> = []

    /// Installs one resource from the free library.
    ///
    /// Bundled texts are copied straight out of the app. The rest are fetched from the
    /// publisher's own repository — the World Health Organization guides are downloaded from
    /// WHO's IRIS, so their licence terms are honoured exactly as WHO intends.
    public func installFreeLibraryResource(_ resource: FreeLibraryResource) async {
        guard !installingFreeResources.contains(resource.id) else { return }
        installingFreeResources.insert(resource.id)
        defer { installingFreeResources.remove(resource.id) }

        let fileURL: URL
        if let bundled = FreeLibrary.fileURL(for: resource) {
            fileURL = bundled
        } else if let downloadURL = resource.downloadURL {
            do {
                fileURL = try await FreeLibraryDownloader.download(downloadURL, fileName: resource.installFileName)
            } catch {
                errorMessage = "Could not download \(resource.title): \(error.localizedDescription)"
                return
            }
        } else {
            statusBanner = "Open the source page to get \(resource.title), then add the file from the Library tab"
            return
        }

        await importBooks(urls: [fileURL], foundational: false)
        installedFreeResourceIDs.insert(resource.id)
        statusBanner = "Added \(resource.title) to your library"
    }

    /// Installs every text that ships with the app.
    public func installBundledFreeLibrary() async {
        let available = FreeLibrary.availableBundled
        guard !available.isEmpty else {
            statusBanner = "The bundled free library is not available in this build"
            return
        }
        for resource in available {
            await installFreeLibraryResource(resource)
        }
    }

    /// Marks resources that are already indexed, so the UI can show them as installed.
    public func refreshInstalledFreeResources() {
        let names = Set(books.filter { $0.status == .ready }.map(\.sourceFileName))
        installedFreeResourceIDs = Set(
            FreeLibrary.all
                .filter { names.contains($0.installFileName) }
                .map(\.id)
        )
    }

    public func importBooks(urls: [URL], foundational: Bool = false) async {
        guard !urls.isEmpty else { return }
        if foundational { isIngestingFoundational = true }
        for url in urls {
            do {
                let rec = try await knowledgeBase.ingest(url: url, foundational: foundational) { [weak self] record in
                    Task { @MainActor in
                        self?.ingestProgress[record.id] = record
                        self?.books = self?.mergeBookProgress(record) ?? []
                    }
                }
                books = await knowledgeBase.allBooks()
                if activeReaderBookID == nil && rec.status == .ready {
                    await loadBookIntoReader(rec.id)
                }
                statusBanner = "Indexed \(url.deletingPathExtension().lastPathComponent)"
            } catch {
                errorMessage = "Could not import \(url.lastPathComponent): \(error.localizedDescription)"
            }
        }
        isIngestingFoundational = false
        books = await knowledgeBase.allBooks()
    }

    private func mergeBookProgress(_ updated: BookRecord) -> [BookRecord] {
        var copy = books
        if let idx = copy.firstIndex(where: { $0.id == updated.id }) {
            copy[idx] = updated
        } else {
            copy.append(updated)
        }
        return copy
    }

    public func toggleBookEnabled(_ book: BookRecord) {
        Task {
            try? await knowledgeBase.setEnabled(book.id, !book.enabled)
            books = await knowledgeBase.allBooks()
        }
    }

    public func deleteBook(_ book: BookRecord) {
        Task {
            try? await knowledgeBase.delete(book.id)
            books = await knowledgeBase.allBooks()
            statusBanner = "Removed \(book.title)"
        }
    }

    public func reembedBook(_ book: BookRecord) {
        let kb = knowledgeBase
        Task { [weak self] in
            try? await kb.reembed(book.id) { rec in
                Task { @MainActor in self?.ingestProgress[rec.id] = rec }
            }
            if let self {
                self.books = await kb.allBooks()
                self.statusBanner = "Re-indexed \(book.title)"
            }
        }
    }

    // MARK: - Interactive Book Reader, Annotations, Explanations & Scoped Book Chat

    public var activeReaderBook: BookRecord? {
        if let id = activeReaderBookID, let b = books.first(where: { $0.id == id }) { return b }
        return books.first { $0.status == .ready }
    }

    public func openBookInReader(_ bookID: UUID, chapterIndex: Int? = nil, chunkIndex: Int? = nil) {
        selectedTab = .reader
        Task {
            await loadBookIntoReader(bookID, chapterIndex: chapterIndex, chunkIndex: chunkIndex)
        }
    }

    public func loadBookIntoReader(_ bookID: UUID, chapterIndex: Int? = nil, chunkIndex: Int? = nil) async {
        activeReaderBookID = bookID
        let chaps = (try? await knowledgeBase.chapters(for: bookID)) ?? []
        activeReaderChapters = chaps
        var prog = bookReadingProgress[bookID] ?? BookReadingProgress(bookID: bookID)
        if let chapterIndex {
            prog.currentChapterIndex = min(max(0, chapterIndex), max(0, chaps.count - 1))
        } else if let chunkIndex,
                  let foundIdx = chaps.firstIndex(where: { $0.chunks.contains(where: { $0.index == chunkIndex }) }) {
            prog.currentChapterIndex = foundIdx
            prog.currentChunkIndex = chunkIndex
        } else {
            prog.currentChapterIndex = min(max(0, prog.currentChapterIndex), max(0, chaps.count - 1))
        }
        prog.lastReadAt = Date()
        bookReadingProgress[bookID] = prog
        saveBookReadingProgress()

        if bookConversations[bookID] == nil {
            let bookTitle = books.first(where: { $0.id == bookID })?.title ?? "Book"
            bookConversations[bookID] = ChatConversation(title: "Chat: \(bookTitle)", scopedBookID: bookID)
            saveBookConversations()
        }
    }

    public func updateReaderChapter(bookID: UUID, chapterIndex: Int, markCompleted: Bool = false) {
        var prog = bookReadingProgress[bookID] ?? BookReadingProgress(bookID: bookID)
        prog.currentChapterIndex = chapterIndex
        if markCompleted && !prog.completedChapterIndices.contains(chapterIndex) {
            prog.completedChapterIndices.append(chapterIndex)
        }
        if let chap = activeReaderChapters.first(where: { $0.index == chapterIndex }),
           let firstChunk = chap.chunks.first {
            prog.currentChunkIndex = firstChunk.index
        }
        prog.lastReadAt = Date()
        bookReadingProgress[bookID] = prog
        saveBookReadingProgress()
    }

    public func updateReaderFontSize(bookID: UUID, fontSize: Double) {
        var prog = bookReadingProgress[bookID] ?? BookReadingProgress(bookID: bookID)
        prog.fontSize = min(max(13, fontSize), 24)
        bookReadingProgress[bookID] = prog
        saveBookReadingProgress()
    }

    public func updateReaderScrollChunk(bookID: UUID, chunkIndex: Int) {
        var prog = bookReadingProgress[bookID] ?? BookReadingProgress(bookID: bookID)
        prog.currentChunkIndex = chunkIndex
        prog.lastReadAt = Date()
        bookReadingProgress[bookID] = prog
        saveBookReadingProgress()
    }

    public func startCreativePieceFromBookQuote(book: BookRecord, chapterTitle: String, quote: String) {
        let cleanQuote = String(quote.trimmingCharacters(in: .whitespacesAndNewlines).prefix(340))
        let piece = CreativeWritingPiece(
            title: "Response to \(book.title)",
            form: .poetryAndVerse,
            seedPrompt: "Mazza RES Receptive Springboard from \(book.title) (\(chapterTitle)): \"\(cleanQuote)\"",
            content: "> \"\(cleanQuote)\"\n> — \(book.title) (\(book.author))\n\n"
        )
        upsertCreativeWritingPiece(piece)
        activeCreativePieceID = piece.id
        writingStudioOpenCreative = true
        selectedTab = .writing
        statusBanner = "Opened Creative Writing Studio with passage epigraph"
    }

    public func annotations(for bookID: UUID, chapterTitle: String? = nil) -> [BookAnnotation] {
        bookAnnotations.filter { ann in
            guard ann.bookID == bookID else { return false }
            if let chapterTitle { return ann.chapterTitle == chapterTitle }
            return true
        }
    }

    public func annotations(for bookID: UUID, chunkIndex: Int) -> [BookAnnotation] {
        bookAnnotations.filter { $0.bookID == bookID && $0.chunkIndex == chunkIndex }
    }

    @discardableResult
    public func addOrUpdateAnnotation(_ annotation: BookAnnotation) -> BookAnnotation {
        var copy = annotation
        copy.updatedAt = Date()
        if copy.bookTitle.isEmpty, let b = books.first(where: { $0.id == copy.bookID }) {
            copy.bookTitle = b.title
        }
        if let idx = bookAnnotations.firstIndex(where: { $0.id == copy.id }) {
            bookAnnotations[idx] = copy
        } else {
            bookAnnotations.insert(copy, at: 0)
        }
        saveBookAnnotations()
        statusBanner = "Saved highlight & annotation to encrypted vault"
        return copy
    }

    public func deleteAnnotation(_ id: UUID) {
        bookAnnotations.removeAll { $0.id == id }
        saveBookAnnotations()
        statusBanner = "Annotation removed"
    }

    public func saveAnnotationToJournal(_ annotation: BookAnnotation) {
        let book = books.first(where: { $0.id == annotation.bookID })
        let title = "Reading Note: \(book?.title ?? annotation.bookTitle)"
        var bodyLines: [String] = [
            "Passage from \(book?.title ?? annotation.bookTitle) (\(annotation.chapterTitle)):",
            "\"\(annotation.highlightedText)\"",
        ]
        if !annotation.note.isEmpty {
            bodyLines.append("\nMy Note:\n\(annotation.note)")
        }
        if let exp = annotation.aiExplanation, !exp.isEmpty {
            bodyLines.append("\nAI Explanation:\n\(exp)")
        }
        let entry = JournalEntry(
            title: title,
            plainText: bodyLines.joined(separator: "\n"),
            tags: ["reading", annotation.color.colorName.lowercased()]
        )
        upsertJournal(entry)
        statusBanner = "Saved passage & note to Encrypted Journal"
    }

    public func requestBookExplanation(
        book: BookRecord,
        chapter: BookChapterSection,
        chunkIndex: Int?,
        selectedText: String?,
        scope: ExplanationScope,
        attachToAnnotationID: UUID? = nil
    ) {
        guard !isExplainingPassage else { return }
        isExplainingPassage = true
        streamingExplanation = ""

        let surrounding: [BookChunk] = {
            if scope == .chapter {
                return Array(chapter.chunks.prefix(8))
            }
            guard let targetIdx = chunkIndex,
                  let pos = chapter.chunks.firstIndex(where: { $0.index == targetIdx }) else {
                return Array(chapter.chunks.prefix(3))
            }
            let lo = max(0, pos - 1)
            let hi = min(chapter.chunks.count - 1, pos + 1)
            return Array(chapter.chunks[lo...hi])
        }()

        let currentProfile = profile
        let comp = companion

        Task { [weak self] in
            let result = await comp.explainBookContent(
                book: book,
                chapterTitle: chapter.title,
                targetChunkIndex: chunkIndex,
                selectedText: selectedText,
                scope: scope,
                surroundingChunks: surrounding,
                profile: currentProfile
            ) { partial in
                Task { @MainActor in self?.streamingExplanation = partial }
            }

            guard let self else { return }
            self.activeExplanation = result
            self.bookExplanations.insert(result, at: 0)
            self.saveBookExplanations()

            if let annID = attachToAnnotationID,
               let idx = self.bookAnnotations.firstIndex(where: { $0.id == annID }) {
                self.bookAnnotations[idx].aiExplanation = result.explanationMarkdown
                self.saveBookAnnotations()
            }
            self.streamingExplanation = ""
            self.isExplainingPassage = false
        }
    }

    public func bookConversation(for bookID: UUID) -> ChatConversation {
        if let existing = bookConversations[bookID] { return existing }
        let bookTitle = books.first(where: { $0.id == bookID })?.title ?? "Book"
        let created = ChatConversation(title: "Chat: \(bookTitle)", scopedBookID: bookID)
        bookConversations[bookID] = created
        return created
    }

    public func clearBookConversation(for bookID: UUID) {
        let bookTitle = books.first(where: { $0.id == bookID })?.title ?? "Book"
        bookConversations[bookID] = ChatConversation(title: "Chat: \(bookTitle)", scopedBookID: bookID)
        saveBookConversations()
    }

    public func sendBookChatMessage(_ text: String, book: BookRecord, currentChapter: BookChapterSection?) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isGeneratingBookChat else { return }

        var conv = bookConversation(for: book.id)
        conv.scopedBookID = book.id
        let userMsg = ChatMessage(role: .user, text: trimmed)
        conv.messages.append(userMsg)
        conv.updatedAt = Date()
        bookConversations[book.id] = conv
        saveBookConversations()

        isGeneratingBookChat = true
        streamingBookChatReply = ""
        let currentProfile = profile
        let latestMood = moodCheckIns.first
        let chapterContextHint = currentChapter.map { " [Reading chapter: \($0.title)]" } ?? ""
        let contextualPrompt = trimmed + chapterContextHint
        let comp = companion

        Task { [weak self] in
            var workingConv = conv
            let (aiResp, usage) = await comp.respond(
                userMessage: contextualPrompt,
                conversation: &workingConv,
                profile: currentProfile,
                recentMood: latestMood
            ) { partial in
                Task { @MainActor in self?.streamingBookChatReply = partial }
            }

            let assistantMsg = ChatMessage(
                role: .assistant,
                text: aiResp.text,
                citations: aiResp.citations,
                provider: aiResp.provider,
                safetyFlag: aiResp.safetyFlag == .none ? nil : aiResp.safetyFlag,
                suggestedExerciseID: aiResp.suggestedExerciseID,
                followUpQuestions: aiResp.followUpQuestions,
                toolInvocations: aiResp.toolInvocations
            )
            workingConv.messages.append(assistantMsg)
            workingConv.updatedAt = Date()

            guard let self else { return }
            self.bookConversations[book.id] = workingConv
            self.saveBookConversations()
            if let usage {
                self.usageRecords.insert(usage, at: 0)
                self.saveUsage()
            }
            self.streamingBookChatReply = ""
            self.isGeneratingBookChat = false
        }
    }

    // MARK: - Mood Check-In

    public func logMood(_ checkIn: MoodCheckIn) {
        moodCheckIns.insert(checkIn, at: 0)
        saveMoods()
        statusBanner = "Check-in saved to encrypted vault"
    }

    // MARK: - Journal

    public func upsertJournal(_ entry: JournalEntry) {
        var updated = entry
        updated.updatedAt = Date()
        if let idx = journalEntries.firstIndex(where: { $0.id == updated.id }) {
            journalEntries[idx] = updated
        } else {
            journalEntries.insert(updated, at: 0)
        }
        journalEntries.sort { $0.createdAt > $1.createdAt }
        saveJournals()
    }

    public func deleteJournal(_ id: UUID) {
        if let item = journalEntries.first(where: { $0.id == id }) {
            recentlyDeletedItems.insert(DeletedVaultItem(journalEntry: item), at: 0)
            saveRecentlyDeleted()
        }
        journalEntries.removeAll { $0.id == id }
        saveJournals()
        statusBanner = "Moved journal entry to Recently Deleted (30-day recovery)"
    }

    public func generateJournalReflection(for entry: JournalEntry, completion: @escaping (String) -> Void) {
        isReflectingJournal = true
        Task {
            let reflection = await companion.reflectOnJournal(entry: entry, profile: profile)
            isReflectingJournal = false
            completion(reflection)
        }
    }

    // MARK: - Conversations

    public var activeConversation: ChatConversation? {
        guard let id = activeConversationID else { return conversations.first }
        return conversations.first { $0.id == id } ?? conversations.first
    }

    public func createConversation(focus: TherapeuticFramework? = nil) {
        let conv = ChatConversation(title: "New conversation", focus: focus)
        conversations.insert(conv, at: 0)
        activeConversationID = conv.id
        saveConversations()
    }

    public func deleteConversation(_ id: UUID) {
        conversations.removeAll { $0.id == id }
        if conversations.isEmpty {
            createConversation()
        } else if activeConversationID == id {
            activeConversationID = conversations.first?.id
        }
        saveConversations()
    }

    public func renameConversation(_ id: UUID, newTitle: String) {
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = conversations.firstIndex(where: { $0.id == id }) else { return }
        conversations[idx].title = trimmed
        conversations[idx].updatedAt = Date()
        saveConversations()
        statusBanner = "Renamed conversation to '\(trimmed)'"
    }

    public func markToolInvocationCompleted(toolID: UUID) {
        for cIdx in conversations.indices {
            for mIdx in conversations[cIdx].messages.indices {
                if let tIdx = conversations[cIdx].messages[mIdx].toolInvocations.firstIndex(where: { $0.id == toolID }) {
                    conversations[cIdx].messages[mIdx].toolInvocations[tIdx].isCompleted = true
                    saveConversations()
                    return
                }
            }
        }
        for (bid, var conv) in bookConversations {
            for mIdx in conv.messages.indices {
                if let tIdx = conv.messages[mIdx].toolInvocations.firstIndex(where: { $0.id == toolID }) {
                    conv.messages[mIdx].toolInvocations[tIdx].isCompleted = true
                    bookConversations[bid] = conv
                    saveBookConversations()
                    return
                }
            }
        }
    }

    public func cancelChatGeneration() {
        chatGenerationTask?.cancel()
        chatGenerationTask = nil
        if isGeneratingChat {
            if !streamingReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               let convID = activeConversationID,
               let idx = conversations.firstIndex(where: { $0.id == convID }) {
                let partialMsg = ChatMessage(role: .assistant, text: streamingReply + "\n\n*(Stopped)*", provider: "Stopped by user")
                conversations[idx].messages.append(partialMsg)
                saveConversations()
            }
            streamingReply = ""
            isGeneratingChat = false
            statusBanner = "Stopped response generation"
        }
    }

    public func regenerateLastChatResponse() {
        guard !isGeneratingChat,
              let convID = activeConversationID,
              let idx = conversations.firstIndex(where: { $0.id == convID }) else { return }
        if conversations[idx].messages.last?.role == .assistant {
            conversations[idx].messages.removeLast()
        }
        guard let lastUser = conversations[idx].messages.last(where: { $0.role == .user }) else { return }
        let userText = lastUser.text
        conversations[idx].messages.removeAll { $0.id == lastUser.id }
        saveConversations()
        sendChatMessage(userText)
    }

    public func setConversationFocus(_ focus: TherapeuticFramework?) {
        guard let id = activeConversationID, let idx = conversations.firstIndex(where: { $0.id == id }) else { return }
        conversations[idx].focus = focus
        saveConversations()
    }

    public func setConversationScopedBook(_ bookID: UUID?) {
        guard let id = activeConversationID, let idx = conversations.firstIndex(where: { $0.id == id }) else { return }
        conversations[idx].scopedBookID = bookID
        if let bookID {
            conversations[idx].scopedBookIDs = [bookID]
        } else {
            conversations[idx].scopedBookIDs.removeAll()
        }
        saveConversations()
    }

    public func toggleConversationScopedBook(_ bookID: UUID) {
        guard let id = activeConversationID, let idx = conversations.firstIndex(where: { $0.id == id }) else { return }
        if conversations[idx].scopedBookIDs.contains(bookID) {
            conversations[idx].scopedBookIDs.remove(bookID)
        } else {
            conversations[idx].scopedBookIDs.insert(bookID)
        }
        conversations[idx].scopedBookID = conversations[idx].scopedBookIDs.count == 1 ? conversations[idx].scopedBookIDs.first : nil
        saveConversations()
    }

    public func summarizeConversationToJournal(_ conv: ChatConversation) {
        let userTopics = conv.messages.filter { $0.role == .user }.map { "• \($0.text)" }.joined(separator: "\n")
        let citedBooks = Array(Set(conv.messages.flatMap(\.citations).map { "\($0.bookTitle) (\($0.author))" })).sorted()
        let keyGuidance = conv.messages.filter { $0.role == .assistant }.suffix(3).map(\.text).joined(separator: "\n\n---\n\n")
        let body = """
        # Clinical Session Note: \(conv.title)
        **Date**: \(conv.updatedAt.formatted(date: .abbreviated, time: .shortened))
        **Clinical Stance**: \(profile.clinicalStance.title)
        **Cited Library Sources**: \(citedBooks.isEmpty ? "General Companion Guidance" : citedBooks.joined(separator: " · "))

        ## Questions & Themes Explored
        \(userTopics)

        ## Key Companion Synthesis & Practices
        \(keyGuidance)
        """
        let entry = JournalEntry(
            title: "Session Summary: \(conv.title)",
            plainText: body,
            tags: ["session-summary", "companion"]
        )
        upsertJournal(entry)
        statusBanner = "Compiled clinical session summary to Encrypted Journal"
    }

    public func togglePinMessage(conversationID: UUID, messageID: UUID) {
        if let cIdx = conversations.firstIndex(where: { $0.id == conversationID }),
           let mIdx = conversations[cIdx].messages.firstIndex(where: { $0.id == messageID }) {
            conversations[cIdx].messages[mIdx].isPinned.toggle()
            saveConversations()
            return
        }
        for (bid, var conv) in bookConversations {
            if let mIdx = conv.messages.firstIndex(where: { $0.id == messageID }) {
                conv.messages[mIdx].isPinned.toggle()
                bookConversations[bid] = conv
                saveBookConversations()
                return
            }
        }
    }

    public func exportConversationToJournal(_ conv: ChatConversation) {
        let lines = conv.messages.map { m in
            "[\(m.role == .user ? "Me" : "Stillpoint") · \(m.date.formatted(date: .omitted, time: .shortened))]\n\(m.text)"
        }.joined(separator: "\n\n---\n\n")
        let entry = JournalEntry(
            title: "Conversation Transcript: \(conv.title)",
            plainText: lines,
            tags: ["conversation", "transcript"]
        )
        upsertJournal(entry)
        statusBanner = "Saved full conversation transcript to Encrypted Journal"
    }

    public func sendChatMessage(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isGeneratingChat else { return }
        if activeConversationID == nil || !conversations.contains(where: { $0.id == activeConversationID }) {
            createConversation()
        }
        guard let convID = activeConversationID,
              let idx = conversations.firstIndex(where: { $0.id == convID }) else { return }

        let userMsg = ChatMessage(role: .user, text: trimmed)
        conversations[idx].messages.append(userMsg)
        conversations[idx].updatedAt = Date()
        if conversations[idx].messages.filter({ $0.role == .user }).count == 1 {
            conversations[idx].title = String(trimmed.prefix(46))
        }
        saveConversations()

        isGeneratingChat = true
        streamingReply = ""
        var workingConv = conversations[idx]
        let currentProfile = profile
        let latestMood = moodCheckIns.first
        let comp = companion

        chatGenerationTask = Task { [weak self] in
            let (aiResp, usage) = await comp.respond(
                userMessage: trimmed,
                conversation: &workingConv,
                profile: currentProfile,
                recentMood: latestMood
            ) { partial in
                Task { @MainActor in self?.streamingReply = partial }
            }
            guard !Task.isCancelled else { return }

            let assistantMsg = ChatMessage(
                role: .assistant,
                text: aiResp.text,
                citations: aiResp.citations,
                provider: aiResp.provider,
                safetyFlag: aiResp.safetyFlag == .none ? nil : aiResp.safetyFlag,
                suggestedExerciseID: aiResp.suggestedExerciseID,
                followUpQuestions: aiResp.followUpQuestions,
                toolInvocations: aiResp.toolInvocations
            )
            workingConv.messages.append(assistantMsg)
            workingConv.updatedAt = Date()

            guard let self else { return }
            if let cIdx = self.conversations.firstIndex(where: { $0.id == convID }) {
                self.conversations[cIdx] = workingConv
                self.saveConversations()
            }
            if let usage {
                self.usageRecords.insert(usage, at: 0)
                self.saveUsage()
            }
            self.streamingReply = ""
            self.isGeneratingChat = false
            self.chatGenerationTask = nil
        }
    }

    // MARK: - Courses & Guided Sessions

    public func isModuleCompleted(courseID: String, moduleID: String) -> Bool {
        courseProgress.first { $0.courseID == courseID }?.completedModuleIDs.contains(moduleID) ?? false
    }

    public func nextRecommendedSession() -> ActiveSessionTarget? {
        for course in Curriculum.courses {
            for mod in course.modules {
                if !isModuleCompleted(courseID: course.id, moduleID: mod.id) {
                    return ActiveSessionTarget(course: course, module: mod)
                }
            }
        }
        if let firstCourse = Curriculum.courses.first, let firstMod = firstCourse.modules.first {
            return ActiveSessionTarget(course: firstCourse, module: firstMod)
        }
        return nil
    }

    public func completeSession(_ record: SessionRecord, assignHomework: Bool = true) {
        var finished = record
        finished.endedAt = Date()
        finished.completed = true
        sessionRecords.insert(finished, at: 0)
        saveSessions()

        if let idx = courseProgress.firstIndex(where: { $0.courseID == record.courseID }) {
            if !courseProgress[idx].completedModuleIDs.contains(record.moduleID) {
                courseProgress[idx].completedModuleIDs.append(record.moduleID)
            }
            courseProgress[idx].lastActivity = Date()
        } else {
            var cp = CourseProgress(courseID: record.courseID)
            cp.completedModuleIDs = [record.moduleID]
            courseProgress.append(cp)
        }
        saveCourseProgress()

        if let postMood = record.postMood, let postDistress = record.postDistress {
            let checkIn = MoodCheckIn(mood: postMood, distress: postDistress, note: "Post-session: \(record.moduleTitle)", context: .sessionEnd)
            moodCheckIns.insert(checkIn, at: 0)
            saveMoods()
        }

        if assignHomework,
           let course = Curriculum.course(record.courseID),
           let mod = Curriculum.module(record.courseID, record.moduleID),
           let hw = mod.homework {
            let due = Calendar.current.date(byAdding: .day, value: hw.dueInDays, to: Date()) ?? Date().addingTimeInterval(86400 * 7)
            let assignment = HomeworkAssignment(
                title: hw.title,
                instructions: hw.instructions,
                framework: course.framework,
                dueDate: due,
                frequency: hw.frequency,
                targetCount: hw.target,
                sourceCourseID: course.id,
                sourceModuleID: mod.id
            )
            homeworkAssignments.insert(assignment, at: 0)
            saveHomework()
        }
        statusBanner = "Completed \(record.moduleTitle)"
    }

    // MARK: - Homework

    public func upsertHomework(_ item: HomeworkAssignment) {
        if let idx = homeworkAssignments.firstIndex(where: { $0.id == item.id }) {
            homeworkAssignments[idx] = item
        } else {
            homeworkAssignments.insert(item, at: 0)
        }
        saveHomework()
    }

    public func logHomeworkRep(_ id: UUID) {
        guard let idx = homeworkAssignments.firstIndex(where: { $0.id == id }) else { return }
        homeworkAssignments[idx].completionCount += 1
        if homeworkAssignments[idx].completionCount >= homeworkAssignments[idx].targetCount {
            homeworkAssignments[idx].status = .completed
            homeworkAssignments[idx].completedAt = Date()
            statusBanner = "Homework completed!"
        } else {
            homeworkAssignments[idx].status = .inProgress
            statusBanner = "Logged practice (\(homeworkAssignments[idx].completionCount)/\(homeworkAssignments[idx].targetCount))"
        }
        saveHomework()
    }

    public func deleteHomework(_ id: UUID) {
        homeworkAssignments.removeAll { $0.id == id }
        saveHomework()
    }

    // MARK: - Writing Projects

    @Published public var isReflectingWritingPrompt = false

    public func upsertWritingProject(_ project: WritingProject) {
        var updated = project
        updated.updatedAt = Date()
        if let idx = writingProjects.firstIndex(where: { $0.id == updated.id }) {
            writingProjects[idx] = updated
        } else {
            writingProjects.insert(updated, at: 0)
        }
        saveWritingProjects()
    }

    public func deleteWritingProject(_ id: UUID) {
        if let item = writingProjects.first(where: { $0.id == id }) {
            recentlyDeletedItems.insert(DeletedVaultItem(writingProject: item), at: 0)
            saveRecentlyDeleted()
        }
        writingProjects.removeAll { $0.id == id }
        saveWritingProjects()
        statusBanner = "Moved writing project to Recently Deleted (30-day recovery)"
    }

    public func generateWritingPromptFeedback(
        project: WritingProject,
        template: WritingTemplate,
        prompt: WritingPrompt,
        completion: @escaping (String, [Citation]) -> Void
    ) {
        let userText = (project.responses[prompt.id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !userText.isEmpty, !isReflectingWritingPrompt else { return }
        isReflectingWritingPrompt = true
        let currentProfile = profile
        let comp = companion

        Task { [weak self] in
            let (feedback, citations) = await comp.reflectOnWritingPrompt(
                templateTitle: template.title,
                promptTitle: prompt.title,
                promptText: prompt.prompt,
                userResponse: userText,
                profile: currentProfile
            )
            guard let self else { return }
            self.isReflectingWritingPrompt = false
            completion(feedback, citations)
        }
    }

    public func exportWritingProjectToJournal(_ project: WritingProject, template: WritingTemplate) {
        let md = renderWritingProjectMarkdown(project, template: template)
        let entry = JournalEntry(
            title: "Writing Protocol: \(project.title)",
            plainText: md,
            tags: ["writing", template.framework.shortTitle.lowercased(), template.id]
        )
        upsertJournal(entry)
        statusBanner = "Compiled '\(project.title)' to Encrypted Journal"
    }

    public func renderWritingProjectMarkdown(_ project: WritingProject, template: WritingTemplate) -> String {
        var lines: [String] = [
            "# \(project.title)",
            "**Protocol**: \(template.title) (\(template.protocolSource))",
            "**Framework**: \(template.framework.title)",
            "**Updated**: \(project.updatedAt.formatted(date: .abbreviated, time: .shortened)) · **Total Words**: \(project.totalWords)",
            ""
        ]
        if project.totalFocusedSeconds > 0 {
            let mins = max(1, project.totalFocusedSeconds / 60)
            lines.append("**Focused Writing Time**: \(mins) min")
            lines.append("")
        }
        if !project.reachedMilestones.isEmpty {
            lines.append("**Milestones Reached**: \(project.reachedMilestones.joined(separator: " · "))")
            lines.append("")
        }
        lines.append("---")
        lines.append("")

        for (idx, p) in template.prompts.enumerated() {
            let answer = (project.responses[p.id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            lines.append("## \(idx + 1). \(p.title)")
            lines.append("*\(p.prompt)*")
            lines.append("")
            lines.append(answer.isEmpty ? "_No response recorded yet._" : answer)
            lines.append("")
            if let reflection = project.aiReflections[p.id], !reflection.isEmpty {
                lines.append("> **Stillpoint Guide Reflection**:")
                for rLine in reflection.components(separatedBy: "\n") {
                    lines.append("> \(rLine)")
                }
                lines.append("")
            }
        }

        if !project.scratchpadNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append("## Freeform Notes & Integrations")
            lines.append(project.scratchpadNotes)
            lines.append("")
        }

        if !project.distressLog.isEmpty {
            let logStr = project.distressLog.map { "\($0)/10" }.joined(separator: " → ")
            lines.append("---")
            lines.append("**Pacing Distress Log (SUDs)**: \(logStr)")
        }
        return lines.joined(separator: "\n")
    }

    public func renderWritingProjectPlainText(_ project: WritingProject, template: WritingTemplate) -> String {
        var lines: [String] = [
            project.title.uppercased(),
            "Protocol: \(template.title) (\(template.protocolSource))",
            "Framework: \(template.framework.title)",
            "Date: \(project.updatedAt.formatted(date: .abbreviated, time: .shortened)) | Words: \(project.totalWords)",
            String(repeating: "=", count: 64),
            ""
        ]
        for (idx, p) in template.prompts.enumerated() {
            let answer = (project.responses[p.id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            lines.append("[\(idx + 1)] \(p.title)")
            lines.append("Prompt: \(p.prompt)")
            lines.append("")
            lines.append(answer.isEmpty ? "(No response yet)" : answer)
            lines.append("")
            if let reflection = project.aiReflections[p.id], !reflection.isEmpty {
                lines.append("Stillpoint Guide Reflection:")
                lines.append(reflection)
                lines.append("")
            }
            lines.append(String(repeating: "-", count: 48))
            lines.append("")
        }
        if !project.scratchpadNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append("FREEFORM NOTES & INTEGRATIONS")
            lines.append(project.scratchpadNotes)
            lines.append("")
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Creative Writing Studio (Poetry, Fictionalization, AI Co-Writing & 5-Dimension Evaluation)

    public func upsertCreativeWritingPiece(_ piece: CreativeWritingPiece) {
        var updated = piece
        updated.updatedAt = Date()
        if let idx = creativeWritingPieces.firstIndex(where: { $0.id == updated.id }) {
            creativeWritingPieces[idx] = updated
        } else {
            creativeWritingPieces.insert(updated, at: 0)
        }
        saveCreativeWritingPieces()
    }

    public func deleteCreativeWritingPiece(_ id: UUID) {
        if let item = creativeWritingPieces.first(where: { $0.id == id }) {
            recentlyDeletedItems.insert(DeletedVaultItem(creativePiece: item), at: 0)
            saveRecentlyDeleted()
        }
        creativeWritingPieces.removeAll { $0.id == id }
        saveCreativeWritingPieces()
        statusBanner = "Moved creative piece to Recently Deleted (30-day recovery)"
    }

    public func restoreDeletedItem(_ item: DeletedVaultItem) {
        if let entry = item.journalEntry {
            upsertJournal(entry)
        } else if let proj = item.writingProject {
            upsertWritingProject(proj)
        } else if let piece = item.creativePiece {
            upsertCreativeWritingPiece(piece)
        }
        recentlyDeletedItems.removeAll { $0.id == item.id }
        saveRecentlyDeleted()
        statusBanner = "Restored '\(item.title)'"
    }

    public func permanentlyDeleteItem(_ id: UUID) {
        recentlyDeletedItems.removeAll { $0.id == id }
        saveRecentlyDeleted()
    }

    public func emptyRecentlyDeleted() {
        recentlyDeletedItems.removeAll()
        saveRecentlyDeleted()
        statusBanner = "Emptied Recently Deleted bin"
    }

    public func requestCreativeWritingAssistance(
        piece: CreativeWritingPiece,
        action: CreativeWritingAIAction,
        completion: @escaping (CreativeAssistanceNote) -> Void
    ) {
        guard !isAssistingCreativeWriting else { return }
        isAssistingCreativeWriting = true
        let currentProfile = profile
        let comp = companion

        Task { [weak self] in
            let note = await comp.assistCreativeWriting(piece: piece, action: action, profile: currentProfile)
            guard let self else { return }
            self.isAssistingCreativeWriting = false
            completion(note)
        }
    }

    public func requestCreativeWritingEvaluation(
        piece: CreativeWritingPiece,
        completion: @escaping (CreativeWritingEvaluation) -> Void
    ) {
        guard !isEvaluatingCreativeWriting else { return }
        isEvaluatingCreativeWriting = true
        let currentProfile = profile
        let comp = companion

        Task { [weak self] in
            let eval = await comp.evaluateCreativeWriting(piece: piece, profile: currentProfile)
            guard let self else { return }
            self.isEvaluatingCreativeWriting = false
            completion(eval)
        }
    }

    public func renderCreativePieceMarkdown(_ piece: CreativeWritingPiece) -> String {
        var lines: [String] = [
            "# \(piece.title)",
            "**Form**: \(piece.form.title)",
            "**Created**: \(piece.createdAt.formatted(date: .abbreviated, time: .shortened)) · **Words**: \(piece.wordCount) · **Stanzas/Sections**: \(piece.stanzaOrParagraphCount)",
            ""
        ]
        if !piece.seedPrompt.isEmpty {
            lines.append("> **Creative Seed**: \(piece.seedPrompt)")
            lines.append("")
        }
        lines.append("---")
        lines.append("")
        lines.append(piece.content.isEmpty ? "_Draft in progress_" : piece.content)
        lines.append("")

        if !piece.authorNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append("## Author Notes & Process Reflection")
            lines.append(piece.authorNotes)
            lines.append("")
        }

        if let eval = piece.latestEvaluation {
            lines.append("---")
            lines.append("## 5-Dimension Therapeutic & Literary Evaluation (\(String(format: "%.1f / 5.0", eval.overallScore)))")
            lines.append("**Narrative Arc**: Staging \(eval.stagingScore)% → Tension \(eval.tensionScore)% → Resolution \(eval.resolutionScore)%")
            lines.append("**Aesthetic Distance Index**: \(Int(eval.aestheticDistanceRatio * 100))% · **Sensory Density**: \(String(format: "%.1f%%", eval.sensoryDensityPercent))")
            lines.append("")
            for d in eval.dimensions {
                lines.append("- **\(d.dimension)**: **\(String(format: "%.1f/5.0", d.score))** — \(d.summary)")
                lines.append("  - *Invitation*: \(d.growthSuggestion)")
            }
            lines.append("")
            lines.append(eval.qualitativeFeedbackMarkdown)
        }
        return lines.joined(separator: "\n")
    }

    public func exportCreativePieceToJournal(_ piece: CreativeWritingPiece) {
        let md = renderCreativePieceMarkdown(piece)
        let entry = JournalEntry(
            title: "Creative Writing (\(piece.form.shortTitle)): \(piece.title)",
            plainText: md,
            tags: ["creative-writing", piece.form.shortTitle.lowercased()]
        )
        upsertJournal(entry)
        statusBanner = "Saved '\(piece.title)' & evaluation to Encrypted Journal"
    }

    // MARK: - Self-Discovery, Enneagram & Personality Quizzes

    public func recordSelfDiscoveryResult(_ result: SelfDiscoveryResult) {
        selfDiscoveryResults.removeAll { $0.assessmentID == result.assessmentID }
        selfDiscoveryResults.insert(result, at: 0)
        saveSelfDiscoveryResults()
        let summaryParts = selfDiscoveryResults.prefix(6).map { "\($0.assessmentTitle): \($0.headlineResult)" }
        profile.personalityContextSummary = summaryParts.isEmpty ? nil : summaryParts.joined(separator: " | ")
        saveProfile()
        statusBanner = "Saved \(result.headlineResult) to encrypted vault"
    }

    public func generateHolisticPersonalityPortrait() {
        guard !selfDiscoveryResults.isEmpty, !isSynthesizingPortrait else { return }
        isSynthesizingPortrait = true
        let currentResults = selfDiscoveryResults
        let currentProfile = profile
        let comp = companion

        Task { [weak self] in
            let (md, cits) = await comp.synthesizeSelfDiscoveryPortrait(results: currentResults, profile: currentProfile)
            guard let self else { return }
            self.holisticPortraitMarkdown = md
            self.holisticPortraitCitations = cits
            self.isSynthesizingPortrait = false
            self.statusBanner = "Synthesized holistic Self-Discovery Portrait"
        }
    }

    public func exportSelfDiscoveryResultToJournal(_ result: SelfDiscoveryResult) {
        var lines: [String] = [
            "# \(result.assessmentTitle)",
            "**Result**: \(result.headlineResult) (\(result.subheadlineBadge))",
            "**Completed**: \(result.completedAt.formatted(date: .abbreviated, time: .shortened))",
            "",
            result.summaryMarkdown,
            "",
            "## Dimension Breakdown"
        ]
        for d in result.dimensionScores {
            lines.append("- **\(d.label)**: \(d.percentage)%")
        }
        lines.append("")
        lines.append("## Recommended Therapeutic Practices")
        for p in result.therapeuticPractices {
            lines.append("- \(p)")
        }
        let entry = JournalEntry(
            title: "Self-Discovery: \(result.headlineResult)",
            plainText: lines.joined(separator: "\n"),
            tags: ["self-discovery", result.assessmentID]
        )
        upsertJournal(entry)
        statusBanner = "Saved '\(result.headlineResult)' profile to Encrypted Journal"
    }

    // MARK: - Analytics & Integrity

    public var progressSummary: ProgressSummary {
        ProgressAnalytics.summary(
            checkIns: moodCheckIns,
            sessions: sessionRecords,
            courses: courseProgress,
            journals: journalEntries,
            homework: homeworkAssignments
        )
    }

    public var recommendations: [TherapeuticRecommendation] {
        ProgressAnalytics.recommendations(
            profile: profile,
            checkIns: moodCheckIns,
            sessions: sessionRecords,
            courses: courseProgress,
            journals: journalEntries,
            homework: homeworkAssignments
        )
    }

    public func runIntegrityVerification() -> [IntegrityReport] {
        let v = vaultStore.verifyAll()
        integrityReports = v
        return v
    }

    public func exportEncryptedBackup(passphrase: String, to url: URL) throws {
        let bundle = vaultStore.rawFiles()
        let encoded = try JSONEncoder().encode(bundle)
        let encrypted = try PassphraseCrypto.encrypt(encoded, passphrase: passphrase)
        try encrypted.write(to: url, options: .atomic)
        statusBanner = "Encrypted backup exported"
    }

    public func importEncryptedBackup(passphrase: String, from url: URL) throws -> Int {
        let encrypted = try Data(contentsOf: url)
        let plain = try PassphraseCrypto.decrypt(encrypted, passphrase: passphrase)
        let bundle = try JSONDecoder().decode([String: Data].self, from: plain)
        for (name, raw) in bundle {
            try vaultStore.writeRaw(raw, name: name)
        }
        loadVault()
        statusBanner = "Restored \(bundle.count) encrypted containers from backup"
        return bundle.count
    }

    public func refreshSnapshots() {
        availableSnapshots = backupManager.listSnapshots()
        lastBackupDate = availableSnapshots.first?.createdAt
    }

    public func createBackgroundSnapshotNow(force: Bool = false) {
        guard force || hasUnsavedSnapshotChanges || availableSnapshots.isEmpty else { return }
        let mgr = backupManager
        let store = vaultStore
        hasUnsavedSnapshotChanges = false
        Task { @MainActor [weak self] in
            let info = await Task.detached(priority: .utility) {
                try? mgr.createSnapshot(from: store, maxKeep: 12)
            }.value
            self?.refreshSnapshots()
            if force, info != nil {
                self?.statusBanner = "Encrypted vault snapshot saved"
            }
        }
    }

    /// Synchronous flush used on app resign/terminate so zero data is lost.
    public func flushAndSnapshotSync() {
        NotificationCenter.default.post(name: NSNotification.Name("stillpoint.flushUnsavedEditors"), object: nil)
        if hasUnsavedSnapshotChanges || availableSnapshots.isEmpty {
            _ = try? backupManager.createSnapshot(from: vaultStore, maxKeep: 12)
            hasUnsavedSnapshotChanges = false
        }
    }

    public func restoreSnapshot(_ info: VaultSnapshotInfo) {
        do {
            let count = try backupManager.restoreSnapshot(at: info.url, into: vaultStore)
            loadVault()
            statusBanner = "Restored \(count) encrypted containers from \(info.createdAt.formatted(date: .abbreviated, time: .shortened))"
        } catch {
            errorMessage = "Could not restore snapshot: \(error.localizedDescription)"
        }
    }

    private func startBackgroundBackupScheduler() {
        backgroundBackupTask?.cancel()
        backgroundBackupTask = Task { [weak self] in
            // Initial safety snapshot shortly after startup if none exists in the last 6 hours
            try? await Task.sleep(nanoseconds: 8_000_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                guard let self else { return }
                let stale = self.lastBackupDate.map { Date().timeIntervalSince($0) > 6 * 3600 } ?? true
                if stale {
                    self.createBackgroundSnapshotNow(force: true)
                }
            }
            // Periodic 5-minute background snapshot check whenever changes occur
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 300_000_000_000)
                guard !Task.isCancelled else { break }
                await MainActor.run {
                    self?.createBackgroundSnapshotNow(force: false)
                }
            }
        }
    }

    public func eraseAllPersonalData() {
        for name in ["moods", "journals", "conversations", "sessions", "courseProgress", "homework", "writingProjects", "creativeWritingPieces", "selfDiscoveryResults", "usage", "bookAnnotations", "bookReadingProgress", "bookConversations", "bookExplanations", "recentlyDeleted"] {
            vaultStore.delete(name)
        }
        loadVault()
        statusBanner = "All personal data erased from vault"
    }
}
