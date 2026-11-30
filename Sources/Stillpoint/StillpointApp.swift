import SwiftUI
import AppKit
import StillpointCore

@main
struct StillpointApp: App {
    @StateObject private var state = AppState()
    @NSApplicationDelegateAdaptor(StillpointAppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup("Stillpoint") {
            RootWindowView()
                .environmentObject(state)
                .frame(minWidth: 1_100, minHeight: 700)
                .alert(
                    "Notice",
                    isPresented: Binding(
                        get: { state.errorMessage != nil },
                        set: { if !$0 { state.errorMessage = nil } }
                    )
                ) {
                    Button("OK", role: .cancel) { state.errorMessage = nil }
                } message: {
                    Text(state.errorMessage ?? "")
                }
                .overlay(alignment: .bottom) {
                    if let banner = state.statusBanner {
                        BannerToast(text: banner) {
                            withAnimation { state.statusBanner = nil }
                        }
                        .padding(.bottom, 18)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
        }
        .defaultSize(width: 1_240, height: 800)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Journal Entry") {
                    state.selectedTab = .journal
                    NotificationCenter.default.post(name: .stillpointNewJournalEntry, object: nil)
                }
                .keyboardShortcut("n", modifiers: [.command])

                Button("New Companion Conversation") {
                    state.selectedTab = .chat
                    state.createConversation()
                }
                .keyboardShortcut("n", modifiers: [.command, .shift])
            }
            CommandMenu("Navigate") {
                ForEach(Array(StillpointTab.allCases.enumerated()), id: \.element.id) { idx, tab in
                    let key: Character = idx < 9 ? Character("\(idx + 1)") : "0"
                    Button(tab.title) {
                        state.selectedTab = tab
                    }
                    .keyboardShortcut(KeyEquivalent(key), modifiers: [.command])
                }
                Divider()
                Button("Quick Command Palette…") {
                    state.showingCommandPalette = true
                }
                .keyboardShortcut("k", modifiers: [.command])
            }
            CommandMenu("Practice") {
                Button("Start Recommended Session") {
                    if let next = state.nextRecommendedSession() {
                        state.activeSession = next
                    }
                }
                .keyboardShortcut("r", modifiers: [.command])

                Button("Log Mood & Somatic Check-In") {
                    state.showingMoodCheckIn = true
                }
                .keyboardShortcut("m", modifiers: [.command, .shift])

                Divider()
                ForEach(Curriculum.exercises.prefix(5)) { ex in
                    Button(ex.title) {
                        state.activeQuickExercise = ex
                    }
                }
            }
            CommandMenu("Help") {
                Button("Contact Support…") {
                    openMail(StillpointSupport.Topic.feedback)
                }
                Button("Report a Bug…") {
                    openMail(StillpointSupport.Topic.bugReport)
                }
                Button("Stillpoint Showcase") {
                    open(StillpointSupport.showcaseURL)
                }
                Button("View Source Code on GitHub") {
                    open(StillpointSupport.repositoryURL)
                }
                Divider()
                Button("Donate with Monzo…") {
                    open(StillpointSupport.donationsURL)
                }
            }
        }

        Settings {
            SettingsWindowView()
                .environmentObject(state)
                .environment(\.settingsInitialSection, StillpointCapture.shared.settingsSection)
                .frame(width: 660, height: 580)
        }

        MenuBarExtra("Stillpoint", systemImage: "leaf.circle.fill") {
            StillpointMenuBarView()
                .environmentObject(state)
        }
        .menuBarExtraStyle(.window)
    }
}

final class StillpointAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }
}

/// Opens a `mailto:` URL composed for a given support topic.
func openMail(_ topic: StillpointSupport.Topic) {
    NSWorkspace.shared.open(topic.mailtoURL(appVersion: StillpointSupport.appVersion))
}

/// Opens an external link. Stillpoint never navigates anywhere without an explicit user action.
func open(_ url: URL) {
    NSWorkspace.shared.open(url)
}

