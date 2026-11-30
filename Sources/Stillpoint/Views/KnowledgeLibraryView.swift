import SwiftUI
import AppKit
import UniformTypeIdentifiers
import StillpointCore

enum LibraryClinicalShelf: String, CaseIterable, Identifiable {
    case all = "All Books"
    case traumaAndPTSD = "Trauma & C-PTSD"
    case somaticAndBreath = "Somatic & Breathwork"
    case meditationAndMindfulness = "Meditation & Mindfulness"
    case psychologyAndDepth = "Psychology & Depth"
    case wellnessAndSelfCare = "Wellness & Art Therapy"

    var id: String { rawValue }

    func matches(_ book: BookRecord) -> Bool {
        let hay = "\(book.title) \(book.author) \(book.sourceFileName)".lowercased()
        switch self {
        case .all:
            return true
        case .traumaAndPTSD:
            return hay.contains("ptsd") || hay.contains("trauma") || hay.contains("body keeps the score") || hay.contains("callis") || hay.contains("greenberg")
        case .somaticAndBreath:
            return hay.contains("somatic") || hay.contains("breath") || hay.contains("feel to heal") || hay.contains("vitality") || hay.contains("tibetan")
        case .meditationAndMindfulness:
            return hay.contains("meditat") || hay.contains("mindfulness") || hay.contains("sayadaw") || hay.contains("pannyavaro") || hay.contains("buddhism")
        case .psychologyAndDepth:
            return hay.contains("jung") || hay.contains("ouspensky") || hay.contains("theorists") || hay.contains("psychological") || hay.contains("mind-body")
        case .wellnessAndSelfCare:
            return hay.contains("art therapy") || hay.contains("self-care") || hay.contains("wellness") || hay.contains("witch")
        }
    }
}

/// Single-column, width-adaptive Library: one compact toolbar, a shelf strip, then either
/// an adaptive book grid (browsing) or full-width search results (searching).
struct KnowledgeLibraryView: View {
    @EnvironmentObject private var state: AppState
    @State private var searchQuery = ""
    @State private var searchResults: [RetrievedPassage] = []
    @State private var isSearching = false
    @State private var showingImporter = false
    @State private var showingFreeLibrary = false
    @State private var selectedShelf: LibraryClinicalShelf = .all
    @State private var showRAGTuning = false
    @State private var mmrDiversity: Double = 0.72
    @State private var vectorWeight: Double = 1.0
    @State private var keywordWeight: Double = 1.0
    @State private var maxPerBook: Int = 3
    @State private var expandedHitID: String?
    @State private var expandedNeighbors: [BookChunk] = []

    private static let topics = [
        "window of tolerance", "interoception body scan", "breathwork trauma release",
        "emotional flashbacks inner critic", "mindfulness of breathing", "psychological types",
        "tibetan medicine balance", "art therapy safe place"
    ]

    private var shelfBooks: [BookRecord] {
        state.books.filter { selectedShelf.matches($0) }
    }

