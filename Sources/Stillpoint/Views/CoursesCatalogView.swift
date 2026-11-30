import SwiftUI
import AppKit
import Combine
import StillpointCore

struct CoursesCatalogView: View {
    @EnvironmentObject private var state: AppState
    @State private var selectedCourseID: String = Curriculum.courses.first?.id ?? "stabilization"

    private var selectedCourse: Course {
        Curriculum.course(selectedCourseID) ?? Curriculum.courses.first!
    }

    var body: some View {
        HSplitView {
            courseListSidebar
                .frame(minWidth: 250, idealWidth: 280, maxWidth: 340)
            courseDetailPane
                .frame(minWidth: 520)
        }
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var courseListSidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Therapeutic Courses")
                    .font(.headline)
                let totalModules = Curriculum.courses.reduce(0) { $0 + $1.modules.count }
                Text("\(Curriculum.courses.count) evidence-based tracks · \(totalModules) guided modules")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.bar)

            Divider()

            ScrollView {
                VStack(spacing: 8) {
                    ForEach(Curriculum.courses) { course in
                        let completedCount = course.modules.filter { state.isModuleCompleted(courseID: course.id, moduleID: $0.id) }.count
                        let isSelected = course.id == selectedCourse.id
                        Button {
                            selectedCourseID = course.id
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    FrameworkBadge(framework: course.framework)
                                    Spacer()
                                    Text("\(completedCount)/\(course.modules.count)")
                                        .font(.caption2.monospacedDigit().weight(.semibold))
                                        .foregroundStyle(.secondary)
                                }
                                Text(course.title)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.primary)
                                Text(course.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                ProgressView(value: Double(completedCount), total: Double(max(1, course.modules.count)))
                                    .tint(frameworkColor(course.framework))
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(isSelected ? frameworkColor(course.framework).opacity(0.14) : Color.secondary.opacity(0.05))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .strokeBorder(isSelected ? frameworkColor(course.framework).opacity(0.6) : Color.clear, lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(10)
            }
        }
    }

    private var courseDetailPane: some View {
        let course = selectedCourse
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        FrameworkBadge(framework: course.framework)
                        Label("\(course.modules.count) modules", systemImage: "list.bullet.rectangle")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Label("~\(course.totalMinutes) min total", systemImage: "clock")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Text(course.title)
                        .font(.largeTitle.weight(.bold))
                    Text(course.overview)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if !course.groundedIn.isEmpty {
                        HStack(spacing: 6) {
                            Image(systemName: "books.vertical.fill")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("Grounded in: " + course.groundedIn.joined(separator: " · "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 2)
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.quaternary))

                Text("Course Modules")
                    .font(.title3.weight(.bold))

                VStack(spacing: 12) {
                    ForEach(Array(course.modules.enumerated()), id: \.element.id) { index, mod in
                        let isDone = state.isModuleCompleted(courseID: course.id, moduleID: mod.id)
                        HStack(alignment: .top, spacing: 14) {
                            ZStack {
                                Circle()
                                    .fill(isDone ? Color.green.opacity(0.18) : frameworkColor(course.framework).opacity(0.15))
                                    .frame(width: 36, height: 36)
                                if isDone {
                                    Image(systemName: "checkmark")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(.green)
                                } else {
                                    Text("\(index + 1)")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(frameworkColor(course.framework))
                                }
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(mod.title)
                                        .font(.headline)
                                    if isDone {
                                        Text("Completed")
                                            .font(.caption2.weight(.semibold))
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 2)
                                            .background(Color.green.opacity(0.16), in: Capsule())
                                            .foregroundStyle(.green)
                                    }
                                    Spacer()
                                    Label("\(mod.minutes) min", systemImage: "clock")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Text(mod.summary)
                                    .font(.callout)
                                    .foregroundStyle(.secondary)

                                // Step type badges
                                HStack(spacing: 6) {
                                    ForEach(mod.steps) { step in
                                        HStack(spacing: 3) {
                                            Image(systemName: step.symbol)
                                            Text(step.title)
                                                .lineLimit(1)
                                        }
                                        .font(.caption2)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(Color.secondary.opacity(0.08), in: Capsule())
                                        .foregroundStyle(.secondary)
                                    }
                                }

                                if let hw = mod.homework {
                                    Label("Homework: \(hw.title)", systemImage: "checkmark.seal")
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                            }

                            Button {
                                state.activeSession = ActiveSessionTarget(course: course, module: mod)
                            } label: {
                                Label(isDone ? "Repeat" : "Start", systemImage: "play.fill")
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(frameworkColor(course.framework))
                        }
                        .padding(16)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.quaternary))
                    }
                }
            }
            .padding(24)
        }
    }
}