extension Notification.Name {
    static let stillpointNewJournalEntry = Notification.Name("stillpoint.newJournalEntry")
}

// MARK: - Root Window & NavigationSplitView

struct RootWindowView: View {
    @EnvironmentObject private var state: AppState
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            StillpointSidebarView()
                .navigationSplitViewColumnWidth(min: 205, ideal: 225, max: 270)
        } detail: {
            detailPane
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    state.showingCommandPalette = true
                } label: {
                    Label("Search & Jump", systemImage: "command")
                }
                .help("Open Quick Command Palette across books, courses, writing, and tools (⌘K)")

                Button {
                    state.showingMoodCheckIn = true
                } label: {
                    Label("Check-In", systemImage: "heart.text.square")
                }
                .help("Log a mood, SUDs distress, and body sensation check-in (⇧⌘M)")

                if let next = state.nextRecommendedSession() {
                    Button {
                        state.activeSession = next
                    } label: {
                        Label("Start Session", systemImage: "play.fill")
                    }
                    .help("Start \(next.module.title) (⌘R)")
                }
            }
        }
        .sheet(item: $state.activeSession) { target in
            GuidedSessionSheet(course: target.course, module: target.module)
                .environmentObject(state)
        }
        .onAppear {
            // Dormant unless launched with --capture-screenshots.
            StillpointCapture.shared.beginIfRequested(state: state)
        }
        .sheet(item: $state.activeQuickExercise) { exercise in
            QuickExerciseSheet(exercise: exercise)
        }
        .sheet(isPresented: $state.showingMoodCheckIn) {
            MoodCheckInSheet()
                .environmentObject(state)
        }
        .sheet(isPresented: $state.showingCommandPalette) {
            GlobalCommandPaletteSheet()
                .environmentObject(state)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in
            state.flushAndSnapshotSync()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
            state.flushAndSnapshotSync()
        }
    }

    @ViewBuilder
    private var detailPane: some View {
        switch state.selectedTab {
        case .today:
            TodayDashboardView()
        case .courses:
            CoursesCatalogView()
        case .reader:
            BookReaderStudioView()
        case .chat:
            CompanionChatView()
        case .journal:
            JournalStudioView()
        case .writing:
            WritingStudioView()
        case .discover:
            SelfDiscoveryStudioView()
        case .homework:
            HomeworkTrackerView()
        case .library:
            KnowledgeLibraryView()
        case .progress:
            ProgressInsightsView()
        }
    }

    private var sidebarStatusFooter: some View {
        StillpointSidebarStatusFooter()
    }

    private func badgeCount(for tab: StillpointTab) -> Int {
        StillpointSidebarView.badgeCount(for: tab, state: state)
    }

    private var pinnedSidebarExercises: [Exercise] {
        StillpointSidebarView.pinnedExercises(state: state)
    }

    private func togglePinSidebarExercise(_ id: String) {
        StillpointSidebarView.togglePin(id, state: state)
    }
}

/// The app's navigation sidebar.
///
/// Kept as its own view so it can be rendered on its own — the screenshot harness hosts it in
/// a plain window, because a SwiftUI `List` inside a `NavigationSplitView` does not paint when
/// the view hierarchy is rasterised outside a real display.
struct StillpointSidebarView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        List(selection: $state.selectedTab) {
            Section {
                ForEach(StillpointTab.allCases) { tab in
                    Label(tab.title, systemImage: tab.symbol)
                        .badge(Self.badgeCount(for: tab, state: state))
                        .tag(tab)
                }
            }

