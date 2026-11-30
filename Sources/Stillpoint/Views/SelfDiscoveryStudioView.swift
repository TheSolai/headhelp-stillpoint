import SwiftUI
import Charts
import AppKit
import StillpointCore

struct SelfDiscoveryStudioView: View {
    @EnvironmentObject private var state: AppState
    @State private var selectedAssessmentID: String = "kokology-cube"
    @State private var studioTab: DiscoveryMode = .assessments
    @State private var shelfFilter: QuizShelfFilter = .all
    @State private var activeAnswers: [String: Int] = [:]
    @State private var isTakingQuiz = false
    @State private var inspectedEnneagramNumber: Int = 4

    enum QuizShelfFilter: String, CaseIterable, Identifiable {
        case all = "All (12)"
        case funGames = "Fun & Story Games (6)"
        case psychometric = "Psychometric & Clinical (6)"
        var id: String { rawValue }
    }

    enum DiscoveryMode: String, CaseIterable, Identifiable {
        case assessments = "Quizzes & Games (12)"
        case matchmaker = "Personality Matchmaker"
        case enneagramWheel = "9-Type Enneagram Wheel"
        case portrait = "My Holistic AI Portrait"

        var id: String { rawValue }
        var symbol: String {
            switch self {
            case .assessments: return "sparkles.rectangle.stack.fill"
            case .matchmaker: return "person.2.crop.square.stack.fill"
            case .enneagramWheel: return "circle.hexagongrid.fill"
            case .portrait: return "person.crop.rectangle.badge.plus"
            }
        }
    }

    private var filteredAssessments: [SelfDiscoveryAssessment] {
        switch shelfFilter {
        case .all: return SelfDiscoveryCatalog.all
        case .funGames: return SelfDiscoveryCatalog.all.filter(\.isFunOrScenarioQuiz)
        case .psychometric: return SelfDiscoveryCatalog.all.filter { !$0.isFunOrScenarioQuiz }
        }
    }

    private var selectedAssessment: SelfDiscoveryAssessment {
        SelfDiscoveryCatalog.assessment(selectedAssessmentID) ?? SelfDiscoveryCatalog.all[0]
    }

    private var savedResultForSelected: SelfDiscoveryResult? {
        state.selfDiscoveryResults.first { $0.assessmentID == selectedAssessment.id }
    }