// MARK: - Interactive Multi-Modal Guided Session Player

struct GuidedSessionSheet: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss

    let course: Course
    let module: CourseModule

    @State private var stepIndex: Int = 0
    @State private var record: SessionRecord
    @State private var preMood: Double = 5
    @State private var preDistress: Double = 5
    @State private var postMood: Double = 7
    @State private var postDistress: Double = 3
    @State private var checkedInStart = false
    @State private var inClosingCheckOut = false
    @State private var assignHomework = true
    @State private var elapsedSeconds: Int = 0
    @State private var stepTimerRemaining: Int = 0
    @State private var stepTimerRunning = false
    @State private var libraryPassages: [RetrievedPassage] = []
    @State private var checklistSelections: Set<String> = []
    @State private var drawingStrokes: [[CGPoint]] = []
    @State private var currentStroke: [CGPoint] = []
    @State private var strokeColors: [Color] = []
    @State private var activeColor: Color = .teal

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(course: Course, module: CourseModule) {
        self.course = course
        self.module = module
        _record = State(initialValue: SessionRecord(courseID: course.id, moduleID: module.id, moduleTitle: module.title, plannedMinutes: module.minutes))
    }

    private var currentStep: SessionStep {
        module.steps[min(max(0, stepIndex), module.steps.count - 1)]
    }

    var body: some View {
        VStack(spacing: 0) {
            sessionHeader
            Divider()

            if !checkedInStart {
                preSessionCheckInView
            } else if inClosingCheckOut {
                postSessionCheckOutView
            } else {
                stepContentView(currentStep)
            }

            Divider()
            sessionFooter
        }
        .frame(width: 820, height: 640)
        .onReceive(ticker) { _ in
            if checkedInStart && !inClosingCheckOut {
                elapsedSeconds += 1
            }
            if stepTimerRunning && stepTimerRemaining > 0 {
                stepTimerRemaining -= 1
                if stepTimerRemaining == 0 { stepTimerRunning = false }
            }
        }
    }

    private var sessionHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    FrameworkBadge(framework: course.framework)
                    Text(course.title)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                Text(module.title)
                    .font(.title3.weight(.bold))
            }
            Spacer()
            if checkedInStart && !inClosingCheckOut {
                HStack(spacing: 6) {
                    ForEach(Array(module.steps.enumerated()), id: \.element.id) { i, s in
                        Capsule()
                            .fill(i < stepIndex ? Color.green : (i == stepIndex ? Color.accentColor : Color.secondary.opacity(0.25)))
                            .frame(width: 28, height: 6)
                    }
                }
                Text("Step \(stepIndex + 1) of \(module.steps.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .padding(.leading, 8)
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 14)
        .background(.bar)
    }

    private var preSessionCheckInView: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Before we begin")
                .font(.title2.weight(.bold))
            Text("Take one slow breath and rate where your mood and distress (SUDs) are starting today. This lets Stillpoint show you how much each session helps.")
                .font(.callout)
                .foregroundStyle(.secondary)

            VStack(spacing: 14) {
                HStack {
                    Text("Starting Mood (1–10)").font(.subheadline.weight(.medium))
                    Spacer()
                    Text("\(Int(preMood)) / 10").font(.subheadline.monospacedDigit().weight(.bold))
                }
                Slider(value: $preMood, in: 1...10, step: 1)

                HStack {
                    Text("Starting Distress / SUDs (0–10)").font(.subheadline.weight(.medium))
                    Spacer()
                    Text("\(Int(preDistress)) / 10").font(.subheadline.monospacedDigit().weight(.bold))
                }
                Slider(value: $preDistress, in: 0...10, step: 1)

                if preDistress >= 7 {
                    HStack(spacing: 10) {
                        Image(systemName: "waveform.path.ecg")
                            .foregroundStyle(.teal)
                        Text("Your starting SUDs is elevated (\(Int(preDistress))/10). Consider doing a 60-second Extended-Exhale or 5-4-3-2-1 grounding detour before diving into cognitive work.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Quick 5-4-3-2-1 Grounding") {
                            state.activeQuickExercise = Curriculum.exercise("grounding-54321")
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.teal)
                        .controlSize(.small)
                    }
                    .padding(10)
                    .background(Color.teal.opacity(0.1), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
            }
            .padding(16)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            Spacer()
        }
        .padding(28)
    }

    @ViewBuilder
    private func stepContentView(_ step: SessionStep) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) {
                    Image(systemName: step.symbol)
                        .font(.title3)
                        .foregroundStyle(Color.accentColor)
                    Text(step.title)
                        .font(.title2.weight(.bold))
                    Spacer()
                    if case .learn(let markdown) = step.kind {
                        Button {
                            ChatSpeechPlayer.shared.toggleSpeak(messageID: UUID(), text: markdown)
                        } label: {
                            Label("Narrate Audio", systemImage: "speaker.wave.2.fill")
                                .font(.caption)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    } else if case .exercise(let cues, _) = step.kind {
                        Button {
                            ChatSpeechPlayer.shared.toggleSpeak(messageID: UUID(), text: cues.joined(separator: ". "))
                        } label: {
                            Label("Narrate Cues", systemImage: "speaker.wave.2.fill")
                                .font(.caption)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }

                switch step.kind {
                case .learn(let markdown):
                    Text(.init(markdown))
                        .font(.system(size: 15))
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                case .exercise(let cues, let seconds):
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text(formatTimer(stepTimerRemaining))
                                .font(.system(size: 44, weight: .light, design: .rounded))
                                .monospacedDigit()
                            Spacer()
                            Button {
                                if stepTimerRemaining == 0 { stepTimerRemaining = seconds }
                                stepTimerRunning.toggle()
                            } label: {
                                Label(stepTimerRunning ? "Pause" : "Start Timer", systemImage: stepTimerRunning ? "pause.fill" : "play.fill")
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .padding(14)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        ForEach(Array(cues.enumerated()), id: \.offset) { idx, cue in
                            HStack(alignment: .top, spacing: 10) {
                                Text("\(idx + 1)")
                                    .font(.caption.weight(.bold))
                                    .frame(width: 22, height: 22)
                                    .background(Color.accentColor.opacity(0.16), in: Circle())
                                Text(cue)
                                    .font(.body)
                            }
                        }
                    }
                    .onAppear {
                        stepTimerRemaining = seconds
                        stepTimerRunning = true
                    }

                case .breathing(let pattern):
                    BreathingPacerView(pattern: pattern)
                        .frame(height: 290)

                case .reflection(let prompt, let placeholder):
                    VStack(alignment: .leading, spacing: 10) {
                        Text(prompt)
                            .font(.callout.weight(.medium))
                        TextEditor(text: Binding(
                            get: { record.responses[step.id] ?? "" },
                            set: { record.responses[step.id] = $0 }
                        ))
                        .font(.system(size: 15))
                        .frame(minHeight: 190)
                        .padding(8)
                        .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(.quaternary))
                        Text(placeholder)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }

                case .worksheet(let intro, let fields):
                    VStack(alignment: .leading, spacing: 12) {
                        Text(intro)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        ForEach(fields) { field in
                            let key = "\(step.id).\(field.id)"
                            VStack(alignment: .leading, spacing: 4) {
                                Text(field.label)
                                    .font(.subheadline.weight(.semibold))
                                if !field.hint.isEmpty {
                                    Text(field.hint)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                TextField("Your notes…", text: Binding(
                                    get: { record.responses[key] ?? "" },
                                    set: { record.responses[key] = $0 }
                                ), axis: field.multiline ? .vertical : .horizontal)
                                .textFieldStyle(.roundedBorder)
                                .lineLimit(field.multiline ? 2...5 : 1...1)
                            }
                            .padding(12)
                            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }

                case .art(let prompt, let tips):
                    VStack(alignment: .leading, spacing: 10) {
                        Text(prompt)
                            .font(.callout.weight(.medium))
                        HStack(spacing: 8) {
                            ForEach([Color.teal, .blue, .purple, .pink, .orange, .green, .primary], id: \.self) { c in
                                Circle()
                                    .fill(c)
                                    .frame(width: 22, height: 22)
                                    .overlay(Circle().strokeBorder(activeColor == c ? Color.white : .clear, lineWidth: 2))
                                    .onTapGesture { activeColor = c }
                            }
                            Spacer()
                            Button("Clear Canvas") {
                                drawingStrokes.removeAll()
                                strokeColors.removeAll()
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                        Canvas { ctx, _ in
                            for (i, pts) in drawingStrokes.enumerated() {
                                var path = Path()
                                if let first = pts.first {
                                    path.move(to: first)
                                    for p in pts.dropFirst() { path.addLine(to: p) }
                                }
                                let color = i < strokeColors.count ? strokeColors[i] : .teal
                                ctx.stroke(path, with: .color(color), lineWidth: 4)
                            }
                            if let first = currentStroke.first {
                                var path = Path()
                                path.move(to: first)
                                for p in currentStroke.dropFirst() { path.addLine(to: p) }
                                ctx.stroke(path, with: .color(activeColor), lineWidth: 4)
                            }
                        }
                        .frame(height: 240)
                        .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.quaternary))
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { val in currentStroke.append(val.location) }
                                .onEnded { _ in
                                    drawingStrokes.append(currentStroke)
                                    strokeColors.append(activeColor)
                                    currentStroke.removeAll()
                                }
                        )
                        HStack(spacing: 12) {
                            ForEach(tips, id: \.self) { tip in
                                Label(tip, systemImage: "lightbulb")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                case .library(let query, let intro):
                    VStack(alignment: .leading, spacing: 10) {
                        Text(intro)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        if libraryPassages.isEmpty {
                            Text("Searching your foundational therapeutic library…")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(Array(libraryPassages.enumerated()), id: \.element.id) { idx, p in
                                CitationCardView(citation: p.citation(excerptWords: 75), index: idx + 1)
                            }
                        }
                    }
                    .task(id: step.id) {
                        libraryPassages = (try? await state.knowledgeBase.search(query, options: SearchOptions(limit: 3))) ?? []
                    }

                case .checklist(let intro, let items):
                    VStack(alignment: .leading, spacing: 10) {
                        Text(intro)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        ForEach(items, id: \.self) { item in
                            let checked = checklistSelections.contains(item)
                            Button {
                                if checked { checklistSelections.remove(item) } else { checklistSelections.insert(item) }
                                record.responses[step.id] = Array(checklistSelections).joined(separator: "; ")
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: checked ? "checkmark.square.fill" : "square")
                                        .foregroundStyle(checked ? Color.accentColor : .secondary)
                                    Text(item)
                                        .font(.body)
                                    Spacer()
                                }
                                .padding(10)
                                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(24)
        }
    }

    private var postSessionCheckOutView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Session Complete")
                .font(.title2.weight(.bold))
            Text("Check in with your mood and distress now that you've finished \(module.title).")
                .font(.callout)
                .foregroundStyle(.secondary)

            VStack(spacing: 12) {
                HStack {
                    Text("Ending Mood (1–10)").font(.subheadline.weight(.medium))
                    Spacer()
                    Text("\(Int(postMood)) / 10 (started at \(Int(preMood)))")
                        .font(.caption.monospacedDigit().weight(.bold))
                }
                Slider(value: $postMood, in: 1...10, step: 1)

                HStack {
                    Text("Ending Distress / SUDs (0–10)").font(.subheadline.weight(.medium))
                    Spacer()
                    Text("\(Int(postDistress)) / 10 (started at \(Int(preDistress)))")
                        .font(.caption.monospacedDigit().weight(.bold))
                }
                Slider(value: $postDistress, in: 0...10, step: 1)

                // Before / After Delta Card
                let moodDelta = Int(postMood) - Int(preMood)
                let distressDelta = Int(postDistress) - Int(preDistress)
                HStack(spacing: 16) {
                    Label(
                        "Mood shift: \(moodDelta >= 0 ? "+\(moodDelta)" : "\(moodDelta)") pts",
                        systemImage: moodDelta >= 0 ? "arrow.up.right.circle.fill" : "arrow.down.right.circle"
                    )
                    .font(.caption.weight(.bold))
                    .foregroundStyle(moodDelta >= 0 ? .green : .secondary)

                    Label(
                        "Distress (SUDs) shift: \(distressDelta <= 0 ? "\(distressDelta)" : "+\(distressDelta)") pts",
                        systemImage: distressDelta <= 0 ? "arrow.down.circle.fill" : "arrow.up.circle"
                    )
                    .font(.caption.weight(.bold))
                    .foregroundStyle(distressDelta <= 0 ? .teal : .orange)
                    Spacer()
                }
                .padding(.top, 4)
            }
            .padding(16)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            if let hw = module.homework {
                Toggle(isOn: $assignHomework) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Add recommended homework: \(hw.title)")
                            .font(.subheadline.weight(.semibold))
                        Text(hw.instructions)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(14)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            Spacer()
        }
        .padding(28)
    }

    private var sessionFooter: some View {
        HStack {
            Button("Close") { dismiss() }
                .keyboardShortcut(.cancelAction)

            Spacer()

            if !checkedInStart {
                Button("Begin Step 1") {
                    record.preMood = Int(preMood)
                    record.preDistress = Int(preDistress)
                    checkedInStart = true
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            } else if !inClosingCheckOut {
                if stepIndex > 0 {
                    Button("Previous") {
                        stepTimerRunning = false
                        stepIndex -= 1
                    }
                }
                Button(stepIndex + 1 < module.steps.count ? "Next Step" : "Finish Steps") {
                    stepTimerRunning = false
                    if !record.completedStepIDs.contains(currentStep.id) {
                        record.completedStepIDs.append(currentStep.id)
                    }
                    if stepIndex + 1 < module.steps.count {
                        stepIndex += 1
                    } else {
                        inClosingCheckOut = true
                    }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            } else {
                Button("Save Session to Vault") {
                    record.postMood = Int(postMood)
                    record.postDistress = Int(postDistress)
                    record.activeSeconds = max(60, elapsedSeconds)
                    state.completeSession(record, assignHomework: assignHomework)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 14)
        .background(.bar)
    }

    private func formatTimer(_ secs: Int) -> String {
        String(format: "%d:%02d", secs / 60, secs % 60)
    }
}

// MARK: - Animated Paced Breathing View

struct BreathingPacerView: View {
    let pattern: BreathPattern
    @State private var phaseText: String = "Breathe in"
    @State private var scale: CGFloat = 0.62
    @State private var isActive = true

    var body: some View {
        VStack(spacing: 16) {
            Text(pattern.name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.teal.opacity(0.45), Color.teal.opacity(0.08)],
                            center: .center,
                            startRadius: 10,
                            endRadius: 110
                        )
                    )
                    .frame(width: 190, height: 190)
                    .scaleEffect(scale)

                Circle()
                    .strokeBorder(Color.teal.opacity(0.55), lineWidth: 2)
                    .frame(width: 120, height: 120)

                Text(phaseText)
                    .font(.headline)
            }
            .frame(height: 200)

            Text(String(format: "Inhale %.1fs · Hold %.0fs · Exhale %.1fs", pattern.inhale, pattern.holdIn, pattern.exhale))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(14)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .task {
            while !Task.isCancelled && isActive {
                phaseText = "Breathe in…"
                withAnimation(.easeInOut(duration: pattern.inhale)) { scale = 1.0 }
                try? await Task.sleep(nanoseconds: UInt64(pattern.inhale * 1_000_000_000))
                if pattern.holdIn > 0 {
                    phaseText = "Hold gently…"
                    try? await Task.sleep(nanoseconds: UInt64(pattern.holdIn * 1_000_000_000))
                }
                phaseText = "Slow exhale…"
                withAnimation(.easeInOut(duration: pattern.exhale)) { scale = 0.62 }
                try? await Task.sleep(nanoseconds: UInt64(pattern.exhale * 1_000_000_000))
                if pattern.holdOut > 0 {
                    phaseText = "Rest…"
                    try? await Task.sleep(nanoseconds: UInt64(pattern.holdOut * 1_000_000_000))
                }
            }
        }
        .onDisappear { isActive = false }
    }
}
