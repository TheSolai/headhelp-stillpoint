import SwiftUI
import Charts
import StillpointCore

struct TodayDashboardView: View {
    @EnvironmentObject private var state: AppState
    @State private var inlineMood: Double = 7
    @State private var inlineDistress: Double = 3
    @State private var dailyWisdomPassage: RetrievedPassage?

    private var isEveningMode: Bool {
        let hour = Calendar.current.component(.hour, from: Date())
        return hour >= 18 || hour < 5
    }

    private enum ArousalZone {
        case hyperarousal, optimalWindow, hypoarousal

        var title: String {
            switch self {
            case .hyperarousal: return "Above Window (Hyperarousal / High Alert)"
            case .optimalWindow: return "Inside Your Window of Tolerance (Grounded & Present)"
            case .hypoarousal: return "Below Window (Hypoarousal / Depleted or Numb)"
            }
        }

        var color: Color {
            switch self {
            case .hyperarousal: return .orange
            case .optimalWindow: return .teal
            case .hypoarousal: return .indigo
            }
        }

        var guidance: String {
            switch self {
            case .hyperarousal:
                return "Your nervous system is carrying elevated activation. Prioritize bottom-up down-regulation (extended exhale, cold water TIPP, or 5-4-3-2-1 orienting) before heavy cognitive work."
            case .optimalWindow:
                return "You are within your optimal regulation zone — a great time for a guided course module, therapeutic writing protocol, or reflective reading."
            case .hypoarousal:
                return "Energy is low or shut down. Use gentle upward activation: orienting to colours in the room, gentle shaking, warm tea, or compassionate self-talk."
            }
        }

        var recommendedExerciseID: String {
            switch self {
            case .hyperarousal: return "breath-extended-exhale"
            case .optimalWindow: return "rain"
            case .hypoarousal: return "orienting"
            }
        }
    }

    private var currentZone: ArousalZone {
        guard let latest = state.moodCheckIns.first else { return .optimalWindow }
        if latest.distress >= 7 || latest.emotions.contains("Anxious") || latest.emotions.contains("Overwhelmed") {
            return .hyperarousal
        }
        if latest.energy <= 3 || latest.mood <= 3 || latest.emotions.contains("Numb") {
            return .hypoarousal
        }
        return .optimalWindow
    }