    var body: some View {
        Group {
            if searchResults.isEmpty && !isSearching {
                bookGrid
            } else {
                resultsList
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 0) {
                toolbar
                Divider()
                if showRAGTuning {
                    ragTuningBar
                    Divider()
                }
                shelfStrip
                Divider()
            }
            .background(.bar)
        }
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
        .sheet(isPresented: $showingFreeLibrary) {
            FreeLibraryView()
                .environmentObject(state)
        }
        .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: [.pdf, .epub, .plainText, .rtf, .html],
            allowsMultipleSelection: true
        ) { res in
            if case .success(let urls) = res {
                Task { await state.importBooks(urls: urls, foundational: false) }
            }
        }
    }

    // MARK: - Compact single-row toolbar (search grows, everything else is fixed & small)

    private var toolbar: some View {
        let ready = state.books.filter { $0.status == .ready }
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Library").font(.headline)
                Text("\(state.books.count) books · \(ready.reduce(0) { $0 + $1.chunkCount }.formatted()) passages")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .fixedSize()

            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Search all books…", text: $searchQuery)
                    .textFieldStyle(.plain)
                    .onSubmit(runHybridSearch)
                if !searchQuery.isEmpty || !searchResults.isEmpty {
                    Button {
                        searchQuery = ""
                        searchResults = []
                        isSearching = false
                    } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(.quaternary))
            .frame(minWidth: 140, maxWidth: .infinity)

            Button("Search", action: runHybridSearch)
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(searchQuery.trimmingCharacters(in: .whitespaces).isEmpty)

            Menu {
                Button { showingImporter = true } label: { Label("Import Books…", systemImage: "plus") }
                Button { scanFolderForBooks() } label: { Label("Scan Folder for PDFs & EPUBs…", systemImage: "folder.badge.plus") }
                Divider()
                Button { showingFreeLibrary = true } label: { Label("Free Library…", systemImage: "gift") }
                Button { withAnimation { showRAGTuning.toggle() } } label: {
                    Label(showRAGTuning ? "Hide Search Tuning" : "Search Tuning (RAG)…", systemImage: "slider.horizontal.3")
                }
                if !state.bookAnnotations.isEmpty {
                    Button { compileMasterStudyGuideToJournal() } label: {
                        Label("Export All Notes (\(state.bookAnnotations.count)) to Journal", systemImage: "book.closed.fill")
                    }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .help("Import, scan folder, free library, search tuning, export notes")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
    }

    private var ragTuningBar: some View {
        HStack(spacing: 14) {
            tuningSlider("Diversity", value: $mmrDiversity, range: 0.2...1.0, step: 0.05, format: "%.2f")
            tuningSlider("Semantic", value: $vectorWeight, range: 0...2, step: 0.2, format: "%.1f")
            tuningSlider("Keyword", value: $keywordWeight, range: 0...2, step: 0.2, format: "%.1f")
            Stepper("Max/book \(maxPerBook)", value: $maxPerBook, in: 1...6)
                .font(.caption2.monospacedDigit())
                .fixedSize()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.background.secondary)
    }

    private func tuningSlider(_ label: String, value: Binding<Double>, range: ClosedRange<Double>, step: Double, format: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("\(label) \(String(format: format, value.wrappedValue))")
                .font(.caption2.monospacedDigit().weight(.semibold))
            Slider(value: value, in: range, step: step)
        }
        .frame(minWidth: 90)
    }

    // MARK: - Shelf strip (scrolls horizontally, never pushes width)

    private var shelfStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(LibraryClinicalShelf.allCases) { shelf in
                    let active = selectedShelf == shelf
                    Button {
                        selectedShelf = shelf
                        if !searchResults.isEmpty { runHybridSearch() }
                    } label: {
                        Text("\(shelf.rawValue) (\(state.books.filter { shelf.matches($0) }.count))")
                            .font(.caption.weight(active ? .bold : .regular))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(active ? Color.accentColor.opacity(0.22) : Color.secondary.opacity(0.08)))
                            .foregroundStyle(active ? Color.accentColor : .primary)
                    }
                    .buttonStyle(.plain)
                }
                Divider().frame(height: 14)
                ForEach(Self.topics, id: \.self) { topic in
                    Button(topic) {
                        searchQuery = topic
                        runHybridSearch()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }

    // MARK: - Browse: adaptive grid of book cards

    private var bookGrid: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300, maximum: 520), spacing: 12)], spacing: 12) {
                ForEach(shelfBooks) { book in
                    BookCardRow(book: book)
                }
            }
            .padding(16)
        }
    }

    // MARK: - Search results (full width)

    private var resultsList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(isSearching ? "Searching…" : "\(searchResults.count) passages for “\(searchQuery)”")
                        .font(.subheadline.weight(.semibold))
                    if isSearching { ProgressView().controlSize(.small) }
                    Spacer()
                    Button("Back to Books") {
                        searchResults = []
                        isSearching = false
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                ForEach(Array(searchResults.enumerated()), id: \.element.id) { idx, hit in
                    resultCard(idx: idx, hit: hit)
                }
            }
            .padding(16)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
    }

    private func resultCard(idx: Int, hit: RetrievedPassage) -> some View {
        let isExpanded = expandedHitID == hit.id
        return VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text("[\(idx + 1)] \(hit.book.title)")
                    .font(.subheadline.weight(.bold))
                    .lineLimit(2)
                HStack(spacing: 6) {
                    if !hit.book.author.isEmpty { Text(hit.book.author) }
                    if !hit.chunk.location.isEmpty { Text("· \(hit.chunk.location)").foregroundStyle(Color.accentColor) }
                    Text("· \(Int(hit.score * 100))% match").foregroundStyle(.tertiary)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }

            Text(hit.chunk.text)
                .font(.callout)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)

            if isExpanded && !expandedNeighbors.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(expandedNeighbors, id: \.index) { nb in
                        Text(nb.text)
                            .font(.caption)
                            .foregroundStyle(nb.index == hit.chunk.index ? .primary : .secondary)
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(nb.index == hit.chunk.index ? Color.accentColor.opacity(0.1) : Color.secondary.opacity(0.05))
                            )
                    }
                }
            }

            HStack(spacing: 8) {
                Button {
                    state.openBookInReader(hit.book.id, chunkIndex: hit.chunk.index)
                } label: {
                    Label("Open in Reader", systemImage: "text.book.closed.fill")
                }
                .buttonStyle(.borderedProminent)
                Button {
                    toggleExpandContext(for: hit)
                } label: {
                    Label(isExpanded ? "Hide Context" : "Show Context", systemImage: "arrow.up.and.down.text.horizontal")
                }
                .buttonStyle(.bordered)
                Button {
                    state.upsertJournal(JournalEntry(
                        title: "Library Excerpt: \(hit.book.title)",
                        plainText: "> \"\(hit.chunk.text)\"\n\n— \(hit.book.title) (\(hit.book.author), \(hit.chunk.location))",
                        tags: ["library", "excerpt"]
                    ))
                    state.statusBanner = "Saved passage to Encrypted Journal"
                } label: {
                    Label("To Journal", systemImage: "book.closed")
                }
                .buttonStyle(.bordered)
                Spacer()
            }
            .controlSize(.small)
            .font(.caption)
        }
        .padding(14)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.quaternary))
    }

    // MARK: - Actions

    private func runHybridSearch() {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { searchResults = []; return }
        let ids: Set<UUID>? = selectedShelf == .all ? nil : Set(shelfBooks.map(\.id))
        isSearching = true
        Task {
            var opts = SearchOptions(limit: 10)
            opts.bookIDs = ids
            opts.diversity = mmrDiversity
            opts.vectorWeight = vectorWeight
            opts.keywordWeight = keywordWeight
            opts.maxPerBook = maxPerBook
            let hits = (try? await state.knowledgeBase.search(q, options: opts)) ?? []
            await MainActor.run {
                searchResults = hits
                isSearching = false
            }
        }
    }

    private func toggleExpandContext(for hit: RetrievedPassage) {
        if expandedHitID == hit.id {
            expandedHitID = nil
            expandedNeighbors = []
            return
        }
        expandedHitID = hit.id
        Task {
            let n = (try? await state.knowledgeBase.context(bookID: hit.book.id, chunkIndex: hit.chunk.index, radius: 1)) ?? []
            await MainActor.run { expandedNeighbors = n }
        }
    }

    private func scanFolderForBooks() {
        let panel = NSOpenPanel()
        panel.title = "Select a Folder to Scan for PDF & EPUB Books"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        guard panel.runModal() == .OK, let folderURL = panel.url,
              let enumerator = FileManager.default.enumerator(at: folderURL, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else { return }
        let existing = Set(state.books.map(\.sourceFileName))
        var found: [URL] = []
        for case let url as URL in enumerator {
            let ext = url.pathExtension.lowercased()
            if (ext == "pdf" || ext == "epub") && !existing.contains(url.lastPathComponent) {
                found.append(url)
            }
        }
        if found.isEmpty {
            state.statusBanner = "No new PDF or EPUB files found in \(folderURL.lastPathComponent)"
        } else {
            state.statusBanner = "Found \(found.count) new book(s) — indexing…"
            Task { await state.importBooks(urls: found, foundational: false) }
        }
    }

    private func compileMasterStudyGuideToJournal() {
        let grouped = Dictionary(grouping: state.bookAnnotations, by: \.bookTitle)
        var lines = ["# Master Library Study Compendium", "\(state.bookAnnotations.count) highlights across \(grouped.count) books", ""]
        for title in grouped.keys.sorted() {
            lines.append("## \(title)")
            for ann in grouped[title] ?? [] {
                lines.append("- **[\(ann.color.label)] \(ann.chapterTitle)**: \"\(ann.highlightedText)\"")
                if !ann.note.isEmpty { lines.append("  - *Note*: \(ann.note)") }
            }
            lines.append("")
        }
        state.upsertJournal(JournalEntry(
            title: "Master Library Study Compendium (\(state.bookAnnotations.count) notes)",
            plainText: lines.joined(separator: "\n"),
            tags: ["study-guide", "library"]
        ))
        state.statusBanner = "Compiled study compendium to Encrypted Journal"
    }
}