            Section {
                ForEach(Self.pinnedExercises(state: state)) { ex in
                    Button {
                        state.activeQuickExercise = ex
                    } label: {
                        Label(ex.title, systemImage: ex.framework.symbol)
                            .font(.caption)
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                HStack {
                    Text("Quick Regulation")
                    Spacer()
                    Menu {
                        Text("Pin up to 5 Quick Exercises:")
                        Divider()
                        ForEach(Curriculum.exercises) { ex in
                            let isPinned = Self.pinnedExercises(state: state).contains(where: { $0.id == ex.id })
                            Button {
                                Self.togglePin(ex.id, state: state)
                            } label: {
                                HStack {
                                    Text(ex.title)
                                    if isPinned { Image(systemName: "checkmark") }
                                }
                            }
                        }
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.caption2)
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                    .help("Customize pinned quick-regulation exercises")
                }
            }
        }
        .listStyle(.sidebar)
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Stillpoint")
                    .font(.headline)
                Text("Personal Therapeutic Studio")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.bar)
        }
        .safeAreaInset(edge: .bottom) {
            StillpointSidebarStatusFooter()
        }
    }

    static func badgeCount(for tab: StillpointTab, state: AppState) -> Int {
        switch tab {
        case .homework:
            return state.homeworkAssignments.filter { $0.status == .notStarted || $0.status == .inProgress }.count
        case .reader:
            return state.bookAnnotations.count
        case .library:
            return state.books.filter { $0.status.isActive }.count
        default:
            return 0
        }
    }

    static func pinnedExercises(state: AppState) -> [Exercise] {
        if let ids = state.profile.pinnedSidebarExerciseIDs, !ids.isEmpty {
            let found = ids.compactMap { Curriculum.exercise($0) }
            if !found.isEmpty { return found }
        }
        return Array(Curriculum.exercises.prefix(4))
    }

    static func togglePin(_ id: String, state: AppState) {
        var current = state.profile.pinnedSidebarExerciseIDs ?? Curriculum.exercises.prefix(4).map(\.id)
        if let idx = current.firstIndex(of: id) {
            if current.count > 1 { current.remove(at: idx) }
        } else {
            current.append(id)
        }
        state.profile.pinnedSidebarExerciseIDs = Array(current.suffix(5))
        state.saveProfile()
    }
}