    var body: some View {
        let summary = state.progressSummary
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                headerSection
                windowOfToleranceBanner
                metricsRow(summary: summary)
                resumeWhereYouLeftOffRow

                HStack(alignment: .top, spacing: 18) {
                    leftColumn
                    rightColumn
                }
            }
            .frame(maxWidth: 1160, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(nsColor: .windowBackgroundColor))
        .task {
            if dailyWisdomPassage == nil {
                let query = isEveningMode ? "calm sleep peace rest nervous system breath" : "window of tolerance presence resilience healing self-compassion"
                let hits = (try? await state.knowledgeBase.search(query, options: SearchOptions(limit: 5))) ?? []
                let dayIdx = (Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0)
                if !hits.isEmpty {
                    dailyWisdomPassage = hits[dayIdx % hits.count]
                }
            }
        }
    }

    // MARK: - Header with Morning/Evening Mode & Quick Regulation Dock

    private var headerSection: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Image(systemName: isEveningMode ? "moon.stars.fill" : "sun.max.fill")
                        .foregroundStyle(isEveningMode ? .indigo : .orange)
                    Text(isEveningMode ? "Evening Wind-Down & Reflection" : "Morning Anchor & Practice")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(isEveningMode ? .indigo : .orange)
                    Text("· Stance: \(state.profile.clinicalStance.shortTitle)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let summary = state.profile.personalityContextSummary, !summary.isEmpty {
                        Button {
                            state.selectedTab = .discover
                        } label: {
                            Label(summary, systemImage: "sparkles.rectangle.stack")
                                .font(.caption2.weight(.medium))
                                .lineLimit(1)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Color.purple.opacity(0.12), in: Capsule())
                                .foregroundStyle(.purple)
                        }
                        .buttonStyle(.plain)
                        .help("Your active personality context used by Stillpoint Guide")
                    }
                }
                Text("Today at Stillpoint")
                    .font(.largeTitle.weight(.bold))
                Text(Date().formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 8) {
                ForEach(Curriculum.exercises.prefix(4)) { ex in
                    Button {
                        state.activeQuickExercise = ex
                    } label: {
                        Label(ex.title, systemImage: ex.framework.symbol)
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
    }

    // MARK: - Live Window of Tolerance 3-Zone Gauge Banner

    private var windowOfToleranceBanner: some View {
        let zone = currentZone
        let latest = state.moodCheckIns.first
        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(zone.color)
                        .frame(width: 10, height: 10)
                    Text("WINDOW OF TOLERANCE GAUGE · \(zone.title.uppercased())")
                        .font(.system(size: 10.5, weight: .bold))
                        .tracking(0.5)
                        .foregroundStyle(zone.color)
                    if let latest {
                        Text("· Latest Check-In: Mood \(latest.mood)/10 · SUDs \(latest.distress)/10 · Energy \(latest.energy)/10")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                Text(zone.guidance)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let ex = Curriculum.exercise(zone.recommendedExerciseID) {
                Button {
                    state.activeQuickExercise = ex
                } label: {
                    Label("Regulate: \(ex.title)", systemImage: "waveform.path.ecg")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(zone.color)
                .controlSize(.small)
            }
        }
        .padding(14)
        .background(zone.color.opacity(0.09), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(zone.color.opacity(0.28), lineWidth: 1))
    }

    // MARK: - Metrics Row

    private func metricsRow(summary: ProgressSummary) -> some View {
        HStack(spacing: 12) {
            MetricTile(
                title: "Practice Streak",
                value: "\(summary.currentStreak) \(summary.currentStreak == 1 ? "day" : "days")",
                subtitle: "Longest: \(summary.longestStreak) days",
                symbol: "flame.fill",
                tint: .orange
            )
            MetricTile(
                title: "This Week",
                value: "\(summary.minutesThisWeek) min",
                subtitle: "\(summary.totalPracticeMinutes) min total practice",
                symbol: "clock.fill",
                tint: .teal
            )
            MetricTile(
                title: "Guided Modules",
                value: "\(summary.completedModules)",
                subtitle: "\(Curriculum.courses.count) tracks · \(summary.totalSessions) sessions",
                symbol: "checkmark.seal.fill",
                tint: .green
            )
            MetricTile(
                title: "7-Day Mood / SUDs",
                value: summary.averageMood7d.map { String(format: "%.1f / 10", $0) } ?? "No data",
                subtitle: summary.averageDistress7d.map { String(format: "Avg distress %.1f/10", $0) } ?? "Log a check-in below",
                symbol: "heart.text.square.fill",
                tint: .pink
            )
        }
    }

    // MARK: - 3-Card "Resume Where You Left Off" Strip (Course + Reader + Writing Protocol)

    private var resumeWhereYouLeftOffRow: some View {
        HStack(alignment: .top, spacing: 12) {
            // 1. Active Course Module
            if let next = state.nextRecommendedSession() {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Label("NEXT COURSE MODULE", systemImage: "play.circle.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color.accentColor)
                        Spacer()
                        FrameworkBadge(framework: next.course.framework)
                    }
                    Text(next.module.title)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                    Text("\(next.course.title) · \(next.module.minutes) min")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Button {
                        state.activeSession = next
                    } label: {
                        Label("Start Session", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
                .padding(14)
                .frame(maxWidth: .infinity, minHeight: 118, alignment: .leading)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.quaternary))
            }

            // 2. Active Book in Reader
            if let readerBook = state.activeReaderBook {
                let prog = state.bookReadingProgress[readerBook.id]
                let annsCount = state.annotations(for: readerBook.id).count
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Label("CONTINUE READING", systemImage: "text.book.closed.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.teal)
                        Spacer()
                        Text("\(annsCount) notes")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Text(readerBook.title)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                    Text("Chapter \((prog?.currentChapterIndex ?? 0) + 1) · \(readerBook.author.isEmpty ? "22-Book Library" : readerBook.author)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Button {
                        state.openBookInReader(readerBook.id)
                    } label: {
                        Label("Resume Book", systemImage: "book.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                .padding(14)
                .frame(maxWidth: .infinity, minHeight: 118, alignment: .leading)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.quaternary))
            }

            // 3. Active Therapeutic Writing Project
            let activeProject = state.writingProjects.first
            let tmpl = activeProject.flatMap { WritingTemplates.template($0.templateID) } ?? WritingTemplates.template("pennebaker-4day")
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label("THERAPEUTIC WRITING", systemImage: "square.and.pencil")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.indigo)
                    Spacer()
                    if let activeProject {
                        Text("\(activeProject.totalWords) words")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("12 protocols")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                Text(activeProject?.title ?? (tmpl?.title ?? "Pennebaker 4-Day Expressive Writing"))
                    .font(.subheadline.weight(.bold))
                    .lineLimit(1)
                Text(activeProject != nil ? "Prompt \((activeProject?.currentPromptIndex ?? 0) + 1) · Focus Mode ready" : "20-minute timed expressive writing protocol")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Button {
                    if activeProject == nil, let tmpl {
                        state.upsertWritingProject(WritingProject(templateID: tmpl.id, title: tmpl.title))
                    }
                    state.selectedTab = .writing
                } label: {
                    Label(activeProject != nil ? "Continue Writing" : "Start Writing Protocol", systemImage: "arrow.right.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 118, alignment: .leading)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.quaternary))
        }
    }

    // MARK: - Left Column

    private var leftColumn: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Daily Book Wisdom Quote Card from the 22-Book Library
            if let wisdom = dailyWisdomPassage {
                let cit = wisdom.citation(excerptWords: 48)
                CardContainer(title: "Daily Passage from Your \(state.books.count)-Book Library", symbol: "quote.opening", trailingText: wisdom.book.author) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\"\(cit.excerpt)\"")
                            .font(.system(size: 14.5, weight: .regular, design: .serif))
                            .italic()
                            .fixedSize(horizontal: false, vertical: true)
                        HStack {
                            Text("\(wisdom.book.title) · \(cit.location)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            Spacer()
                            Button {
                                state.openBookInReader(wisdom.book.id, chunkIndex: wisdom.chunk.index)
                            } label: {
                                Label("Read in Context", systemImage: "text.book.closed.fill")
                                    .font(.caption2)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                        }
                    }
                }
            }

            // Quick Somatic & Mood Check-In with Inline Sliders + Preset Chips
            CardContainer(title: "Quick Somatic & Mood Check-In", symbol: "heart.text.square") {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        ForEach([("Calm", 8, 2), ("Hopeful", 8, 2), ("Tired", 5, 4), ("Anxious", 4, 7), ("Overwhelmed", 3, 8)], id: \.0) { item in
                            Button {
                                state.logMood(MoodCheckIn(mood: item.1, distress: item.2, emotions: [item.0]))
                            } label: {
                                VStack(spacing: 3) {
                                    Text(item.0)
                                        .font(.caption.weight(.semibold))
                                    Text("M:\(item.1) · SUDs:\(item.2)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(moodScoreColor(item.1).opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Divider()

                    // Inline 1-tap slider bar
                    HStack(spacing: 12) {
                        Text("Mood \(Int(inlineMood))/10")
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .frame(width: 72, alignment: .leading)
                        Slider(value: $inlineMood, in: 1...10, step: 1)

                        Text("SUDs \(Int(inlineDistress))/10")
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .frame(width: 72, alignment: .leading)
                        Slider(value: $inlineDistress, in: 0...10, step: 1)

                        Button("Log Now") {
                            state.logMood(MoodCheckIn(mood: Int(inlineMood), distress: Int(inlineDistress)))
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }

                    HStack {
                        Button("Open full somatic & body sensation check-in…") {
                            state.showingMoodCheckIn = true
                        }
                        .buttonStyle(.link)
                        .font(.caption)
                        Spacer()
                    }
                }
            }

            CardContainer(title: "Daily Practice Minutes (14 Days)", symbol: "chart.bar.fill") {
                let series = ProgressAnalytics.practiceSeries(sessions: state.sessionRecords, days: 14)
                Chart(series) { pt in
                    BarMark(
                        x: .value("Day", pt.date, unit: .day),
                        y: .value("Minutes", pt.minutes)
                    )
                    .foregroundStyle(Color.teal.gradient)
                    .cornerRadius(4)
                }
                .frame(height: 135)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Right Column

    private var rightColumn: some View {
        VStack(alignment: .leading, spacing: 16) {
            CardContainer(title: "Personalised Therapeutic Recommendations", symbol: "sparkles") {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(state.recommendations) { rec in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: rec.symbol)
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 24, height: 24)
                                .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(rec.title)
                                    .font(.subheadline.weight(.semibold))
                                Text(rec.detail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer()
                            recommendationActionButton(rec)
                        }
                        if rec.id != state.recommendations.last?.id {
                            Divider()
                        }
                    }
                }
            }

            let activeHW = state.homeworkAssignments.filter { $0.status == .notStarted || $0.status == .inProgress }
            CardContainer(title: "Active Homework Checklist", symbol: "checkmark.seal", trailingText: "\(activeHW.count) pending") {
                if activeHW.isEmpty {
                    Text("No active homework assignments. Completing any course module or using `/homework` in Companion Chat assigns a structured practice.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(activeHW.prefix(4)) { hw in
                            HStack {
                                Button {
                                    state.logHomeworkRep(hw.id)
                                } label: {
                                    Image(systemName: hw.completionCount > 0 ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(hw.completionCount > 0 ? .green : .secondary)
                                }
                                .buttonStyle(.plain)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(hw.title)
                                        .font(.subheadline.weight(.semibold))
                                    Text("Due \(hw.dueDate.formatted(date: .abbreviated, time: .omitted)) · \(hw.completionCount)/\(hw.targetCount) reps")
                                        .font(.caption)
                                        .foregroundStyle(hw.isOverdue() ? Color.red : Color.secondary)
                                }
                                Spacer()
                                Button("Log Rep") {
                                    state.logHomeworkRep(hw.id)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                    }
                }
            }

            CardContainer(title: "Personal Grounding & Crisis Plan", symbol: "shield.lefthalf.filled") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Button("5-4-3-2-1 Grounding") {
                            state.activeQuickExercise = Curriculum.exercise("grounding-54321")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Button("Physiological Sigh") {
                            state.activeQuickExercise = Curriculum.exercise("physiological-sigh")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Button("Safe Place Imagery") {
                            state.activeQuickExercise = Curriculum.exercise("safe-place")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    Label("100% on-device AES-256-GCM vault encryption (SPV1 container format).", systemImage: "checkmark.shield.fill")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Label("Stillpoint is a self-help practice companion, not a substitute for clinical care. In a crisis, call or text 988.", systemImage: "phone.fill")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func recommendationActionButton(_ rec: TherapeuticRecommendation) -> some View {
        switch rec.kind {
        case .stabilization, .quickExercise:
            if let exID = rec.targetExerciseID, let ex = Curriculum.exercise(exID) {
                Button("Open") { state.activeQuickExercise = ex }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
        case .courseModule:
            if let cID = rec.targetCourseID, let mID = rec.targetModuleID,
               let c = Curriculum.course(cID), let m = Curriculum.module(cID, mID) {
                Button("Start") { state.activeSession = ActiveSessionTarget(course: c, module: m) }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
        case .homework:
            Button("View") { state.selectedTab = .homework }
                .buttonStyle(.bordered)
                .controlSize(.small)
        case .journaling:
            Button("Write") { state.selectedTab = .journal }
                .buttonStyle(.bordered)
                .controlSize(.small)
        case .writing:
            Button("Open") { state.selectedTab = .writing }
                .buttonStyle(.bordered)
                .controlSize(.small)
        }
    }
}

// MARK: - Full Mood & Somatic Check-In Sheet

struct MoodCheckInSheet: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var mood: Double = 6
    @State private var distress: Double = 3
    @State private var energy: Double = 5
    @State private var selectedEmotions: Set<String> = []
    @State private var selectedSensations: Set<String> = []
    @State private var note: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Mood & Somatic Check-In")
                .font(.title2.weight(.bold))
            Text("Track your overall mood, Subjective Units of Distress (SUDs 0–10), emotions, and where you feel them in your body.")
                .font(.callout)
                .foregroundStyle(.secondary)

            VStack(spacing: 10) {
                sliderRow("Overall Mood", value: $mood, range: 1...10, low: "1 (Very low)", high: "10 (Very good)")
                sliderRow("Distress (SUDs)", value: $distress, range: 0...10, low: "0 (Calm/settled)", high: "10 (Extreme)")
                sliderRow("Energy Level", value: $energy, range: 1...10, low: "1 (Depleted)", high: "10 (Alert)")
            }
            .padding(12)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 6) {
                Text("Emotions present")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                FlowChipGrid(items: EmotionCatalog.emotions, selection: $selectedEmotions)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Body sensations (interoception)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                FlowChipGrid(items: EmotionCatalog.sensations, selection: $selectedSensations)
            }

            TextField("Optional note (context, trigger, or what helped)…", text: $note, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(2...4)

            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save Check-In") {
                    let entry = MoodCheckIn(
                        mood: Int(mood.rounded()),
                        distress: Int(distress.rounded()),
                        energy: Int(energy.rounded()),
                        emotions: Array(selectedEmotions).sorted(),
                        bodySensations: Array(selectedSensations).sorted(),
                        note: note
                    )
                    state.logMood(entry)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 580)
    }

    private func sliderRow(_ label: String, value: Binding<Double>, range: ClosedRange<Double>, low: String, high: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(label).font(.subheadline.weight(.medium))
                Spacer()
                Text("\(Int(value.wrappedValue.rounded()))")
                    .font(.subheadline.monospacedDigit().weight(.bold))
            }
            Slider(value: value, in: range, step: 1)
            HStack {
                Text(low); Spacer(); Text(high)
            }
            .font(.caption2)
            .foregroundStyle(.tertiary)
        }
    }
}

struct FlowChipGrid: View {
    let items: [String]
    @Binding var selection: Set<String>

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 105), spacing: 6)], spacing: 6) {
            ForEach(items, id: \.self) { item in
                let isSelected = selection.contains(item)
                Button {
                    if isSelected { selection.remove(item) } else { selection.insert(item) }
                } label: {
                    Text(item)
                        .font(.caption.weight(isSelected ? .semibold : .regular))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill(isSelected ? Color.accentColor.opacity(0.22) : Color.secondary.opacity(0.08))
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 1)
                        )
                        .foregroundStyle(isSelected ? Color.accentColor : .primary)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
