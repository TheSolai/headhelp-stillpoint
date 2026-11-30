import SwiftUI
import AppKit
import StillpointCore

enum ReaderInspectorMode: String, CaseIterable, Identifiable {
    case annotations = "Highlights"
    case aiExplain = "AI Guide"
    case bookChat = "Book Chat"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .annotations: return "highlighter"
        case .aiExplain: return "sparkles"
        case .bookChat: return "bubble.left.and.text.bubble.right.fill"
        }
    }
}

enum ReaderPaperTheme: String, CaseIterable, Identifiable {
    case system = "System Paper"
    case sepia = "Warm Sepia"
    case ivory = "Daylight Ivory"
    case nightSlate = "Night Slate"

    var id: String { rawValue }

    var pageBackground: Color {
        switch self {
        case .system: return Color(nsColor: .textBackgroundColor)
        case .sepia: return Color(red: 0.97, green: 0.94, blue: 0.88)
        case .ivory: return Color(red: 0.99, green: 0.99, blue: 0.97)
        case .nightSlate: return Color(red: 0.12, green: 0.14, blue: 0.17)
        }
    }

    var textForeground: Color? {
        switch self {
        case .system: return nil
        case .sepia: return Color(red: 0.22, green: 0.18, blue: 0.13)
        case .ivory: return Color(red: 0.14, green: 0.14, blue: 0.15)
        case .nightSlate: return Color(red: 0.89, green: 0.90, blue: 0.93)
        }
    }
}

func highlightTint(_ c: HighlightColor) -> Color {
    switch c {
    case .amber: return .yellow
    case .emerald: return .green
    case .sky: return .cyan
    case .rose: return .pink
    case .lavender: return .purple
    }
}

struct BookReaderStudioView: View {
    @EnvironmentObject private var state: AppState

    @State private var showTOCPopover = false
    @State private var showSearchPopover = false
    @State private var chapterSearch = ""
    @State private var inBookSearch = ""
    @State private var inBookSearchResults: [RetrievedPassage] = []
    @State private var inspectorMode: ReaderInspectorMode = .annotations
    @State private var showRightInspector = false
    @State private var selectedChunkIndex: Int?
    @State private var bookChatDraft: String = ""
    @State private var annotationFilterColor: HighlightColor?
    @State private var bookmarkedOnly: Bool = false
    @State private var scrollTargetChunkIndex: Int?
    @State private var paperTheme: ReaderPaperTheme = .system
    @State private var lineSpacing: Double = 7
    @State private var maxPageWidth: Double = 780
    @State private var crossBookComparisonHits: [RetrievedPassage] = []
    @State private var showingCrossBookSheet = false
    @State private var crossBookSourceExcerpt = ""
    @State private var showingAllHighlightsSheet = false
    @ObservedObject private var speech = ChatSpeechPlayer.shared
    @ObservedObject private var soundscape = AmbientSoundscapePlayer.shared

    private var currentBook: BookRecord? {
        state.activeReaderBook
    }

    private var currentProgress: BookReadingProgress {
        guard let bid = currentBook?.id else { return BookReadingProgress(bookID: UUID()) }
        return state.bookReadingProgress[bid] ?? BookReadingProgress(bookID: bid)
    }

    private var currentChapter: BookChapterSection? {
        let chaps = state.activeReaderChapters
        guard !chaps.isEmpty else { return nil }
        let idx = min(max(0, currentProgress.currentChapterIndex), chaps.count - 1)
        return chaps[idx]
    }