    var body: some View {
        Group {
            switch studioTab {
            case .assessments:
                HSplitView {
                    assessmentsSidebar
                        .frame(minWidth: 295, idealWidth: 330, maxWidth: 380)
                    assessmentDetailOrPlayerPane
                        .frame(minWidth: 540)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .matchmaker:
                personalityMatchmakerView
            case .enneagramWheel:
                enneagramExplorerView
            case .portrait:
                holisticPortraitView
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 0) {
                topModeBar
                Divider()
            }
            .background(.bar)
        }
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    // MARK: - Top Mode Bar

    private var topModeBar: some View {
        HStack(spacing: 10) {
            ForEach(DiscoveryMode.allCases) { mode in
                let active = studioTab == mode
                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        studioTab = mode
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: mode.symbol)
                        Text(mode.rawValue)
                            .font(.caption.weight(active ? .bold : .medium))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(active ? Color.accentColor : Color.secondary.opacity(0.1))
                    )
                    .foregroundStyle(active ? .white : .primary)
                }
                .buttonStyle(.plain)
            }

            Spacer()

            if !state.selfDiscoveryResults.isEmpty {
                Text("\(state.selfDiscoveryResults.count)/\(SelfDiscoveryCatalog.all.count) assessments completed")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.teal)

                Button {
                    studioTab = .portrait
                    state.generateHolisticPersonalityPortrait()
                } label: {
                    Label("Synthesize AI Portrait", systemImage: "sparkles")
                        .font(.caption2.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(.indigo)
                .controlSize(.small)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 9)
        .background(.bar)
    }

    // MARK: - Left Sidebar: 6 Interactive Quizzes & Completed Badges

    private var assessmentsSidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Self-Discovery & Fun Quizzes")
                    .font(.headline)
                Text("Kokology Cube · Forest Walk · Archetype Match · Enneagram")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                HStack(spacing: 5) {
                    ForEach(QuizShelfFilter.allCases) { f in
                        let active = shelfFilter == f
                        Button {
                            shelfFilter = f
                            if let first = filteredAssessments.first {
                                selectedAssessmentID = first.id
                            }
                        } label: {
                            Text(f.rawValue)
                                .font(.system(size: 10, weight: active ? .bold : .medium))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(active ? Color.accentColor.opacity(0.22) : Color.secondary.opacity(0.08)))
                                .foregroundStyle(active ? Color.accentColor : .primary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.bar)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(filteredAssessments) { item in
                        let isSelected = item.id == selectedAssessment.id
                        let saved = state.selfDiscoveryResults.first { $0.assessmentID == item.id }

                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .top) {
                                Image(systemName: item.symbol)
                                    .font(.title3)
                                    .foregroundStyle(isSelected ? .white : Color.accentColor)
                                    .frame(width: 30, height: 30)
                                    .background(isSelected ? Color.accentColor : Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(item.title)
                                            .font(.subheadline.weight(.bold))
                                            .lineLimit(1)
                                        Spacer()
                                        if saved != nil {
                                            Image(systemName: "checkmark.seal.fill")
                                                .foregroundStyle(.green)
                                                .font(.caption)
                                        }
                                    }
                                    Text(item.categoryBadge)
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(Color.accentColor)
                                }
                            }

                            Text(item.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)

                            if let saved {
                                HStack {
                                    Text(saved.headlineResult)
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(.teal)
                                    Spacer()
                                    Text(saved.completedAt.formatted(date: .abbreviated, time: .omitted))
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.teal.opacity(0.1), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                            } else {
                                HStack {
                                    Label("\(item.questions.count) questions", systemImage: "list.number")
                                    Text("· ~\(item.estimatedMinutes) min")
                                    Spacer()
                                }
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                            }
                        }
                        .padding(11)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(isSelected ? Color.accentColor.opacity(0.14) : Color.secondary.opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(isSelected ? Color.accentColor.opacity(0.6) : .clear, lineWidth: 1.5)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .onTapGesture {
                            selectedAssessmentID = item.id
                            isTakingQuiz = false
                        }
                    }
                }
                .padding(12)
            }
        }
    }

    // MARK: - Right Pane: Interactive Quiz Player or Detailed Psychometric Profile

    @ViewBuilder
    private var assessmentDetailOrPlayerPane: some View {
        let assessment = selectedAssessment
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Header card
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(assessment.categoryBadge.uppercased())
                            .font(.caption2.weight(.bold))
                            .tracking(0.6)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.accentColor.opacity(0.15), in: Capsule())
                            .foregroundStyle(Color.accentColor)
                        Label("\(assessment.questions.count) items · ~\(assessment.estimatedMinutes) min", systemImage: "clock")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()

                        Button {
                            if isTakingQuiz {
                                isTakingQuiz = false
                            } else {
                                seedDefaultAnswers(for: assessment)
                                isTakingQuiz = true
                            }
                        } label: {
                            Label(
                                isTakingQuiz ? "Cancel Quiz" : (savedResultForSelected != nil ? "Retake Assessment" : "Begin Interactive Quiz"),
                                systemImage: isTakingQuiz ? "xmark" : "play.fill"
                            )
                        }
                        .buttonStyle(.borderedProminent)
                    }

                    Text(assessment.title)
                        .font(.title.weight(.bold))
                    Text(assessment.clinicalFoundation)
                        .font(.callout)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 6) {
                        Image(systemName: "books.vertical.fill")
                            .font(.caption)
                            .foregroundStyle(.teal)
                        Text("Grounded in your library: " + assessment.groundedInBooks.joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(18)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.quaternary))

                if isTakingQuiz {
                    interactiveQuizSheet(for: assessment)
                } else if let result = savedResultForSelected {
                    completedResultCard(result: result, assessment: assessment)
                } else {
                    interactiveQuizSheet(for: assessment)
                        .onAppear {
                            seedDefaultAnswers(for: assessment)
                        }
                }
            }
            .padding(24)
        }
    }

    private func seedDefaultAnswers(for assessment: SelfDiscoveryAssessment) {
        var dict: [String: Int] = [:]
        for q in assessment.questions {
            dict[q.id] = activeAnswers[q.id] ?? (q.scenarioOptions.isEmpty ? 3 : 0)
        }
        activeAnswers = dict
    }

    private func interactiveQuizSheet(for assessment: SelfDiscoveryAssessment) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(
                    assessment.isFunOrScenarioQuiz
                        ? "Picture each scene and pick the choice card that resonates most with your imagination:"
                        : "Rate each statement honestly from 1 (Rarely / Not like me) to 5 (Very true of me)"
                )
                .font(.subheadline.weight(.bold))
                Spacer()
                Button("Surprise / Demo Fill") {
                    for (idx, q) in assessment.questions.enumerated() {
                        if !q.scenarioOptions.isEmpty {
                            activeAnswers[q.id] = idx % q.scenarioOptions.count
                        } else {
                            activeAnswers[q.id] = [5, 4, 3, 5, 2, 4][idx % 6]
                        }
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
            }

            ForEach(Array(assessment.questions.enumerated()), id: \.element.id) { idx, q in
                if !q.scenarioOptions.isEmpty {
                    // Rich Interactive Scenario Choice Cards (for Kokology Cube, Forest Walk, Character Match, Aesthetic, Chronotype, Love Languages)
                    let pickedIdx = activeAnswers[q.id] ?? 0
                    VStack(alignment: .leading, spacing: 10) {
                        Text(q.text)
                            .font(.headline)
                            .foregroundStyle(.primary)

                        VStack(spacing: 8) {
                            ForEach(Array(q.scenarioOptions.enumerated()), id: \.offset) { optIdx, opt in
                                let isChosen = pickedIdx == optIdx
                                Button {
                                    activeAnswers[q.id] = optIdx
                                } label: {
                                    HStack(alignment: .center, spacing: 12) {
                                        Image(systemName: opt.symbol)
                                            .font(.title3)
                                            .foregroundStyle(isChosen ? .white : .purple)
                                            .frame(width: 34, height: 34)
                                            .background(isChosen ? Color.purple : Color.purple.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                                        Text(opt.label)
                                            .font(.callout.weight(isChosen ? .semibold : .regular))
                                            .foregroundStyle(.primary)
                                            .multilineTextAlignment(.leading)
                                            .fixedSize(horizontal: false, vertical: true)

                                        Spacer()

                                        Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
                                            .font(.title3)
                                            .foregroundStyle(isChosen ? .purple : .secondary)
                                    }
                                    .padding(12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(isChosen ? Color.purple.opacity(0.15) : Color.secondary.opacity(0.06))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(isChosen ? Color.purple.opacity(0.7) : Color.clear, lineWidth: 1.5)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(16)
                    .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.quaternary))
                } else {
                    let currentVal = activeAnswers[q.id] ?? 3
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .top) {
                            Text("\(idx + 1).")
                                .font(.subheadline.monospacedDigit().weight(.bold))
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 24, alignment: .leading)
                            Text(q.text)
                                .font(.body.weight(.medium))
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer()
                        }

                        HStack(spacing: 8) {
                            ForEach(1...5, id: \.self) { rating in
                                let selected = currentVal == rating
                                let label: String = {
                                    switch rating {
                                    case 1: return "1 · Rarely"
                                    case 2: return "2 · Slightly"
                                    case 3: return "3 · Neutral"
                                    case 4: return "4 · Often"
                                    default: return "5 · Very True"
                                    }
                                }()
                                Button {
                                    activeAnswers[q.id] = rating
                                } label: {
                                    Text(label)
                                        .font(.caption.weight(selected ? .bold : .medium))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 7)
                                        .background(
                                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                .fill(selected ? Color.accentColor : Color.secondary.opacity(0.09))
                                        )
                                        .foregroundStyle(selected ? .white : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.leading, 24)
                    }
                    .padding(14)
                    .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.quaternary))
                }
            }

            HStack {
                Spacer()
                Button {
                    let result = SelfDiscoveryCatalog.score(assessment: assessment, answers: activeAnswers)
                    state.recordSelfDiscoveryResult(result)
                    if let enNum = result.enneagramTypeNumber {
                        inspectedEnneagramNumber = enNum
                    }
                    isTakingQuiz = false
                } label: {
                    Label("Calculate My Profile & Therapeutic Insights", systemImage: "sparkles")
                        .font(.headline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
        }
    }

    private func completedResultCard(result: SelfDiscoveryResult, assessment: SelfDiscoveryAssessment) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // Headline Result Banner
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("YOUR ASSESSMENT RESULT")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.6)
                        .foregroundStyle(.teal)
                    Text(result.headlineResult)
                        .font(.title2.weight(.bold))
                    Text(result.subheadlineBadge)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                }
                Spacer()

                if let enNum = result.enneagramTypeNumber {
                    Button {
                        inspectedEnneagramNumber = enNum
                        studioTab = .enneagramWheel
                    } label: {
                        Label("Explore Type \(enNum) on Wheel", systemImage: "circle.hexagongrid.fill")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                Button {
                    state.exportSelfDiscoveryResultToJournal(result)
                } label: {
                    Label("Save to Encrypted Journal", systemImage: "book.closed.fill")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(.teal)
                .controlSize(.small)
            }
            .padding(18)
            .background(Color.teal.opacity(0.09), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.teal.opacity(0.28)))

            // Dimension Breakdown Chart
            VStack(alignment: .leading, spacing: 10) {
                Text("Psychometric Dimension Spectrum")
                    .font(.headline)

                Chart(result.dimensionScores) { pair in
                    BarMark(
                        x: .value("Score %", pair.percentage),
                        y: .value("Dimension", pair.label)
                    )
                    .foregroundStyle(Color.accentColor.gradient)
                    .cornerRadius(5)
                    .annotation(position: .trailing) {
                        Text("\(pair.percentage)%")
                            .font(.caption2.monospacedDigit().weight(.bold))
                            .foregroundStyle(.secondary)
                    }
                }
                .chartXScale(domain: 0...100)
                .frame(height: CGFloat(max(140, result.dimensionScores.count * 32)))
            }
            .padding(18)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.quaternary))

            // Detailed Clinical & Typological Interpretation
            VStack(alignment: .leading, spacing: 10) {
                StructuredChatMarkdownView(text: result.summaryMarkdown, fontSize: 14.5)
            }
            .padding(18)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.quaternary))

            // Tailored Therapeutic Practices
            VStack(alignment: .leading, spacing: 8) {
                Label("Recommended Stillpoint Practices for Your Profile", systemImage: "heart.text.square.fill")
                    .font(.headline)
                    .foregroundStyle(.indigo)

                ForEach(result.therapeuticPractices, id: \.self) { practice in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.indigo)
                            .font(.caption)
                            .padding(.top, 2)
                        Text(practice)
                            .font(.callout)
                    }
                }
            }
            .padding(18)
            .background(Color.indigo.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.indigo.opacity(0.25)))
        }
    }

    // MARK: - Interactive 9-Type Enneagram Wheel, Triads, Wings & Integration/Stress Arrows Explorer

    private var personalityMatchmakerView: some View {
        let match = PersonalityTypeMatchmaker.buildMatchProfile(from: state.selfDiscoveryResults)
        let matchedBook = state.books.first { $0.title.lowercased().contains(match.matchedLibraryBookTitle.prefix(16).lowercased()) } ?? state.books.first

        return ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Hero Signature Banner
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("YOUR PERSONALITY & ARCHETYPE MATCHMAKER")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(0.6)
                            .foregroundStyle(.purple)
                        Text(match.signatureTitle)
                            .font(.largeTitle.weight(.bold))
                        Text("Matching your completed quizzes to kindred literary characters, relationship compatibility, and your #1 soul-book in your 22-book library")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        studioTab = .assessments
                    } label: {
                        Label("Take More Quizzes", systemImage: "sparkles")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.purple)
                }
                .padding(20)
                .background(Color.purple.opacity(0.09), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.purple.opacity(0.28)))

                // Kindred Literary & Mythic Characters
                VStack(alignment: .leading, spacing: 10) {
                    Label("Your Kindred Literary, Mythic & Pop-Culture Counterparts", systemImage: "theatermasks.fill")
                        .font(.headline)
                        .foregroundStyle(.purple)

                    ForEach(match.kindredCharacters, id: \.self) { charLine in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "star.circle.fill")
                                .foregroundStyle(.purple)
                            Text(charLine)
                                .font(.body.weight(.medium))
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.purple.opacity(0.06), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                }
                .padding(18)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.quaternary))

                // Relationship & Friendship Compatibility Matrix
                HStack(alignment: .top, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Best Soul Allies & Natural Chemistry", systemImage: "heart.circle.fill")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.teal)
                        Text(match.bestSoulAllies)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.teal.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    VStack(alignment: .leading, spacing: 8) {
                        Label("Complementary Growth Partners", systemImage: "sparkles")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.indigo)
                        Text(match.complementaryGrowthMatch)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.indigo.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    VStack(alignment: .leading, spacing: 8) {
                        Label("Relational Friction Watch-Out", systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.orange)
                        Text(match.relationalFrictionWatchOut)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                // Soul-Book Match from the 22-Book Library + Ideal Weekend Ritual
                HStack(alignment: .top, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Your #1 Matched Book in Your 22-Book Library", systemImage: "text.book.closed.fill")
                            .font(.headline)
                            .foregroundStyle(Color.accentColor)
                        Text(match.matchedLibraryBookTitle)
                            .font(.title3.weight(.bold))
                        Text(match.matchedLibraryBookReason)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        if let matchedBook {
                            Button {
                                state.openBookInReader(matchedBook.id)
                            } label: {
                                Label("Open '\(matchedBook.title)' in Book Reader", systemImage: "book.fill")
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                            .padding(.top, 4)
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.quaternary))

                    VStack(alignment: .leading, spacing: 8) {
                        Label("Your Ideal Nervous-System Reset Ritual", systemImage: "cup.and.saucer.fill")
                            .font(.headline)
                            .foregroundStyle(.green)
                        Text(.init(match.idealWeekendRitual))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        Button {
                            let entry = JournalEntry(
                                title: "My Personality Matchmaker Profile: \(match.signatureTitle)",
                                plainText: """
                                # \(match.signatureTitle)
                                ## Kindred Characters
                                \(match.kindredCharacters.map { "- \($0)" }.joined(separator: "\n"))

                                ## Compatibility
                                - **Best Soul Allies**: \(match.bestSoulAllies)
                                - **Complementary Growth Match**: \(match.complementaryGrowthMatch)
                                - **Friction Watch-Out**: \(match.relationalFrictionWatchOut)

                                ## Matched Library Book
                                **\(match.matchedLibraryBookTitle)** — \(match.matchedLibraryBookReason)
                                """,
                                tags: ["matchmaker", "self-discovery"]
                            )
                            state.upsertJournal(entry)
                            state.statusBanner = "Saved Matchmaker Profile to Encrypted Journal"
                        } label: {
                            Label("Save Matchmaker Profile to Journal", systemImage: "book.closed.fill")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .padding(.top, 4)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.quaternary))
                }
            }
            .padding(24)
        }
    }

    private var enneagramExplorerView: some View {
        let activeType = EnneagramTypeProfile.profile(for: inspectedEnneagramNumber)
        let growthType = EnneagramTypeProfile.profile(for: activeType.integrationTarget)
        let stressType = EnneagramTypeProfile.profile(for: activeType.disintegrationTarget)

        return HSplitView {
            // Left: Interactive 9-Type Selector & Center Triads
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("THE 9 ENNEAGRAM ARCHETYPES")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)

                    ForEach(EnneagramTypeProfile.all) { item in
                        let selected = item.number == inspectedEnneagramNumber
                        Button {
                            inspectedEnneagramNumber = item.number
                        } label: {
                            HStack(spacing: 10) {
                                Text("\(item.number)")
                                    .font(.title3.monospacedDigit().weight(.bold))
                                    .foregroundStyle(selected ? .white : Color.accentColor)
                                    .frame(width: 34, height: 34)
                                    .background(selected ? Color.accentColor : Color.accentColor.opacity(0.14), in: Circle())

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title)
                                        .font(.subheadline.weight(.bold))
                                    Text(item.triad.shortTitle)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(selected ? Color.accentColor.opacity(0.15) : Color.secondary.opacity(0.05))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(14)
            }
            .frame(minWidth: 270, idealWidth: 300, maxWidth: 340)

            // Right: Deep-Dive into Selected Enneagram Type (Triad, Wings, Integration/Stress Arrows & Somatic Practice)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Header Banner
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(activeType.triad.rawValue.uppercased())
                                .font(.system(size: 10, weight: .bold))
                                .tracking(0.5)
                                .foregroundStyle(.teal)
                            Text(activeType.title)
                                .font(.largeTitle.weight(.bold))
                            Text(activeType.archetypeSubtitle)
                                .font(.title3)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            if let tmpl = WritingTemplates.template(activeType.recommendedWritingTemplateID) {
                                let p = WritingProject(templateID: tmpl.id, title: "\(tmpl.title) (Enneagram Type \(activeType.number))")
                                state.upsertWritingProject(p)
                                state.writingStudioOpenCreative = false
                                state.selectedTab = .writing
                            }
                        } label: {
                            Label("Start Type \(activeType.number) Writing Protocol", systemImage: "square.and.pencil")
                        }
                        .buttonStyle(.borderedProminent)
                    }

                    // Core Desire, Core Fear & Somatic Signature
                    HStack(alignment: .top, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("Core Motivation & Desire", systemImage: "flame.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.orange)
                            Text(activeType.coreDesire)
                                .font(.callout)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        VStack(alignment: .leading, spacing: 6) {
                            Label("Core Vulnerability & Fear", systemImage: "shield.lefthalf.filled")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.pink)
                            Text(activeType.coreFear)
                                .font(.callout)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    // Wings Card
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Adjacent Wings (Nuance & Balance)", systemImage: "bird.fill")
                            .font(.headline)
                        HStack(alignment: .top, spacing: 14) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(activeType.wingA.label)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Color.accentColor)
                                Text(activeType.wingA.description)
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                            VStack(alignment: .leading, spacing: 4) {
                                Text(activeType.wingB.label)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.purple)
                                Text(activeType.wingB.description)
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.purple.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                    .padding(16)
                    .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                    // Integration (Growth) & Disintegration (Stress) Arrows
                    HStack(alignment: .top, spacing: 14) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "arrow.up.right.circle.fill")
                                    .foregroundStyle(.green)
                                Text("Integration / Growth Arrow → Type \(activeType.integrationTarget)")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.green)
                                Spacer()
                                Button("Inspect Type \(activeType.integrationTarget)") {
                                    inspectedEnneagramNumber = activeType.integrationTarget
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.mini)
                            }
                            Text(growthType.title)
                                .font(.caption.weight(.semibold))
                            Text(activeType.integrationGrowthPractice)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.green.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.green.opacity(0.28)))

                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "arrow.down.right.circle.fill")
                                    .foregroundStyle(.orange)
                                Text("Stress / Overload Arrow → Type \(activeType.disintegrationTarget)")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.orange)
                                Spacer()
                                Button("Inspect Type \(activeType.disintegrationTarget)") {
                                    inspectedEnneagramNumber = activeType.disintegrationTarget
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.mini)
                            }
                            Text(stressType.title)
                                .font(.caption.weight(.semibold))
                            Text(activeType.disintegrationWarningSign)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.orange.opacity(0.28)))
                    }

                    // Strengths, Shadow & Somatic Practice
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Somatic Triad Pattern & Embodied Practice", systemImage: "figure.mind.and.body")
                            .font(.headline)
                            .foregroundStyle(.teal)
                        Text(activeType.triad.somaticFocus)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        Text("**Daily Somatic Antidote**: \(activeType.somaticPractice)")
                            .font(.callout)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.teal.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .padding(24)
            }
        }
    }

    // MARK: - Holistic AI Self-Discovery Portrait View

    private var holisticPortraitView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("My Holistic Self-Discovery & Personality Portrait")
                            .font(.title.weight(.bold))
                        Text("Synthesizing your Enneagram, Jungian Type, Big Five, 4F Survival Pattern, Attachment Compass & Elemental Balance with your 22-book library")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()

                    Button {
                        state.generateHolisticPersonalityPortrait()
                    } label: {
                        if state.isSynthesizingPortrait {
                            ProgressView().controlSize(.small)
                        } else {
                            Label("Generate / Refresh AI Portrait", systemImage: "sparkles")
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.indigo)
                    .disabled(state.selfDiscoveryResults.isEmpty || state.isSynthesizingPortrait)
                }

                if state.selfDiscoveryResults.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "circle.hexagongrid")
                            .font(.system(size: 40, weight: .light))
                            .foregroundStyle(.tertiary)
                        Text("Complete at Least One Quiz to Build Your Portrait")
                            .font(.title3.weight(.semibold))
                        Text("Switch to 'Interactive Quizzes & Tests' to take the Enneagram, Jungian Types, Big Five, 4F Survival, Attachment, or Elemental quiz.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        Button("Go to Interactive Quizzes") {
                            studioTab = .assessments
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 60)
                } else {
                    // Summary Grid of Completed Assessments
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: 12)], spacing: 12) {
                        ForEach(state.selfDiscoveryResults) { res in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(res.assessmentTitle)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.secondary)
                                Text(res.headlineResult)
                                    .font(.headline)
                                    .foregroundStyle(Color.accentColor)
                                Text(res.subheadlineBadge)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.quaternary))
                        }
                    }

                    if !state.holisticPortraitMarkdown.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Label("Stillpoint Guide Integrative Synthesis", systemImage: "sparkles")
                                    .font(.headline)
                                    .foregroundStyle(.indigo)
                                Spacer()
                                Button {
                                    let entry = JournalEntry(
                                        title: "My Holistic Self-Discovery Portrait",
                                        plainText: state.holisticPortraitMarkdown,
                                        tags: ["self-discovery", "portrait", "enneagram"]
                                    )
                                    state.upsertJournal(entry)
                                    state.statusBanner = "Saved Holistic Portrait to Encrypted Journal"
                                } label: {
                                    Label("Save Portrait to Journal", systemImage: "book.closed.fill")
                                        .font(.caption)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }

                            StructuredChatMarkdownView(text: state.holisticPortraitMarkdown, fontSize: 15)

                            if !state.holisticPortraitCitations.isEmpty {
                                Divider()
                                HStack(spacing: 8) {
                                    ForEach(Array(state.holisticPortraitCitations.enumerated()), id: \.element.id) { idx, cit in
                                        Button {
                                            state.openBookInReader(cit.bookID, chunkIndex: cit.chunkIndex)
                                        } label: {
                                            Label("[\(idx + 1)] \(String(cit.bookTitle.prefix(26)))", systemImage: "text.book.closed.fill")
                                                .font(.caption2)
                                        }
                                        .buttonStyle(.bordered)
                                        .controlSize(.mini)
                                    }
                                }
                            }
                        }
                        .padding(20)
                        .background(Color.indigo.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.indigo.opacity(0.28)))
                    }
                }
            }
            .padding(24)
        }
    }
}