/// The status strip at the foot of the sidebar.
struct StillpointSidebarStatusFooter: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        let readyBooks = state.books.filter { $0.status == .ready }
        let totalChunks = readyBooks.reduce(0) { $0 + $1.chunkCount }
        return VStack(alignment: .leading, spacing: 5) {
            Divider()
            HStack(spacing: 6) {
                Image(systemName: "lock.shield.fill")
                    .foregroundStyle(.teal)
                Text(state.profile.aiMode.title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            if let lastBak = state.lastBackupDate {
                HStack(spacing: 5) {
                    Image(systemName: "externaldrive.badge.checkmark")
                        .foregroundStyle(.green)
                    Text("Auto-backup: \(lastBak.formatted(date: .omitted, time: .shortened))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Menu {
                ForEach(CompanionClinicalStance.allCases) { stance in
                    Button {
                        state.profile.clinicalStance = stance
                        state.saveProfile()
                        state.statusBanner = "Stance set to \(stance.shortTitle)"
                    } label: {
                        HStack {
                            Text(stance.title)
                            if state.profile.clinicalStance == stance { Image(systemName: "checkmark") }
                        }
                    }
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: state.profile.clinicalStance.symbol)
                        .foregroundStyle(.indigo)
                    Text("Guide: \(state.profile.clinicalStance.shortTitle)")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.indigo)
                }
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            HStack(spacing: 6) {
                Image(systemName: "books.vertical.fill")
                    .foregroundStyle(.secondary)
                if state.isIngestingFoundational {
                    ProgressView().controlSize(.mini)
                    Text("Indexing foundational library…")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else {
                    Text("\(readyBooks.count) books · \(totalChunks) passages")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.bar)
    }
}

// MARK: - macOS Menu Bar Quick-Regulation Extra & Global Command Palette (⌘K)

struct StillpointMenuBarView: View {
    @EnvironmentObject private var state: AppState
    @State private var quickMood: Double = 7
    @State private var quickSUDs: Double = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "leaf.circle.fill")
                    .foregroundStyle(.teal)
                Text("Stillpoint Quick Regulation")
                    .font(.subheadline.weight(.bold))
                Spacer()
                Text(state.profile.clinicalStance.shortTitle)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.indigo.opacity(0.15), in: Capsule())
                    .foregroundStyle(.indigo)
            }

            Divider()

            VStack(alignment: .leading, spacing: 4) {
                Text("1-Tap Mood & SUDs Check-In")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
                HStack {
                    Text("Mood \(Int(quickMood))")
                        .font(.caption2.monospacedDigit())
                        .frame(width: 52, alignment: .leading)
                    Slider(value: $quickMood, in: 1...10, step: 1)
                }
                HStack {
                    Text("SUDs \(Int(quickSUDs))")
                        .font(.caption2.monospacedDigit())
                        .frame(width: 52, alignment: .leading)
                    Slider(value: $quickSUDs, in: 0...10, step: 1)
                }
                Button("Log Check-In to Encrypted Vault") {
                    state.logMood(MoodCheckIn(mood: Int(quickMood), distress: Int(quickSUDs), note: "Logged from macOS Menu Bar"))
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .frame(maxWidth: .infinity)
            }

            Divider()

            Text("Instant Nervous-System Practices")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)

            ForEach(Curriculum.exercises.prefix(4)) { ex in
                Button {
                    NSApplication.shared.activate(ignoringOtherApps: true)
                    state.activeQuickExercise = ex
                } label: {
                    HStack {
                        Image(systemName: ex.framework.symbol)
                            .foregroundStyle(.teal)
                        Text(ex.title)
                            .font(.caption)
                        Spacer()
                        Text("\(ex.minutes)m")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }

            Divider()

            HStack {
                Button("Open Companion") {
                    NSApplication.shared.activate(ignoringOtherApps: true)
                    state.selectedTab = .chat
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button("Writing Studio") {
                    NSApplication.shared.activate(ignoringOtherApps: true)
                    state.selectedTab = .writing
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(14)
        .frame(width: 280)
    }
}

struct GlobalCommandPaletteSheet: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @FocusState private var focused: Bool

    private struct PaletteItem: Identifiable {
        let id: String
        let category: String
        let title: String
        let subtitle: String
        let symbol: String
        let tint: Color
        let action: () -> Void
    }

    private var allItems: [PaletteItem] {
        var list: [PaletteItem] = []

        // 1. Quick Exercises
        for ex in Curriculum.exercises {
            list.append(PaletteItem(
                id: "ex-\(ex.id)",
                category: "Quick Regulation",
                title: ex.title,
                subtitle: "\(ex.minutes)m · \(ex.summary)",
                symbol: ex.framework.symbol,
                tint: .teal,
                action: { state.activeQuickExercise = ex }
            ))
        }

        // 2. 22 Books
        for b in state.books where b.status == .ready {
            list.append(PaletteItem(
                id: "book-\(b.id)",
                category: "Book Reader",
                title: b.title,
                subtitle: "\(b.author) · \(b.chunkCount) passages",
                symbol: "text.book.closed.fill",
                tint: .accentColor,
                action: { state.openBookInReader(b.id) }
            ))
        }

        // 3. 12 Clinical Writing Protocols
        for tmpl in WritingTemplates.all {
            list.append(PaletteItem(
                id: "wt-\(tmpl.id)",
                category: "Writing Protocol",
                title: tmpl.title,
                subtitle: "\(tmpl.subtitle) · \(tmpl.protocolSource)",
                symbol: tmpl.symbol,
                tint: .indigo,
                action: {
                    let p = WritingProject(templateID: tmpl.id, title: tmpl.title)
                    state.upsertWritingProject(p)
                    state.writingStudioOpenCreative = false
                    state.selectedTab = .writing
                }
            ))
        }

        // 4. 6 Creative Writing Forms
        for form in CreativeWritingForm.allCases {
            list.append(PaletteItem(
                id: "cw-\(form.id)",
                category: "Creative Writing",
                title: form.title,
                subtitle: form.clinicalMechanism,
                symbol: form.symbol,
                tint: .purple,
                action: {
                    state.writingStudioOpenCreative = true
                    state.selectedTab = .writing
                }
            ))
        }

        // 5. 6 Self-Discovery & Enneagram Quizzes
        for quiz in SelfDiscoveryCatalog.all {
            list.append(PaletteItem(
                id: "quiz-\(quiz.id)",
                category: "Self-Discovery Quiz",
                title: quiz.title,
                subtitle: "\(quiz.categoryBadge) · \(quiz.subtitle)",
                symbol: quiz.symbol,
                tint: .orange,
                action: { state.selectedTab = .discover }
            ))
        }

        // 6. 10 Courses & Modules
        for c in Curriculum.courses {
            for m in c.modules {
                list.append(PaletteItem(
                    id: "mod-\(c.id)-\(m.id)",
                    category: "Course: \(c.title)",
                    title: m.title,
                    subtitle: "\(m.minutes)m · \(m.summary)",
                    symbol: "play.circle.fill",
                    tint: .green,
                    action: { state.activeSession = ActiveSessionTarget(course: c, module: m) }
                ))
            }
        }
        // 7. Your Journal Entries
        for entry in state.journalEntries.prefix(30) {
            list.append(PaletteItem(
                id: "jr-\(entry.id)",
                category: "Journal Entry",
                title: entry.title.isEmpty ? "Untitled Journal Entry" : entry.title,
                subtitle: String(entry.plainText.prefix(80)),
                symbol: "book.closed.fill",
                tint: .mint,
                action: { state.selectedTab = .journal }
            ))
        }

        // 8. Your Clinical & Creative Writing Drafts
        for proj in state.writingProjects {
            list.append(PaletteItem(
                id: "wp-\(proj.id)",
                category: "Writing Draft",
                title: proj.title,
                subtitle: "\(proj.totalWords) words · \(proj.reachedMilestones.count) milestones",
                symbol: "square.and.pencil",
                tint: .indigo,
                action: {
                    state.writingStudioOpenCreative = false
                    state.selectedTab = .writing
                }
            ))
        }
        for piece in state.creativeWritingPieces {
            list.append(PaletteItem(
                id: "cp-\(piece.id)",
                category: "Creative Draft",
                title: piece.title,
                subtitle: "\(piece.form.shortTitle) · \(piece.wordCount) words",
                symbol: piece.form.symbol,
                tint: .purple,
                action: {
                    state.activeCreativePieceID = piece.id
                    state.writingStudioOpenCreative = true
                    state.selectedTab = .writing
                }
            ))
        }

        // 9. Your Book Highlights
        for ann in state.bookAnnotations.prefix(40) {
            list.append(PaletteItem(
                id: "ann-\(ann.id)",
                category: "Highlight · \(ann.bookTitle)",
                title: String(ann.highlightedText.prefix(70)),
                subtitle: ann.note.isEmpty ? ann.chapterTitle : ann.note,
                symbol: "highlighter",
                tint: .yellow,
                action: { state.openBookInReader(ann.bookID, chunkIndex: ann.chunkIndex) }
            ))
        }

        return list
    }

    private var filteredItems: [PaletteItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty { return Array(allItems.prefix(24)) }
        return Array(allItems.filter {
            $0.title.lowercased().contains(q)
                || $0.subtitle.lowercased().contains(q)
                || $0.category.lowercased().contains(q)
        }.prefix(30))
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                TextField("Jump to any book, course module, writing protocol, creative form, or exercise…", text: $query)
                    .textFieldStyle(.plain)
                    .font(.title3)
                    .focused($focused)
                    .onSubmit {
                        if let first = filteredItems.first {
                            dismiss()
                            first.action()
                        }
                    }
                Button("ESC") { dismiss() }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
            }
            .padding(16)
            .background(.bar)

            Divider()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 6) {
                    ForEach(filteredItems) { item in
                        Button {
                            dismiss()
                            item.action()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: item.symbol)
                                    .font(.subheadline)
                                    .foregroundStyle(item.tint)
                                    .frame(width: 28, height: 28)
                                    .background(item.tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(item.title)
                                            .font(.subheadline.weight(.semibold))
                                        Text(item.category)
                                            .font(.system(size: 9.5, weight: .bold))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(item.tint.opacity(0.14), in: Capsule())
                                            .foregroundStyle(item.tint)
                                    }
                                    Text(item.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Image(systemName: "return")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(10)
                            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(14)
            }
        }
        .frame(width: 680, height: 480)
        .onAppear { focused = true }
    }
}

// MARK: - Shared UI Components

struct BannerToast: View {
    let text: String
    var onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.seal.fill")
                .foregroundStyle(.teal)
            Text(text)
                .font(.callout.weight(.medium))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(.quaternary))
        .shadow(color: .black.opacity(0.16), radius: 10, y: 4)
        .onTapGesture(perform: onDismiss)
        .task {
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            onDismiss()
        }
    }
}

struct MetricTile: View {
    let title: String
    let value: String
    let subtitle: String
    let symbol: String
    var tint: Color = .accentColor

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .foregroundStyle(tint)
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .contentTransition(.numericText())
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.quaternary))
    }
}