    private var filteredChapters: [BookChapterSection] {
        let q = chapterSearch.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return state.activeReaderChapters }
        return state.activeReaderChapters.filter { $0.title.lowercased().contains(q) }
    }

    var body: some View {
        Group {
            if let book = currentBook {
                HStack(spacing: 0) {
                    centerReadingCanvas(book: book)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    if showRightInspector {
                        Divider()
                        rightInspectorDrawer(book: book)
                            .frame(width: 410)
                            .transition(.move(edge: .trailing))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                emptyReaderState
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 0) {
                readerTopToolbar
                Divider()
            }
            .background(.bar)
        }
        .sheet(isPresented: $showingAllHighlightsSheet) {
            AllBooksHighlightsSheet()
                .environmentObject(state)
        }
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            if let savedTheme = state.profile.readerPaperThemeRaw,
               let parsed = ReaderPaperTheme(rawValue: savedTheme) {
                paperTheme = parsed
            }
            if let savedSpacing = state.profile.readerLineSpacing {
                lineSpacing = savedSpacing
            }
            if let savedWidth = state.profile.readerMaxWidth {
                maxPageWidth = savedWidth
            }
            if state.activeReaderBookID == nil, let first = state.books.first(where: { $0.status == .ready }) {
                Task { await state.loadBookIntoReader(first.id) }
            } else if currentProgress.currentChunkIndex > 0 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    scrollTargetChunkIndex = currentProgress.currentChunkIndex
                }
            }
        }
        .sheet(isPresented: $showingCrossBookSheet) {
            crossBookComparisonSheet
        }
    }

    // MARK: - Streamlined Single-Row Reader Toolbar

    private var readerTopToolbar: some View {
        let book = currentBook
        let prog = currentProgress
        let chaps = state.activeReaderChapters
        let completedRatio = chaps.isEmpty ? 0.0 : Double(prog.completedChapterIndices.count) / Double(chaps.count)
        let bookAnnsCount = book.map { state.annotations(for: $0.id).count } ?? 0

        return HStack(spacing: 10) {
            // 1. Book Selector Menu
            Menu {
                ForEach(state.books.filter { $0.status == .ready }) { b in
                    Button {
                        Task { await state.loadBookIntoReader(b.id) }
                    } label: {
                        HStack {
                            Text(b.title)
                            if b.id == book?.id {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "text.book.closed.fill")
                        .foregroundStyle(Color.accentColor)
                    Text(book?.title ?? "Select Book")
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .frame(maxWidth: 260, alignment: .leading)
            }
            .menuStyle(.borderlessButton)
            .fixedSize(horizontal: false, vertical: true)

            // 2. Chapters / Table of Contents Popover Button + Prev/Next Chevrons
            if let book, let chap = currentChapter {
                HStack(spacing: 4) {
                    Button {
                        if chap.index > 0 {
                            state.updateReaderChapter(bookID: book.id, chapterIndex: chap.index - 1)
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.caption.weight(.semibold))
                            .frame(width: 22, height: 22)
                    }
                    .buttonStyle(.borderless)
                    .disabled(chap.index == 0)
                    .keyboardShortcut("[", modifiers: [.command])
                    .help("Previous chapter (⌘[)")

                    Button {
                        showTOCPopover.toggle()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "list.bullet.indent")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("Ch. \(chap.index + 1)/\(max(1, chaps.count)): \(chap.title)")
                                .font(.caption.weight(.medium))
                                .lineLimit(1)
                                .frame(maxWidth: 210, alignment: .leading)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .popover(isPresented: $showTOCPopover, arrowEdge: .bottom) {
                        tocPopoverView(book: book)
                    }

                    Button {
                        if chap.index + 1 < chaps.count {
                            state.updateReaderChapter(bookID: book.id, chapterIndex: chap.index + 1, markCompleted: true)
                        }
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .frame(width: 22, height: 22)
                    }
                    .buttonStyle(.borderless)
                    .disabled(chap.index + 1 >= chaps.count)
                    .keyboardShortcut("]", modifiers: [.command])
                    .help("Next chapter (⌘])")
                }

                // 3. In-Book Search Popover Button
                Button {
                    showSearchPopover.toggle()
                } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.caption)
                        .frame(width: 26, height: 24)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .keyboardShortcut("f", modifiers: [.command])
                .help("Search inside this book (⌘F)")
                .popover(isPresented: $showSearchPopover, arrowEdge: .bottom) {
                    inBookSearchPopoverView(book: book)
                }
            }

            Spacer()

            // 4. Typography & Paper Theme Menu (compact)
            if let bid = book?.id {
                HStack(spacing: 4) {
                    Button {
                        state.updateReaderFontSize(bookID: bid, fontSize: prog.fontSize - 1)
                    } label: {
                        Text("A-").font(.caption2.weight(.bold))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)

                    Text("\(Int(prog.fontSize))pt")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 28)

                    Button {
                        state.updateReaderFontSize(bookID: bid, fontSize: prog.fontSize + 1)
                    } label: {
                        Text("A+").font(.caption2.weight(.bold))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)

                    Menu {
                        Picker("Reading Paper Theme", selection: Binding(
                            get: { paperTheme },
                            set: {
                                paperTheme = $0
                                state.profile.readerPaperThemeRaw = $0.rawValue
                                state.saveProfile()
                            }
                        )) {
                            ForEach(ReaderPaperTheme.allCases) { theme in
                                Text(theme.rawValue).tag(theme)
                            }
                        }
                        Divider()
                        Picker("Line Spacing", selection: Binding(
                            get: { lineSpacing },
                            set: {
                                lineSpacing = $0
                                state.profile.readerLineSpacing = $0
                                state.saveProfile()
                            }
                        )) {
                            Text("Compact (4pt)").tag(4.0)
                            Text("Balanced (7pt)").tag(7.0)
                            Text("Airy (11pt)").tag(11.0)
                        }
                        Picker("Page Width", selection: Binding(
                            get: { maxPageWidth },
                            set: {
                                maxPageWidth = $0
                                state.profile.readerMaxWidth = $0
                                state.saveProfile()
                            }
                        )) {
                            Text("Focused (680pt)").tag(680.0)
                            Text("Balanced (780pt)").tag(780.0)
                            Text("Wide (920pt)").tag(920.0)
                        }
                    } label: {
                        Image(systemName: "paintbrush.pointed")
                            .font(.caption2)
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                    .help("Choose reading paper theme, line spacing, and page width")

                    Menu {
                        ForEach(AmbientSoundscapePlayer.Soundscape.allCases) { scape in
                            Button {
                                soundscape.select(scape)
                            } label: {
                                HStack {
                                    Label(scape.rawValue, systemImage: scape.symbol)
                                    if soundscape.activeSoundscape == scape {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        Image(systemName: soundscape.activeSoundscape.symbol)
                            .font(.caption2)
                            .foregroundStyle(soundscape.activeSoundscape == .off ? .secondary : Color.teal)
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                    .help("Ambient focus soundscape")

                    Button {
                        showingAllHighlightsSheet = true
                    } label: {
                        Label("All Highlights", systemImage: "highlighter")
                            .font(.caption2)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .help("Browse all highlights across your 22-book library")
                }
            }

            Divider().frame(height: 16)

            // 5. Inspector Pill Buttons (clicking opens or switches the right drawer; clicking active closes it)
            HStack(spacing: 5) {
                inspectorTogglePill(
                    mode: .annotations,
                    badge: bookAnnsCount > 0 ? "\(bookAnnsCount)" : nil
                )
                inspectorTogglePill(
                    mode: .aiExplain,
                    badge: nil
                )
                inspectorTogglePill(
                    mode: .bookChat,
                    badge: nil
                )
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 9)
        .background(.bar)
        .overlay(alignment: .bottom) {
            GeometryReader { g in
                Rectangle()
                    .fill(Color.accentColor.opacity(0.45))
                    .frame(width: g.size.width * completedRatio, height: 2)
            }
            .frame(height: 2)
        }
    }

    private func inspectorTogglePill(mode: ReaderInspectorMode, badge: String?) -> some View {
        let isActive = showRightInspector && inspectorMode == mode
        return Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                if showRightInspector && inspectorMode == mode {
                    showRightInspector = false
                } else {
                    inspectorMode = mode
                    showRightInspector = true
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: mode.symbol)
                    .font(.caption)
                Text(mode.rawValue)
                    .font(.caption.weight(isActive ? .semibold : .medium))
                if let badge {
                    Text(badge)
                        .font(.caption2.monospacedDigit().weight(.bold))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(isActive ? Color.white.opacity(0.24) : Color.secondary.opacity(0.16), in: Capsule())
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(isActive ? Color.accentColor : Color.secondary.opacity(0.1))
            )
            .foregroundStyle(isActive ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Table of Contents Popover

    private func tocPopoverView(book: BookRecord) -> some View {
        let prog = currentProgress
        let bookAnns = state.annotations(for: book.id)

        return VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(book.title)
                    .font(.subheadline.weight(.bold))
                    .lineLimit(2)
                if !book.author.isEmpty {
                    Text(book.author)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    TextField("Filter \(state.activeReaderChapters.count) chapters…", text: $chapterSearch)
                        .textFieldStyle(.plain)
                        .font(.caption)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
            .padding(12)

            Divider()

            ScrollView {
                LazyVStack(spacing: 3) {
                    ForEach(filteredChapters) { chap in
                        let isCurrent = chap.index == prog.currentChapterIndex
                        let isDone = prog.completedChapterIndices.contains(chap.index)
                        let chapAnnCount = bookAnns.filter { $0.chapterTitle == chap.title }.count

                        Button {
                            state.updateReaderChapter(bookID: book.id, chapterIndex: chap.index)
                            showTOCPopover = false
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: isDone ? "checkmark.circle.fill" : (isCurrent ? "book.fill" : "circle"))
                                    .font(.caption)
                                    .foregroundStyle(isDone ? .green : (isCurrent ? Color.accentColor : .secondary))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(chap.title)
                                        .font(.caption.weight(isCurrent ? .bold : .medium))
                                        .foregroundStyle(.primary)
                                        .lineLimit(2)
                                    HStack(spacing: 6) {
                                        Text("\(chap.estimatedMinutes) min")
                                        if let p = chap.startPage {
                                            Text("· p. \(p)")
                                        }
                                        if chapAnnCount > 0 {
                                            Text("· \(chapAnnCount) notes")
                                                .foregroundStyle(Color.accentColor)
                                        }
                                    }
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(isCurrent ? Color.accentColor.opacity(0.15) : Color.clear)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(8)
            }
        }
        .frame(width: 340, height: 460)
    }

    // MARK: - In-Book Search Popover

    private func inBookSearchPopoverView(book: BookRecord) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search inside \(book.title)…", text: $inBookSearch)
                    .textFieldStyle(.plain)
                    .font(.callout)
                    .onSubmit { performInBookSearch(book: book) }
                Button("Search") {
                    performInBookSearch(book: book)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
            .padding(12)

            Divider()

            if inBookSearchResults.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "text.magnifyingglass")
                        .font(.title2)
                        .foregroundStyle(.tertiary)
                    Text("Type a concept, symptom, or exercise and press Return")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(20)
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(inBookSearchResults) { hit in
                            Button {
                                jumpToChunk(bookID: book.id, chunkIndex: hit.chunk.index)
                                showSearchPopover = false
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(hit.chunk.section)
                                            .font(.caption.weight(.bold))
                                            .lineLimit(1)
                                        Spacer()
                                        if let p = hit.chunk.pageLabel {
                                            Text("p. \(p)")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Text(hit.chunk.text)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(3)
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(10)
                }
            }
        }
        .frame(width: 380, height: 420)
    }

    // MARK: - Center Reading Page Canvas (Clean, Wide, Continuous Book Sheet)

    private func centerReadingCanvas(book: BookRecord) -> some View {
        let prog = currentProgress
        guard let chapter = currentChapter else {
            return AnyView(
                VStack(spacing: 10) {
                    ProgressView()
                    Text("Loading book chapters…")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            )
        }

        return AnyView(
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        // Chapter Header inside the reading page
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .center, spacing: 8) {
                                Text("CHAPTER \(chapter.index + 1) OF \(state.activeReaderChapters.count)")
                                    .font(.caption.weight(.bold))
                                    .tracking(0.8)
                                    .foregroundStyle(Color.accentColor)
                                if let page = chapter.startPage {
                                    Text("· Page \(page)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Text("· ~\(chapter.estimatedMinutes) min read (\(chapter.wordCount.formatted()) words)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)

                                Spacer()

                                Button {
                                    let chapText = chapter.chunks.prefix(8).map(\.text).joined(separator: " ")
                                    speech.toggleSpeak(messageID: book.id, text: chapText)
                                } label: {
                                    Label(
                                        speech.speakingMessageID == book.id ? "Stop Audio" : "Listen",
                                        systemImage: speech.speakingMessageID == book.id ? "stop.circle.fill" : "speaker.wave.2.fill"
                                    )
                                    .font(.caption.weight(.semibold))
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)

                                Button {
                                    withAnimation(.easeInOut(duration: 0.18)) {
                                        inspectorMode = .aiExplain
                                        showRightInspector = true
                                    }
                                    state.requestBookExplanation(
                                        book: book,
                                        chapter: chapter,
                                        chunkIndex: nil,
                                        selectedText: nil,
                                        scope: .chapter
                                    )
                                } label: {
                                    Label("Explain Chapter", systemImage: "sparkles")
                                        .font(.caption.weight(.semibold))
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                                .disabled(state.isExplainingPassage)
                            }

                            Text(chapter.title)
                                .font(.system(size: 30, weight: .bold, design: .serif))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, 36)
                        .padding(.top, 32)
                        .padding(.bottom, 22)

                        Divider()
                            .padding(.horizontal, 36)
                            .padding(.bottom, 14)

                        // Continuous Book Paragraphs on a unified page sheet
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(chapter.chunks, id: \.index) { chunk in
                                ReaderParagraphBlock(
                                    book: book,
                                    chapter: chapter,
                                    chunk: chunk,
                                    fontSize: prog.fontSize,
                                    lineSpacing: lineSpacing,
                                    annotations: state.annotations(for: book.id, chunkIndex: chunk.index),
                                    isSelected: selectedChunkIndex == chunk.index,
                                    onSelect: {
                                        withAnimation(.easeInOut(duration: 0.14)) {
                                            selectedChunkIndex = (selectedChunkIndex == chunk.index) ? nil : chunk.index
                                        }
                                        state.updateReaderScrollChunk(bookID: book.id, chunkIndex: chunk.index)
                                    },
                                    onQuickHighlight: { color, noteText, passageText in
                                        let ann = BookAnnotation(
                                            bookID: book.id,
                                            bookTitle: book.title,
                                            chapterTitle: chapter.title,
                                            chunkIndex: chunk.index,
                                            pageLabel: chunk.pageLabel,
                                            highlightedText: passageText.isEmpty ? chunk.text : passageText,
                                            color: color,
                                            note: noteText
                                        )
                                        state.addOrUpdateAnnotation(ann)
                                    },
                                    onExplainParagraph: { passageText in
                                        selectedChunkIndex = chunk.index
                                        withAnimation(.easeInOut(duration: 0.18)) {
                                            inspectorMode = .aiExplain
                                            showRightInspector = true
                                        }
                                        state.requestBookExplanation(
                                            book: book,
                                            chapter: chapter,
                                            chunkIndex: chunk.index,
                                            selectedText: passageText,
                                            scope: passageText == nil ? .paragraph : .selection
                                        )
                                    },
                                    onAskInBookChat: { questionText in
                                        selectedChunkIndex = chunk.index
                                        withAnimation(.easeInOut(duration: 0.18)) {
                                            inspectorMode = .bookChat
                                            showRightInspector = true
                                        }
                                        state.sendBookChatMessage(questionText, book: book, currentChapter: chapter)
                                    },
                                    onSaveToJournal: { ann in
                                        state.saveAnnotationToJournal(ann)
                                    },
                                    onDeleteAnnotation: { annID in
                                        state.deleteAnnotation(annID)
                                    },
                                    onCompareOtherBooks: { passageText in
                                        comparePassageAcrossOtherBooks(book: book, passageText: passageText)
                                    }
                                )
                                .id("chunk-\(chunk.index)")
                                .onAppear {
                                    state.updateReaderScrollChunk(bookID: book.id, chunkIndex: chunk.index)
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 28)

                        Divider()
                            .padding(.horizontal, 36)

                        // Chapter Navigation Footer inside page sheet
                        HStack {
                            if chapter.index > 0 {
                                Button {
                                    state.updateReaderChapter(bookID: book.id, chapterIndex: chapter.index - 1)
                                } label: {
                                    Label("Previous Chapter", systemImage: "arrow.left")
                                }
                                .buttonStyle(.bordered)
                            }
                            Spacer()
                            Button {
                                let nextIdx = min(chapter.index + 1, state.activeReaderChapters.count - 1)
                                state.updateReaderChapter(bookID: book.id, chapterIndex: nextIdx, markCompleted: true)
                                state.statusBanner = "Completed \(chapter.title)"
                            } label: {
                                Label(
                                    chapter.index + 1 < state.activeReaderChapters.count ? "Complete & Next Chapter" : "Mark Book Completed",
                                    systemImage: "checkmark.circle.fill"
                                )
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .padding(.horizontal, 36)
                        .padding(.vertical, 22)
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(paperTheme.pageBackground)
                            .shadow(color: .black.opacity(0.06), radius: 12, y: 3)
                    )
                    .foregroundStyle(paperTheme.textForeground ?? Color.primary)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(.quaternary, lineWidth: 1)
                    )
                    .frame(maxWidth: maxPageWidth)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 22)
                    .frame(maxWidth: .infinity)
                }
                .onChange(of: scrollTargetChunkIndex) { _, target in
                    if let target {
                        withAnimation { proxy.scrollTo("chunk-\(target)", anchor: .top) }
                    }
                }
            }
        )
    }

    // MARK: - Right Inspector Drawer (On-Demand)

    private func rightInspectorDrawer(book: BookRecord) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            switch inspectorMode {
            case .annotations:
                annotationsInspectorPane(book: book)
            case .aiExplain:
                aiExplanationInspectorPane(book: book)
            case .bookChat:
                bookChatInspectorPane(book: book)
            }
        }
        .background(.bar)
    }

    // MARK: 1. Annotations & Highlights Inspector

    private func annotationsInspectorPane(book: BookRecord) -> some View {
        let allAnns = state.annotations(for: book.id)
        let filtered = allAnns.filter { ann in
            if bookmarkedOnly && !ann.isBookmarked { return false }
            if let c = annotationFilterColor, ann.color != c { return false }
            return true
        }

        return VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("Highlights & Notes (\(allAnns.count))", systemImage: "highlighter")
                        .font(.headline)
                    Spacer()
                    if !allAnns.isEmpty {
                        Button {
                            exportBookStudyGuideToJournal(book: book, annotations: allAnns)
                        } label: {
                            Label("To Journal", systemImage: "book.closed.fill")
                                .font(.caption2.weight(.semibold))
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                        .help("Compile all highlights and notes for this book into an encrypted journal entry")
                    }
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) { showRightInspector = false }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.borderless)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        Button {
                            annotationFilterColor = nil
                            bookmarkedOnly = false
                        } label: {
                            Text("All")
                                .font(.caption2.weight(annotationFilterColor == nil && !bookmarkedOnly ? .bold : .regular))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(annotationFilterColor == nil && !bookmarkedOnly ? Color.accentColor.opacity(0.22) : Color.secondary.opacity(0.1)))
                        }
                        .buttonStyle(.plain)

                        Button {
                            bookmarkedOnly.toggle()
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: "bookmark.fill").font(.caption2)
                                Text("Bookmarked").font(.caption2.weight(bookmarkedOnly ? .bold : .regular))
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(bookmarkedOnly ? Color.orange.opacity(0.24) : Color.secondary.opacity(0.08)))
                        }
                        .buttonStyle(.plain)

                        ForEach(HighlightColor.allCases) { c in
                            let active = annotationFilterColor == c
                            Button {
                                annotationFilterColor = active ? nil : c
                            } label: {
                                HStack(spacing: 4) {
                                    Circle().fill(highlightTint(c)).frame(width: 8, height: 8)
                                    Text(c.label)
                                        .font(.caption2.weight(active ? .bold : .regular))
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(active ? highlightTint(c).opacity(0.22) : Color.secondary.opacity(0.08)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(14)

            Divider()

            if filtered.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "highlighter")
                        .font(.title)
                        .foregroundStyle(.tertiary)
                    Text("No annotations yet")
                        .font(.subheadline.weight(.semibold))
                    Text("Hover or click any paragraph while reading to highlight in 5 colors or attach a personal note.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 18)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(filtered) { ann in
                            VStack(alignment: .leading, spacing: 7) {
                                HStack {
                                    Circle()
                                        .fill(highlightTint(ann.color))
                                        .frame(width: 9, height: 9)
                                    Text(ann.color.label)
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(highlightTint(ann.color))
                                    Text("· \(ann.chapterTitle)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                    Spacer()
                                    if let p = ann.pageLabel {
                                        Text("p. \(p)")
                                            .font(.caption2)
                                            .foregroundStyle(.tertiary)
                                    }
                                }

                                Text("\"\(ann.highlightedText)\"")
                                    .font(.caption)
                                    .italic()
                                    .lineLimit(4)
                                    .padding(8)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(highlightTint(ann.color).opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                                if !ann.note.isEmpty {
                                    Text(ann.note)
                                        .font(.caption)
                                        .foregroundStyle(.primary)
                                }

                                HStack(spacing: 8) {
                                    Button("Jump to passage") {
                                        jumpToChunk(bookID: book.id, chunkIndex: ann.chunkIndex)
                                    }
                                    .buttonStyle(.link)
                                    .font(.caption2)

                                    Button("To Journal") {
                                        state.saveAnnotationToJournal(ann)
                                    }
                                    .buttonStyle(.link)
                                    .font(.caption2)

                                    Spacer()

                                    Button(role: .destructive) {
                                        state.deleteAnnotation(ann.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.caption2)
                                    }
                                    .buttonStyle(.borderless)
                                }
                            }
                            .padding(11)
                            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(.quaternary))
                        }
                    }
                    .padding(12)
                }
            }
        }
    }

    // MARK: 2. AI Context-Aware Explanation Inspector

    private func aiExplanationInspectorPane(book: BookRecord) -> some View {
        let bookExps = state.bookExplanations.filter { $0.bookID == book.id }
        let currentExp = state.activeExplanation?.bookID == book.id ? state.activeExplanation : bookExps.first

        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Label("AI Reading Guide", systemImage: "sparkles")
                    .font(.headline)
                Spacer()
                if let chap = currentChapter {
                    Button("Explain Chapter") {
                        state.requestBookExplanation(
                            book: book,
                            chapter: chap,
                            chunkIndex: nil,
                            selectedText: nil,
                            scope: .chapter
                        )
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .disabled(state.isExplainingPassage)
                }
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) { showRightInspector = false }
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
            }
            .padding(14)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if state.isExplainingPassage {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                ProgressView().controlSize(.small)
                                Text("Analyzing surrounding chapter context…")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.secondary)
                            }
                            if !state.streamingExplanation.isEmpty {
                                Text(.init(state.streamingExplanation))
                                    .font(.callout)
                            }
                        }
                        .padding(12)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    } else if let exp = currentExp {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(exp.scope.title.uppercased())
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(Color.accentColor)
                                Spacer()
                                Text(exp.provider)
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                            if bookExps.count > 1 {
                                Menu {
                                    ForEach(bookExps) { item in
                                        Button("\(item.scope.title): \(item.chapterTitle)") {
                                            state.activeExplanation = item
                                        }
                                    }
                                } label: {
                                    Label("History (\(bookExps.count) explanations)", systemImage: "clock.arrow.circlepath")
                                        .font(.caption2)
                                }
                                .menuStyle(.borderlessButton)
                            }
                            Text(exp.chapterTitle)
                                .font(.subheadline.weight(.bold))

                            Text(.init(exp.explanationMarkdown))
                                .font(.callout)
                                .lineSpacing(3)
                                .textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)

                            if !exp.keyTakeaways.isEmpty {
                                Divider()
                                Text("Key Takeaways")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.secondary)
                                ForEach(exp.keyTakeaways, id: \.self) { pt in
                                    HStack(alignment: .top, spacing: 6) {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.caption2)
                                            .foregroundStyle(.teal)
                                        Text(pt)
                                            .font(.caption)
                                    }
                                }
                            }

                            if !exp.relatedCitations.isEmpty {
                                Divider()
                                Text("Cross-References in This Book")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.secondary)
                                ForEach(Array(exp.relatedCitations.enumerated()), id: \.element.id) { idx, cit in
                                    Button {
                                        jumpToChunk(bookID: book.id, chunkIndex: cit.chunkIndex)
                                    } label: {
                                        CitationCardView(citation: cit, index: idx + 1)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(12)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.quaternary))
                    } else {
                        VStack(spacing: 10) {
                            Image(systemName: "sparkles")
                                .font(.title)
                                .foregroundStyle(.tertiary)
                            Text("Explain Any Chapter or Paragraph")
                                .font(.subheadline.weight(.semibold))
                            Text("Click any paragraph to reveal its action bar and choose 'Explain', or click 'Explain Chapter' above.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(24)
                    }
                }
                .padding(12)
            }
        }
    }

    // MARK: 3. Dedicated Per-Book Conversational Chat Inspector

    private func bookChatInspectorPane(book: BookRecord) -> some View {
        let conv = state.bookConversation(for: book.id)

        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "bubble.left.and.text.bubble.right.fill")
                    .foregroundStyle(Color.accentColor)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Book Chat")
                        .font(.headline)
                    if let chap = currentChapter {
                        Text("Reading: \(chap.title)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    } else {
                        Text(book.title)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
                if !conv.messages.isEmpty {
                    Button {
                        state.clearBookConversation(for: book.id)
                    } label: {
                        Label("New", systemImage: "arrow.counterclockwise")
                            .font(.caption2.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .help("Start a fresh conversation with this book")
                }
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) { showRightInspector = false }
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
            }
            .padding(14)

            Divider()

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 14) {
                        if conv.messages.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Ask anything about **\(book.title)** (\(book.author)). Every answer retrieves and cites passages exclusively from this book.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)

                                ForEach([
                                    "What can I do right now based on this chapter?",
                                    "What are the main therapeutic exercises in this section?",
                                    "Summarize the author's core approach to healing.",
                                ], id: \.self) { prompt in
                                    Button {
                                        state.sendBookChatMessage(prompt, book: book, currentChapter: currentChapter)
                                    } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: "sparkles")
                                                .font(.caption)
                                                .foregroundStyle(Color.accentColor)
                                            Text(prompt)
                                                .font(.caption.weight(.medium))
                                                .multilineTextAlignment(.leading)
                                            Spacer()
                                            Image(systemName: "arrow.up.right")
                                                .font(.caption2)
                                                .foregroundStyle(.tertiary)
                                        }
                                        .padding(10)
                                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(.quaternary))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        ForEach(conv.messages) { msg in
                            if msg.role == .user {
                                HStack {
                                    Spacer(minLength: 36)
                                    VStack(alignment: .trailing, spacing: 4) {
                                        Text(msg.text)
                                            .font(.callout)
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 13)
                                            .padding(.vertical, 9)
                                            .background(
                                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                    .fill(Color.accentColor)
                                            )
                                        Text(msg.date.formatted(date: .omitted, time: .shortened))
                                            .font(.caption2)
                                            .foregroundStyle(.tertiary)
                                    }
                                }
                                .id(msg.id)
                            } else {
                                BookChatAssistantCard(
                                    message: msg,
                                    book: book,
                                    onJumpToChunk: { chunkIdx in
                                        jumpToChunk(bookID: book.id, chunkIndex: chunkIdx)
                                    },
                                    onOpenExercise: { exID in
                                        if let ex = Curriculum.exercise(exID) {
                                            state.activeQuickExercise = ex
                                        }
                                    },
                                    onSaveToJournal: {
                                        let entry = JournalEntry(
                                            title: "Book Guide Insight: \(book.title)",
                                            plainText: msg.text,
                                            tags: ["book-chat", "reading"]
                                        )
                                        state.upsertJournal(entry)
                                        state.statusBanner = "Saved Book Guide insight to Encrypted Journal"
                                    },
                                    onAskFollowUp: { followUp in
                                        state.sendBookChatMessage(followUp, book: book, currentChapter: currentChapter)
                                    }
                                )
                                .id(msg.id)
                            }
                        }

                        if state.isGeneratingBookChat {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 8) {
                                    ProgressView().controlSize(.mini)
                                    Text("Reading \(book.title)…")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.secondary)
                                }
                                if !state.streamingBookChatReply.isEmpty {
                                    StructuredChatMarkdownView(text: state.streamingBookChatReply)
                                }
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        Color.clear.frame(height: 1).id("bookChatBottom")
                    }
                    .padding(14)
                }
                .onChange(of: conv.messages.count) { _, _ in
                    withAnimation { proxy.scrollTo("bookChatBottom", anchor: .bottom) }
                }
            }

            Divider()

            // Quick context action chips & slash tools above input
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach([
                        ("/breathe", "/breathe Guide me through a breathing exercise for this chapter"),
                        ("/cbt", "/cbt Open a CBT thought record for a belief in this chapter"),
                        ("/homework", "/homework Turn this chapter into a daily homework practice"),
                        ("Key exercise", "What is the key exercise in this chapter and how do I do it step by step?"),
                        ("Summarize", "Summarize the core message of this chapter in 3 bullet points."),
                    ], id: \.0) { chip in
                        Button {
                            state.sendBookChatMessage(chip.1, book: book, currentChapter: currentChapter)
                        } label: {
                            Text(chip.0)
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(chip.0.hasPrefix("/") ? Color.accentColor.opacity(0.14) : Color.secondary.opacity(0.1), in: Capsule())
                                .foregroundStyle(chip.0.hasPrefix("/") ? Color.accentColor : .secondary)
                        }
                        .buttonStyle(.plain)
                        .disabled(state.isGeneratingBookChat)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
            }

            HStack(spacing: 8) {
                TextField("Ask \(book.title) a question…", text: $bookChatDraft, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.callout)
                    .lineLimit(1...4)
                    .padding(9)
                    .background(.background.secondary, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(.quaternary))
                    .onSubmit {
                        let q = bookChatDraft
                        bookChatDraft = ""
                        state.sendBookChatMessage(q, book: book, currentChapter: currentChapter)
                    }

                Button {
                    let q = bookChatDraft
                    bookChatDraft = ""
                    state.sendBookChatMessage(q, book: book, currentChapter: currentChapter)
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)
                .disabled(bookChatDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || state.isGeneratingBookChat)
            }
            .padding(12)
        }
    }

    private var emptyReaderState: some View {
        VStack(spacing: 12) {
            Image(systemName: "text.book.closed")
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(.tertiary)
            Text("No Ready Books in Reader")
                .font(.title3.weight(.semibold))
            Text("Open the Library tab to view or import PDF and EPUB books.")
                .font(.callout)
                .foregroundStyle(.secondary)
            Button("Go to Library") {
                state.selectedTab = .library
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Helpers

    private func performInBookSearch(book: BookRecord) {
        let q = inBookSearch.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { inBookSearchResults = []; return }
        Task {
            var opts = SearchOptions(limit: 12)
            opts.bookIDs = [book.id]
            opts.maxPerBook = 12
            inBookSearchResults = (try? await state.knowledgeBase.search(q, options: opts)) ?? []
        }
    }

    private func jumpToChunk(bookID: UUID, chunkIndex: Int) {
        if let chapIdx = state.activeReaderChapters.firstIndex(where: { $0.chunks.contains(where: { $0.index == chunkIndex }) }) {
            state.updateReaderChapter(bookID: bookID, chapterIndex: chapIdx)
            selectedChunkIndex = chunkIndex
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                scrollTargetChunkIndex = chunkIndex
            }
        }
    }

    private func exportBookStudyGuideToJournal(book: BookRecord, annotations: [BookAnnotation]) {
        var lines: [String] = [
            "Study Guide & Highlights — \(book.title) (\(book.author))",
            "Exported \(Date().formatted(date: .abbreviated, time: .shortened)) · \(annotations.count) annotations\n"
        ]
        for (i, ann) in annotations.enumerated() {
            let loc = ann.pageLabel.map { " (p. \($0))" } ?? ""
            lines.append("\(i + 1). [\(ann.color.label)] \(ann.chapterTitle)\(loc):")
            lines.append("   \"\(ann.highlightedText)\"")
            if !ann.note.isEmpty {
                lines.append("   Note: \(ann.note)")
            }
            lines.append("")
        }
        let entry = JournalEntry(
            title: "Study Guide: \(book.title)",
            plainText: lines.joined(separator: "\n"),
            tags: ["study-guide", "reading"]
        )
        state.upsertJournal(entry)
        state.statusBanner = "Compiled \(annotations.count) highlights into Encrypted Journal"
    }

    private func comparePassageAcrossOtherBooks(book: BookRecord, passageText: String) {
        crossBookSourceExcerpt = String(passageText.prefix(240))
        showingCrossBookSheet = true
        let otherIDs = Set(state.books.filter { $0.status == .ready && $0.id != book.id }.map(\.id))
        Task {
            var opts = SearchOptions(limit: 6)
            opts.bookIDs = otherIDs
            opts.maxPerBook = 1
            opts.diversity = 0.68
            let hits = (try? await state.knowledgeBase.search(String(passageText.prefix(320)), options: opts)) ?? []
            await MainActor.run {
                crossBookComparisonHits = hits
            }
        }
    }

    private var crossBookComparisonSheet: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cross-Library Passage Resonance (Other 21 Books)")
                        .font(.title3.weight(.bold))
                    Text("Comparing the selected passage against all other books in your encrypted library")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Close") { showingCrossBookSheet = false }
                    .buttonStyle(.borderedProminent)
            }
            .padding(16)
            .background(.bar)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("SELECTED PASSAGE")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                        Text("\"\(crossBookSourceExcerpt)…\"")
                            .font(.callout)
                            .italic()
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    ForEach(Array(crossBookComparisonHits.enumerated()), id: \.element.id) { idx, hit in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("[\(idx + 1)] \(hit.book.title)")
                                    .font(.subheadline.weight(.bold))
                                if !hit.book.author.isEmpty {
                                    Text("· \(hit.book.author)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("Open Book at Passage") {
                                    showingCrossBookSheet = false
                                    state.openBookInReader(hit.book.id, chunkIndex: hit.chunk.index)
                                }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.mini)
                            }
                            if !hit.chunk.location.isEmpty {
                                Text(hit.chunk.location)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(Color.accentColor)
                            }
                            Text(hit.chunk.text)
                                .font(.callout)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(14)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.quaternary))
                    }
                }
                .padding(20)
            }
        }
        .frame(minWidth: 740, minHeight: 520)
    }
}