// MARK: - Book card (sized for an adaptive grid cell)

private struct BookCardRow: View {
    @EnvironmentObject private var state: AppState
    let book: BookRecord

    var body: some View {
        let annsCount = state.annotations(for: book.id).count
        let completed = state.bookReadingProgress[book.id]?.completedChapterIndices.count ?? 0

        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: book.format == .pdf ? "doc.richtext.fill" : "book.closed.fill")
                    .font(.title3)
                    .foregroundStyle(book.enabled ? Color.accentColor : .secondary)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(book.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    if !book.author.isEmpty {
                        Text(book.author)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    HStack(spacing: 6) {
                        Text(book.format.label)
                        Text("· \(book.wordCount.formatted()) words")
                        if annsCount > 0 { Text("· \(annsCount) notes").foregroundStyle(Color.accentColor) }
                        if completed > 0 { Text("· \(completed) ch read").foregroundStyle(.green) }
                    }
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                }
                Spacer(minLength: 0)
            }

            if book.status.isActive {
                HStack(spacing: 8) {
                    ProgressView(value: book.progress)
                    Text("\(book.status.label) \(Int(book.progress * 100))%")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .fixedSize()
                }
            } else if book.status == .failed {
                HStack {
                    Text(book.errorMessage ?? "Import failed")
                        .font(.caption2)
                        .foregroundStyle(.red)
                        .lineLimit(2)
                    Spacer()
                    Button("Retry") { state.reembedBook(book) }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                }
            } else {
                HStack(spacing: 8) {
                    Button {
                        state.openBookInReader(book.id)
                    } label: {
                        Label("Read", systemImage: "text.book.closed.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)

                    Toggle("Use in AI", isOn: Binding(
                        get: { book.enabled },
                        set: { _ in state.toggleBookEnabled(book) }
                    ))
                    .toggleStyle(.checkbox)
                    .font(.caption)
                    .help("Include this book when the Companion and search look for passages")

                    Spacer(minLength: 0)

                    Menu {
                        Button("Re-index") { state.reembedBook(book) }
                        if !book.isFoundational {
                            Button("Remove from Library", role: .destructive) { state.deleteBook(book) }
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(.quaternary))
    }
}