struct CardContainer<Content: View>: View {
    let title: String
    var symbol: String? = nil
    var trailingText: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                if let symbol {
                    Image(systemName: symbol)
                        .foregroundStyle(Color.accentColor)
                }
                Text(title)
                    .font(.headline)
                Spacer()
                if let trailingText {
                    Text(trailingText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.quaternary))
    }
}

struct FrameworkBadge: View {
    let framework: TherapeuticFramework

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: framework.symbol)
            Text(framework.shortTitle)
        }
        .font(.caption2.weight(.semibold))
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(frameworkColor(framework).opacity(0.16), in: Capsule())
        .foregroundStyle(frameworkColor(framework))
    }
}

func frameworkColor(_ f: TherapeuticFramework) -> Color {
    switch f {
    case .cbt: return .blue
    case .somatic: return .teal
    case .mindfulness: return .green
    case .traumaInformed: return .indigo
    case .artTherapy: return .orange
    case .complexPTSD: return .purple
    }
}

func moodScoreColor(_ score: Int) -> Color {
    switch score {
    case 8...10: return .teal
    case 6...7: return .green
    case 4...5: return .orange
    default: return .pink
    }
}

struct CitationCardView: View {
    let citation: Citation
    var index: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                if let index {
                    Text("[\(index)]")
                        .font(.caption.monospacedDigit().weight(.bold))
                        .foregroundStyle(Color.accentColor)
                }
                Text(citation.bookTitle)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                if !citation.author.isEmpty {
                    Text("· \(citation.author)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                if !citation.location.isEmpty {
                    Text("· \(citation.location)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }
            Text("\"\(citation.excerpt)\"")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct QuickExerciseSheet: View {
    @Environment(\.dismiss) private var dismiss
    let exercise: Exercise

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    FrameworkBadge(framework: exercise.framework)
                    Text(exercise.title)
                        .font(.title2.weight(.bold))
                    Text("\(exercise.minutes) min · \(exercise.summary)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            if let breath = exercise.breath {
                BreathingPacerView(pattern: breath)
                    .frame(height: 190)
            }

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(exercise.steps.enumerated()), id: \.offset) { idx, step in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(idx + 1)")
                            .font(.caption.weight(.bold))
                            .frame(width: 22, height: 22)
                            .background(Color.accentColor.opacity(0.18), in: Circle())
                            .foregroundStyle(Color.accentColor)
                        Text(step)
                            .font(.body)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            Spacer()

            HStack {
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 540, height: exercise.breath != nil ? 580 : 420)
    }
}