// MARK: - Clean Book Paragraph Block (Editorial Typography + On-Hover/Click Floating Action Bar)

private struct ReaderParagraphBlock: View {
    @EnvironmentObject private var state: AppState
    let book: BookRecord
    let chapter: BookChapterSection
    let chunk: BookChunk
    let fontSize: Double
    var lineSpacing: Double = 7
    let annotations: [BookAnnotation]
    let isSelected: Bool
    var onSelect: () -> Void
    var onQuickHighlight: (HighlightColor, String, String) -> Void
    var onExplainParagraph: (String?) -> Void
    var onAskInBookChat: (String) -> Void
    var onSaveToJournal: (BookAnnotation) -> Void
    var onDeleteAnnotation: (UUID) -> Void
    var onCompareOtherBooks: (String) -> Void

    @State private var isHovered = false
    @State private var showingNoteEditor = false
    @State private var selectedExcerptText: String = ""
    @State private var noteDraft: String = ""
    @State private var chosenColor: HighlightColor = .amber

    private var primaryHighlight: BookAnnotation? {
        annotations.first
    }

    private var showActionBar: Bool {
        isHovered || isSelected || showingNoteEditor || !annotations.isEmpty
    }

    /// Cleans leading duplicate chapter heading echoes (e.g. "PROLOGUE FACING TRAUMA ") and drop-cap splits ("O ne" -> "One").
    private var displayParagraphText: String {
        var t = chunk.text.trimmingCharacters(in: .whitespacesAndNewlines)
        // Strip leading echoed chapter title if present at the very start of the paragraph
        let chapTokens = chapter.title
            .uppercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
        if !chapTokens.isEmpty {
            let prefixPattern = "^(?i)" + chapTokens.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: "[\\s:—–-]+") + "[\\s:—–-]*"
            if let r = t.range(of: prefixPattern, options: .regularExpression) {
                t.removeSubrange(r)
            }
        }
        // Repair PDF drop-cap split at the start of a chapter: "O ne does" -> "One does", "T he " -> "The "
        if let r = t.range(of: #"^([B-HJ-Z])\s+([a-z]{2,}\b)"#, options: .regularExpression) {
            let matched = String(t[r])
            let joined = matched.replacingOccurrences(of: " ", with: "")
            t.replaceSubrange(r, with: joined)
        }
        return t
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Subtle floating action bar — only visible when hovered, selected, or annotated
            if showActionBar {
                HStack(spacing: 8) {
                    Text("§\(chunk.index + 1)")
                        .font(.caption2.monospacedDigit().weight(.semibold))
                        .foregroundStyle(.tertiary)
                    if let p = chunk.pageLabel {
                        Text("· p. \(p)")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }

                    Spacer()

                    // 5 Highlight Color Swatches
                    HStack(spacing: 5) {
                        ForEach(HighlightColor.allCases) { color in
                            let isApplied = annotations.contains { $0.color == color }
                            Button {
                                onQuickHighlight(color, "", selectedExcerptText)
                            } label: {
                                Circle()
                                    .fill(highlightTint(color))
                                    .frame(width: 13, height: 13)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(isApplied ? Color.primary : Color.clear, lineWidth: 1.5)
                                    )
                            }
                            .buttonStyle(.plain)
                            .help("Highlight \(color.colorName): \(color.label)")
                        }
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color.secondary.opacity(0.09), in: Capsule())

                    Button {
                        var bmk = primaryHighlight ?? BookAnnotation(
                            bookID: book.id,
                            bookTitle: book.title,
                            chapterTitle: chapter.title,
                            chunkIndex: chunk.index,
                            pageLabel: chunk.pageLabel,
                            highlightedText: displayParagraphText,
                            color: .amber,
                            note: ""
                        )
                        bmk.isBookmarked.toggle()
                        state.addOrUpdateAnnotation(bmk)
                    } label: {
                        Image(systemName: (primaryHighlight?.isBookmarked == true) ? "bookmark.fill" : "bookmark")
                            .font(.caption)
                            .foregroundStyle((primaryHighlight?.isBookmarked == true) ? .orange : .secondary)
                    }
                    .buttonStyle(.borderless)
                    .help("Bookmark passage")

                    Button {
                        chosenColor = primaryHighlight?.color ?? .amber
                        noteDraft = primaryHighlight?.note ?? ""
                        if selectedExcerptText.isEmpty { selectedExcerptText = displayParagraphText }
                        showingNoteEditor.toggle()
                    } label: {
                        Label(annotations.isEmpty ? "Note" : "Edit Note", systemImage: "square.and.pencil")
                            .font(.caption2)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)

                    Button {
                        onExplainParagraph(selectedExcerptText.isEmpty ? nil : selectedExcerptText)
                    } label: {
                        Label("Explain", systemImage: "sparkles")
                            .font(.caption2.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)

                    Button {
                        let snippet = String((selectedExcerptText.isEmpty ? displayParagraphText : selectedExcerptText).prefix(160))
                        onAskInBookChat("In \(chapter.title), can you unpack this passage and how to apply it: \"\(snippet)…\"?")
                    } label: {
                        Label("Ask Book", systemImage: "bubble.left")
                            .font(.caption2)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)

                    Button {
                        onCompareOtherBooks(selectedExcerptText.isEmpty ? displayParagraphText : selectedExcerptText)
                    } label: {
                        Label("Compare 21 Books", systemImage: "books.vertical")
                            .font(.caption2)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .help("Find parallel passages across the other 21 books in your library")

                    Button {
                        state.startCreativePieceFromBookQuote(
                            book: book,
                            chapterTitle: chapter.title,
                            quote: selectedExcerptText.isEmpty ? displayParagraphText : selectedExcerptText
                        )
                    } label: {
                        Label("Poetic Seed", systemImage: "wand.and.stars")
                            .font(.caption2)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .help("Use this passage as a Mazza RES Receptive Poetry epigraph in the Creative Writing Studio")

                    Button {
                        let due = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
                        let hw = HomeworkAssignment(
                            title: "Practice from \(book.title)",
                            instructions: "Reflect on & practice from \(chapter.title): \"\(String(displayParagraphText.prefix(180)))…\"",
                            framework: .mindfulness,
                            dueDate: due,
                            frequency: .daily,
                            targetCount: 5
                        )
                        state.upsertHomework(hw)
                        state.statusBanner = "Created 5-day homework practice from book passage"
                    } label: {
                        Image(systemName: "checkmark.seal")
                            .font(.caption2)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .help("Turn this passage into a 5-day Homework practice")
                }
                .transition(.opacity)
            }

            // Editorial Book Paragraph Text
            HStack(alignment: .top, spacing: 12) {
                if let hl = primaryHighlight {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(highlightTint(hl.color))
                        .frame(width: 3.5)
                        .padding(.vertical, 2)
                }

                Text(attributedParagraph)
                    .font(.system(size: fontSize, weight: .regular, design: .serif))
                    .lineSpacing(lineSpacing)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                onSelect()
            }

            // Inline Note Editor
            if showingNoteEditor {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Highlight & Personal Note")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        ForEach(HighlightColor.allCases) { c in
                            Button {
                                chosenColor = c
                            } label: {
                                HStack(spacing: 3) {
                                    Circle().fill(highlightTint(c)).frame(width: 9, height: 9)
                                    Text(c.colorName).font(.caption2)
                                }
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(chosenColor == c ? highlightTint(c).opacity(0.24) : Color.secondary.opacity(0.08)))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    TextField("Phrase or passage to highlight…", text: $selectedExcerptText, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .font(.caption)
                        .lineLimit(1...3)

                    TextField("Write your personal note or reflection…", text: $noteDraft, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .font(.callout)
                        .lineLimit(2...4)

                    HStack {
                        Button("Cancel") { showingNoteEditor = false }
                            .controlSize(.small)
                        Spacer()
                        Button("Save Note") {
                            onQuickHighlight(chosenColor, noteDraft, selectedExcerptText)
                            showingNoteEditor = false
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                }
                .padding(12)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            // Attached Notes Display
            ForEach(annotations.filter { !$0.note.isEmpty }) { ann in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "quote.bubble.fill")
                        .font(.caption)
                        .foregroundStyle(highlightTint(ann.color))
                    Text(ann.note)
                        .font(.callout)
                        .foregroundStyle(.primary)
                    Spacer()
                    Button("To Journal") {
                        onSaveToJournal(ann)
                    }
                    .buttonStyle(.link)
                    .font(.caption2)
                    Button(role: .destructive) {
                        onDeleteAnnotation(ann.id)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(highlightTint(ann.color).opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(
                    primaryHighlight.map { highlightTint($0.color).opacity(0.09) }
                        ?? (isSelected ? Color.accentColor.opacity(0.06) : (isHovered ? Color.secondary.opacity(0.04) : Color.clear))
                )
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) {
                isHovered = hovering
            }
        }
    }

    private var attributedParagraph: AttributedString {
        let clean = displayParagraphText
        var attr = AttributedString(clean)
        for ann in annotations {
            let needle = ann.highlightedText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !needle.isEmpty else { continue }
            if let range = attr.range(of: needle, options: [.caseInsensitive]) {
                attr[range].backgroundColor = highlightTint(ann.color).opacity(0.26)
            }
        }
        return attr
    }
}

// MARK: - Cross-Book Highlights Explorer Sheet (All 22 Books)

private struct AllBooksHighlightsSheet: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var colorFilter: HighlightColor?

    private var filteredAnnotations: [BookAnnotation] {
        state.bookAnnotations.filter { ann in
            if let c = colorFilter, ann.color != c { return false }
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            if q.isEmpty { return true }
            return ann.highlightedText.localizedCaseInsensitiveContains(q)
                || ann.note.localizedCaseInsensitiveContains(q)
                || ann.bookTitle.localizedCaseInsensitiveContains(q)
                || ann.chapterTitle.localizedCaseInsensitiveContains(q)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("All Highlights & Marginalia (\(state.bookAnnotations.count))")
                        .font(.title3.weight(.bold))
                    Text("Filter by highlight color or search across your entire 22-book library")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.borderedProminent)
            }
            .padding(16)
            .background(.bar)

            Divider()

            HStack(spacing: 10) {
                TextField("Search highlights, notes, or book titles…", text: $searchText)
                    .textFieldStyle(.roundedBorder)

                Picker("Color", selection: $colorFilter) {
                    Text("All Colors").tag(HighlightColor?.none)
                    ForEach(HighlightColor.allCases) { color in
                        Text(color.label).tag(HighlightColor?.some(color))
                    }
                }
                .frame(width: 190)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            Divider()

            if filteredAnnotations.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "highlighter")
                        .font(.system(size: 34, weight: .light))
                        .foregroundStyle(.tertiary)
                    Text("No matching highlights yet")
                        .font(.headline)
                    Text("Select any text or paragraph while reading to highlight it in Amber, Emerald, Sky, Rose, or Lavender.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 400)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(filteredAnnotations) { ann in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(ann.color.label)
                                        .font(.caption2.weight(.bold))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 2)
                                        .background(Color.accentColor.opacity(0.14), in: Capsule())
                                    Text(ann.bookTitle)
                                        .font(.caption.weight(.semibold))
                                        .lineLimit(1)
                                    Text("· \(ann.chapterTitle)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                    Spacer()
                                    Button("Open Passage") {
                                        dismiss()
                                        state.openBookInReader(ann.bookID, chunkIndex: ann.chunkIndex)
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.mini)
                                }
                                Text("\"\(ann.highlightedText)\"")
                                    .font(.callout)
                                    .fixedSize(horizontal: false, vertical: true)
                                if !ann.note.isEmpty {
                                    Text("Note: \(ann.note)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(12)
                            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(.quaternary))
                        }
                    }
                    .padding(16)
                }
            }
        }
        .frame(minWidth: 740, minHeight: 540)
    }
}
