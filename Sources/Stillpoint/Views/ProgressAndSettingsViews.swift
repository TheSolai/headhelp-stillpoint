import SwiftUI
import AppKit
import Charts
import UniformTypeIdentifiers
import StillpointCore

struct ProgressInsightsView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        let summary = state.progressSummary
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 12) {
                    MetricTile(
                        title: "Total Practice",
                        value: "\(summary.totalPracticeMinutes) min",
                        subtitle: "\(summary.totalSessions) completed sessions",
                        symbol: "hourglass",
                        tint: .teal
                    )
                    MetricTile(
                        title: "Session SUDs Drop",
                        value: summary.averageSessionDistressDrop.map { String(format: "-%.1f pts", $0) } ?? "—",
                        subtitle: "Average distress reduction per session",
                        symbol: "arrow.down.heart.fill",
                        tint: .green
                    )
                    MetricTile(
                        title: "Journal Volume",
                        value: "\(summary.journalWords.formatted()) words",
                        subtitle: "\(summary.journalCount) encrypted entries",
                        symbol: "book.closed.fill",
                        tint: .indigo
                    )
                    MetricTile(
                        title: "Homework Completed",
                        value: "\(summary.homeworkCompleted)",
                        subtitle: "\(summary.homeworkPending) currently active",
                        symbol: "checkmark.seal.fill",
                        tint: .orange
                    )
                }

                HStack(alignment: .top, spacing: 18) {
                    CardContainer(title: "Mood & Distress (SUDs) Trend — Last 30 Days", symbol: "waveform.path.ecg") {
                        let series = ProgressAnalytics.moodSeries(checkIns: state.moodCheckIns, days: 30)
                        if series.isEmpty {
                            Text("Log mood check-ins to visualize your mood and distress trajectory over time.")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .frame(height: 180)
                        } else {
                            Chart {
                                ForEach(series) { pt in
                                    LineMark(
                                        x: .value("Date", pt.date),
                                        y: .value("Score", pt.mood),
                                        series: .value("Metric", "Mood (1–10)")
                                    )
                                    .foregroundStyle(.teal)
                                    .interpolationMethod(.catmullRom)

                                    LineMark(
                                        x: .value("Date", pt.date),
                                        y: .value("Score", pt.distress),
                                        series: .value("Metric", "Distress SUDs (0–10)")
                                    )
                                    .foregroundStyle(.pink)
                                    .interpolationMethod(.catmullRom)
                                }
                            }
                            .chartYScale(domain: 0...10)
                            .frame(height: 200)
                        }
                    }

                    CardContainer(title: "Course Completion by Framework", symbol: "book.pages.fill") {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(Curriculum.courses) { course in
                                let done = course.modules.filter { state.isModuleCompleted(courseID: course.id, moduleID: $0.id) }.count
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        FrameworkBadge(framework: course.framework)
                                        Text(course.title)
                                            .font(.subheadline.weight(.medium))
                                        Spacer()
                                        Text("\(done)/\(course.modules.count)")
                                            .font(.caption.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                    }
                                    ProgressView(value: Double(done), total: Double(max(1, course.modules.count)))
                                        .tint(frameworkColor(course.framework))
                                }
                            }
                        }
                    }
                }

                CardContainer(title: "Writing, Creative Therapy & Self-Discovery", symbol: "sparkles.rectangle.stack.fill") {
                    let clinicalWords = state.writingProjects.reduce(0) { $0 + $1.totalWords }
                    let creativeWords = state.creativeWritingPieces.reduce(0) { $0 + $1.wordCount }
                    let journalWords = state.journalEntries.reduce(0) { $0 + $1.plainText.split { $0.isWhitespace || $0.isNewline }.count }
                    let avgCreative = state.creativeWritingPieces.compactMap { $0.latestEvaluation?.overallScore }
                    let creativeAvgStr = avgCreative.isEmpty ? "—" : String(format: "%.1f / 5.0", avgCreative.reduce(0, +) / Double(avgCreative.count))

                    HStack(spacing: 12) {
                        MetricTile(
                            title: "Therapeutic Words",
                            value: "\((clinicalWords + creativeWords + journalWords).formatted())",
                            subtitle: "\(state.writingProjects.count) clinical · \(state.creativeWritingPieces.count) creative · \(state.journalEntries.count) journal",
                            symbol: "square.and.pencil",
                            tint: .indigo
                        )
                        MetricTile(
                            title: "Creative 5-D Avg",
                            value: creativeAvgStr,
                            subtitle: "\(avgCreative.count) evaluated pieces",
                            symbol: "wand.and.stars",
                            tint: .purple
                        )
                        MetricTile(
                            title: "Self-Discovery",
                            value: "\(state.selfDiscoveryResults.count) / \(SelfDiscoveryCatalog.all.count)",
                            subtitle: state.profile.personalityContextSummary ?? "Complete quizzes to personalize AI",
                            symbol: "person.text.rectangle",
                            tint: .teal
                        )
                    }
                }

                CardContainer(title: "Recent Guided Session History", symbol: "clock.arrow.circlepath") {
                    if state.sessionRecords.isEmpty {
                        Text("No completed sessions yet.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    } else {
                        VStack(spacing: 8) {
                            ForEach(state.sessionRecords.prefix(10)) { rec in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(rec.moduleTitle)
                                            .font(.subheadline.weight(.semibold))
                                        Text(rec.startedAt.formatted(date: .abbreviated, time: .shortened))
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if let pre = rec.preDistress, let post = rec.postDistress {
                                        Text("SUDs \(pre) → \(post)")
                                            .font(.caption.monospacedDigit().weight(.semibold))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background((post <= pre ? Color.green : Color.orange).opacity(0.15), in: Capsule())
                                            .foregroundStyle(post <= pre ? .green : .orange)
                                    }
                                    Text("\(max(1, rec.activeSeconds / 60)) min")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                                Divider()
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: 1160, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Progress & Therapeutic Analytics")
                            .font(.headline)
                        Text("Longitudinal mood, distress (SUDs), practice consistency, and course completion")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("\(summary.totalPracticeMinutes) min · \(summary.totalSessions) sessions")
                        .font(.caption.monospacedDigit().weight(.semibold))
                        .foregroundStyle(.teal)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.teal.opacity(0.12), in: Capsule())
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                Divider()
            }
            .background(.bar)
        }
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

// MARK: - Settings sections

/// The tabs in the Settings window.
enum SettingsSection: Hashable {
    case ai
    case vault
    case library
    case about
}

private struct SettingsInitialSectionKey: EnvironmentKey {
    static let defaultValue: SettingsSection = .ai
}

extension EnvironmentValues {
    /// Which Settings tab to open on. Used by the screenshot harness to capture the
    /// contact panel; ordinary launches get the first tab.
    var settingsInitialSection: SettingsSection {
        get { self[SettingsInitialSectionKey.self] }
        set { self[SettingsInitialSectionKey.self] = newValue }
    }
}

// MARK: - Settings Window (AI Providers, Keychain MiniMax API Key, Vault Encryption & Backup)

struct SettingsWindowView: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.settingsInitialSection) private var initialSection
    @State private var selection: SettingsSection = .ai
    @State private var minimaxKeyInput = ""
    @State private var backupPassphrase = ""
    @State private var restorePassphrase = ""
    @State private var pendingRestoreSnapshot: VaultSnapshotInfo? = nil
    @State private var showingEraseConfirm = false

    private var storedMaskedKey: String? {
        guard let k = (try? state.keyStore.load(MiniMaxProvider.providerKey)) ?? nil, !k.isEmpty else { return nil }
        return APIKeyStore.mask(k)
    }

    var body: some View {
        TabView(selection: $selection) {
            aiSettingsTab
                .tabItem { Label("AI & MiniMax", systemImage: "cpu") }
                .tag(SettingsSection.ai)
            vaultSecurityTab
                .tabItem { Label("Encryption & Vault", systemImage: "lock.shield") }
                .tag(SettingsSection.vault)
            libraryTab
                .tabItem { Label("Library", systemImage: "books.vertical.fill") }
                .tag(SettingsSection.library)
            aboutTab
                .tabItem { Label("About Stillpoint", systemImage: "info.circle") }
                .tag(SettingsSection.about)
        }
        .padding(12)
        .onAppear { selection = initialSection }
    }

    /// Stillpoint ships with no bundled content. The user's own books are indexed from
    /// folders they register here.
    private var libraryTab: some View {
        Form {
            Section("Your Books") {
                Text("Stillpoint ships with no books of its own. Point it at a folder of books you own and it will index them on your Mac — encrypted, on-device, and never uploaded. You can also add individual files from the Library tab in the main window.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack {
                    Button("Add Library Folder…") {
                        let panel = NSOpenPanel()
                        panel.title = "Choose a folder of books to index"
                        panel.prompt = "Add Folder"
                        panel.canChooseFiles = false
                        panel.canChooseDirectories = true
                        panel.canCreateDirectories = false
                        panel.allowsMultipleSelection = false
                        if panel.runModal() == .OK, let url = panel.url {
                            state.addLibraryFolder(url)
                        }
                    }

                    Button("Index Now") {
                        Task { await state.indexLibraryFolders() }
                    }
                }

                if state.profile.libraryFolders.isEmpty {
                    Text("No folders registered yet.")
                        .font(.caption)
                    .foregroundStyle(.secondary)
                } else {
                    ForEach(state.profile.libraryFolders, id: \.self) { path in
                        HStack(spacing: 10) {
                            Image(systemName: "folder.fill")
                                .foregroundStyle(.teal)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(path)
                                    .font(.caption.monospaced())
                                    .lineLimit(2)
                                    .truncationMode(.middle)
                                Text("\(bookCount(inFolder: path)) indexed book(s)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button(role: .destructive) {
                                state.removeLibraryFolder(path)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption2)
                            }
                            .buttonStyle(.borderless)
                            .controlSize(.mini)
                        }
                    }
                }
            }

            Section("Conventional Folders") {
                Text("When no folder is registered, Stillpoint looks in these locations:")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(FoundationalLibrary.defaultFolderNames, id: \.self) { name in
                    LabeledContent(name) {
                        Text(FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(name).path)
                            .font(.caption2.monospaced())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func bookCount(inFolder path: String) -> Int {
        let indexed = Set(state.books.filter { $0.status == .ready }.map(\.sourceFileName))
        guard !indexed.isEmpty else { return 0 }
        let found = FoundationalLibrary.availableURLs(in: [URL(fileURLWithPath: path)])
        return found.filter { indexed.contains($0.lastPathComponent) }.count
    }

    private var aiSettingsTab: some View {
        Form {
            Section("Primary Processing Engine (On-Device First)") {
                Picker("AI Mode", selection: $state.profile.aiMode) {
                    ForEach(AIMode.allCases) { m in
                        Text(m.title).tag(m)
                    }
                }
                .onChange(of: state.profile.aiMode) { _, _ in state.saveProfile() }

                Picker("Response Detail", selection: $state.profile.responseLength) {
                    Text("Brief (~90 words)").tag(UserProfile.ResponseLength.brief)
                    Text("Balanced (~170 words)").tag(UserProfile.ResponseLength.balanced)
                    Text("Detailed (~280 words)").tag(UserProfile.ResponseLength.detailed)
                }
                .onChange(of: state.profile.responseLength) { _, _ in state.saveProfile() }

                let apple = AppleIntelligenceProvider()
                LabeledContent("Apple Intelligence Status") {
                    Label(
                        apple.isAvailable ? "Available on this Mac (FoundationModels + Neural Engine)" : (apple.unavailableReason ?? "Unavailable"),
                        systemImage: apple.isAvailable ? "checkmark.circle.fill" : "exclamationmark.triangle"
                    )
                    .foregroundStyle(apple.isAvailable ? .green : .orange)
                }
            }

            Section("Optional Extended Cloud AI — MiniMax (macOS Keychain)") {
                LabeledContent("Keychain Credential") {
                    if let masked = storedMaskedKey {
                        Label("Stored (\(masked))", systemImage: "key.fill")
                            .foregroundStyle(.green)
                    } else {
                        Label("Not configured", systemImage: "key.slash")
                            .foregroundStyle(.secondary)
                    }
                }

                SecureField("Enter MiniMax API Key…", text: $minimaxKeyInput)
                    .textFieldStyle(.roundedBorder)

                HStack {
                    Button("Save to Keychain") {
                        try? state.keyStore.save(minimaxKeyInput, for: MiniMaxProvider.providerKey)
                        minimaxKeyInput = ""
                        state.statusBanner = "MiniMax API key encrypted and saved in macOS Keychain"
                    }
                    .disabled(minimaxKeyInput.trimmingCharacters(in: .whitespaces).isEmpty)

                    if storedMaskedKey != nil {
                        Button("Remove Key", role: .destructive) {
                            try? state.keyStore.delete(MiniMaxProvider.providerKey)
                            state.statusBanner = "MiniMax API key removed from Keychain"
                        }
                    }
                }

                TextField("MiniMax Model", text: $state.profile.minimaxModel)
                    .onChange(of: state.profile.minimaxModel) { _, _ in state.saveProfile() }
                TextField("MiniMax Base URL", text: $state.profile.minimaxBaseURL)
                    .onChange(of: state.profile.minimaxBaseURL) { _, _ in state.saveProfile() }

                Toggle("I consent to sending conversation turns to MiniMax when MiniMax mode is selected", isOn: $state.profile.minimaxConsentGiven)
                    .onChange(of: state.profile.minimaxConsentGiven) { _, _ in state.saveProfile() }
                Toggle("Track local & API token usage statistics", isOn: $state.profile.usageTrackingEnabled)
                    .onChange(of: state.profile.usageTrackingEnabled) { _, _ in state.saveProfile() }
            }
        }
        .formStyle(.grouped)
    }

    private var vaultSecurityTab: some View {
        Form {
            Section("End-to-End Local Vault Encryption (SPV1 AES-256-GCM)") {
                LabeledContent("Vault Directory") {
                    Text(state.paths.vault.path)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
                Text("Every file in your vault is sealed with AES-256-GCM using a 256-bit master key in your login Keychain and per-file HKDF-SHA256 subkeys bound as Additional Authenticated Data (AAD), with automatic last-known-good .bak recovery.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Button("Verify Vault Integrity Now") {
                    _ = state.runIntegrityVerification()
                    state.statusBanner = "All \(state.integrityReports.count) encrypted containers verified OK"
                }

                ForEach(state.integrityReports) { rep in
                    HStack {
                        Image(systemName: rep.state == .ok ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(rep.state == .ok ? .green : .orange)
                        Text("\(rep.name).spv")
                            .font(.caption.monospaced())
                        Spacer()
                        Text("\(rep.state.rawValue.uppercased()) · \(rep.bytes) bytes")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section("Automatic Background Backups & Rolling Snapshots") {
                LabeledContent("Backup Folder") {
                    Text(state.paths.backups.path)
                        .font(.caption2.monospaced())
                        .foregroundStyle(.secondary)
                }
                LabeledContent("Last Automatic Snapshot") {
                    if let d = state.lastBackupDate {
                        Text(d.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.green)
                    } else {
                        Text("Pending")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Text("Stillpoint automatically saves all edits in the background and writes rolling AES-256-GCM encrypted snapshots (.spvault, keeping the 12 most recent) every 5 minutes on changes and whenever you leave or quit the app.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Button("Create Encrypted Snapshot Now") {
                    state.createBackgroundSnapshotNow(force: true)
                }

                if !state.availableSnapshots.isEmpty {
                    ForEach(state.availableSnapshots.prefix(6)) { snap in
                        HStack {
                            Image(systemName: "clock.arrow.circlepath")
                                .foregroundStyle(.teal)
                            Text(snap.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption.weight(.medium))
                            Spacer()
                            Text("\(snap.bytes / 1024) KB")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                            Button("Restore…") {
                                pendingRestoreSnapshot = snap
                            }
                            .controlSize(.mini)
                        }
                    }
                }
            }

            Section("Recently Deleted (30-Day Recovery Bin)") {
                if state.recentlyDeletedItems.isEmpty {
                    Text("Deleted journal entries, clinical writing projects, and creative pieces are held safely here for 30 days before permanent removal.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(state.recentlyDeletedItems) { item in
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(item.kind.rawValue)
                                        .font(.caption2.weight(.bold))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.secondary.opacity(0.14), in: Capsule())
                                    Text(item.title)
                                        .font(.caption.weight(.semibold))
                                        .lineLimit(1)
                                }
                                Text("\(item.preview) · Deleted \(item.deletedAt.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Button("Restore") {
                                state.restoreDeletedItem(item)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.teal)
                            .controlSize(.mini)

                            Button(role: .destructive) {
                                state.permanentlyDeleteItem(item.id)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption2)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                        }
                    }

                    Button("Empty Recently Deleted", role: .destructive) {
                        state.emptyRecentlyDeleted()
                    }
                    .font(.caption)
                }
            }

            Section("Portable Passphrase-Encrypted Backup (.spbackup)") {
                SecureField("Backup / Restore Passphrase…", text: $backupPassphrase)
                    .textFieldStyle(.roundedBorder)

                HStack {
                    Button("Export Encrypted Backup…") {
                        let panel = NSSavePanel()
                        panel.title = "Export Passphrase-Encrypted Stillpoint Backup"
                        panel.nameFieldStringValue = "Stillpoint-Backup-\(Date().formatted(date: .numeric, time: .omitted).replacingOccurrences(of: "/", with: "-")).spbackup"
                        if panel.runModal() == .OK, let url = panel.url {
                            do {
                                try state.exportEncryptedBackup(passphrase: backupPassphrase, to: url)
                            } catch {
                                state.errorMessage = error.localizedDescription
                            }
                        }
                    }
                    .disabled(backupPassphrase.count < 4)

                    Button("Restore from Backup…") {
                        let panel = NSOpenPanel()
                        panel.title = "Select Passphrase-Encrypted Stillpoint Backup (.spbackup)"
                        panel.canChooseFiles = true
                        panel.canChooseDirectories = false
                        if panel.runModal() == .OK, let url = panel.url {
                            do {
                                _ = try state.importEncryptedBackup(passphrase: backupPassphrase, from: url)
                            } catch {
                                state.errorMessage = "Restore failed: \(error.localizedDescription)"
                            }
                        }
                    }
                    .disabled(backupPassphrase.count < 4)
                }
            }

            Section("Danger Zone") {
                Button("Erase All Personal Vault Data…", role: .destructive) {
                    showingEraseConfirm = true
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog(
            "Restore vault from snapshot \(pendingRestoreSnapshot?.createdAt.formatted(date: .abbreviated, time: .shortened) ?? "")?",
            isPresented: Binding(get: { pendingRestoreSnapshot != nil }, set: { if !$0 { pendingRestoreSnapshot = nil } }),
            titleVisibility: .visible
        ) {
            Button("Restore Snapshot", role: .destructive) {
                if let snap = pendingRestoreSnapshot {
                    state.restoreSnapshot(snap)
                }
                pendingRestoreSnapshot = nil
            }
            Button("Cancel", role: .cancel) { pendingRestoreSnapshot = nil }
        }
        .confirmationDialog("Erase all personal data from your vault?", isPresented: $showingEraseConfirm, titleVisibility: .visible) {
            Button("Erase Everything", role: .destructive) { state.eraseAllPersonalData() }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var aboutTab: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Stillpoint \(StillpointSupport.appVersion)")
                        .font(.title.weight(.bold))
                    Text("Native macOS Personal Mental Health & Therapeutic Workbook Studio")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    Text("Everything you write stays on your Mac, encrypted. Stillpoint never phones home.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Contact & Support") {
                Text("Questions, bug reports, corrections to a crisis contact, or a feature you'd like — email is the fastest way to reach the person who builds Stillpoint. It opens your usual mail app with everything but your message already filled in.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                ForEach(StillpointSupport.Topic.allCases, id: \.rawValue) { topic in
                    Button {
                        openMail(topic)
                    } label: {
                        HStack {
                            Label(topic.rawValue, systemImage: topic == .bugReport ? "ladybug" : "envelope")
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Divider()

                LabeledContent("Email") {
                    Button(StillpointSupport.contactEmail) {
                        openMail(.question)
                    }
                    .buttonStyle(.link)
                    .font(.caption)
                }

                LabeledContent("Source Code") {
                    Button("View on GitHub") {
                        open(StillpointSupport.repositoryURL)
                    }
                    .buttonStyle(.link)
                    .font(.caption)
                }

                LabeledContent("Report a Bug") {
                    Button("Open an Issue") {
                        open(StillpointSupport.newIssueURL)
                    }
                    .buttonStyle(.link)
                    .font(.caption)
                }
            }

            Section("Support the Project") {
                Text("Stillpoint is MIT licensed and free forever — there is no subscription, no trial, and nothing locked behind a paywall. If it helped, a Monzo donation keeps the work going.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Button {
                    open(StillpointSupport.donationsURL)
                } label: {
                    HStack {
                        Label("Donate with Monzo", systemImage: "heart.circle.fill")
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Text(StillpointSupport.donationsLabel)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }

            Section("Crisis Support Region") {
                Picker("Region", selection: $state.profile.crisisRegion) {
                    ForEach(CrisisResources.regions, id: \.self) { r in
                        Text(r).tag(r)
                    }
                }
                .onChange(of: state.profile.crisisRegion) { _, _ in state.saveProfile() }

                ForEach(CrisisResources.resources(for: state.profile.crisisRegion)) { res in
                    LabeledContent(res.name) {
                        Text("\(res.contact) (\(res.detail))")
                            .font(.caption)
                    }
                }
            }

            Section("Important") {
                Text("Stillpoint is a self-reflection and psychoeducation tool. It is not a medical device, it does not diagnose, and it does not replace care from a qualified clinician. If you are in crisis, please use the crisis contacts above or your local emergency number.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private func openMail(_ topic: StillpointSupport.Topic) {
        open(topic.mailtoURL(appVersion: StillpointSupport.appVersion))
    }

    private func open(_ url: URL) {
        NSWorkspace.shared.open(url)
    }
}
