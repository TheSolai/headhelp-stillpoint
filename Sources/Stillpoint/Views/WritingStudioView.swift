import SwiftUI
import AppKit
import Combine
import UniformTypeIdentifiers
import StillpointCore

public enum WritingTypographyStyle: String, CaseIterable, Identifiable {
    case serif = "Editorial Serif"
    case sans = "Clean Sans"
    case mono = "Typewriter Mono"

    public var id: String { rawValue }

    public var fontDesign: Font.Design {
        switch self {
        case .serif: return .serif
        case .sans: return .default
        case .mono: return .monospaced
        }
    }
}

enum WritingStudioMode: String, CaseIterable, Identifiable {
    case clinical = "Clinical Protocols (12)"
    case creative = "Creative Writing Therapy (6)"

    var id: String { rawValue }
}

enum WritingInspectorDrawerMode: String, CaseIterable, Identifiable {
    case aiCoach = "AI Guide"
    case evaluation = "5-D & LIWC"
    case bookPassages = "22-Book Quotes"
    case history = "Snapshots & Notes"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .aiCoach: return "sparkles"
        case .evaluation: return "chart.bar.doc.horizontal.fill"
        case .bookPassages: return "books.vertical.fill"
        case .history: return "clock.arrow.circlepath"
        }
    }
}

enum WordProcessorTarget: Identifiable, Equatable {
    case clinical(UUID)
    case creative(UUID)

    var id: String {
        switch self {
        case .clinical(let uuid): return "clinical-\(uuid.uuidString)"
        case .creative(let uuid): return "creative-\(uuid.uuidString)"
        }
    }
}

// MARK: - Main Writing Studio Hub (Clean, Spacious Browser -> Launches AI Word Processor)

struct WritingStudioView: View {
    @EnvironmentObject private var state: AppState

    @State private var studioMode: WritingStudioMode = .clinical
    @State private var clinicalSearchText = ""
    @State private var selectedFrameworkFilter: TherapeuticFramework?
    @State private var selectedCreativeFormFilter: CreativeWritingForm?

    @State private var activeEditorTarget: WordProcessorTarget?
    @State private var showingOpenResourcesSheet = false

    private var filteredClinicalTemplates: [WritingTemplate] {
        WritingTemplates.all.filter { tmpl in
            if let fw = selectedFrameworkFilter, tmpl.framework != fw { return false }
            let q = clinicalSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
            if q.isEmpty { return true }
            return tmpl.title.localizedCaseInsensitiveContains(q)
                || tmpl.subtitle.localizedCaseInsensitiveContains(q)
                || tmpl.framework.shortTitle.localizedCaseInsensitiveContains(q)
                || tmpl.protocolSource.localizedCaseInsensitiveContains(q)
        }
    }

    private var availableFrameworks: [TherapeuticFramework] {
        var seen = Set<TherapeuticFramework>()
        return WritingTemplates.all.compactMap { tmpl in
            seen.insert(tmpl.framework).inserted ? tmpl.framework : nil
        }
    }

    private var filteredCreativeForms: [CreativeWritingForm] {
        if let f = selectedCreativeFormFilter { return [f] }
        return CreativeWritingForm.allCases
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if studioMode == .clinical {
                    clinicalHubContent
                } else {
                    creativeHubContent
                }
            }
            .frame(maxWidth: 1180, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 0) {
                hubTopBar
                Divider()
            }
            .background(.bar)
        }
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            if state.writingStudioOpenCreative {
                studioMode = .creative
                if let id = state.activeCreativePieceID {
                    activeEditorTarget = .creative(id)
                }
            }
        }
        .onChange(of: state.writingStudioOpenCreative) { _, openCreative in
            studioMode = openCreative ? .creative : .clinical
        }
        .onChange(of: state.activeCreativePieceID) { _, newID in
            if let newID {
                studioMode = .creative
                activeEditorTarget = .creative(newID)
            }
        }
        .sheet(item: $activeEditorTarget) { target in
            WritingWordProcessorSheet(target: target)
                .environmentObject(state)
        }
        .sheet(isPresented: $showingOpenResourcesSheet) {
            OpenTherapeuticResourcesSheet { templateID in
                if let tmpl = WritingTemplates.template(templateID) {
                    studioMode = .clinical
                    startClinicalProject(from: tmpl)
                }
            }
            .environmentObject(state)
        }
    }

    // MARK: - Hub Top Bar

    private var hubTopBar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Therapeutic Writing Studio")
                    .font(.headline)
                Text("Click any protocol, creative form, or draft to open the dedicated AI Word Processor")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Picker("Writing Mode", selection: Binding(
                get: { studioMode },
                set: { newMode in
                    studioMode = newMode
                    state.writingStudioOpenCreative = (newMode == .creative)
                }
            )) {
                ForEach(WritingStudioMode.allCases) { m in
                    Text(m.rawValue).tag(m)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 380)

            Button {
                showingOpenResourcesSheet = true
            } label: {
                Label("Free Protocols", systemImage: "globe.americas.fill")
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(.bar)
    }

    // MARK: - Clinical Hub Content

    private var clinicalHubContent: some View {
        VStack(alignment: .leading, spacing: 22) {
            if !state.writingProjects.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("CONTINUE WRITING (\(state.writingProjects.count))")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                        Spacer()
                    }

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 290, maximum: 400), spacing: 12)], spacing: 12) {
                        ForEach(state.writingProjects) { proj in
                            let tmpl = WritingTemplates.template(proj.templateID)
                            Button {
                                activeEditorTarget = .clinical(proj.id)
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        if let tmpl {
                                            FrameworkBadge(framework: tmpl.framework)
                                        }
                                        Spacer()
                                        Text("\(proj.totalWords) words · \(proj.reachedMilestones.count) milestones")
                                            .font(.caption2.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                    }

                                    Text(proj.title)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)

                                    HStack {
                                        Text("Updated \(proj.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                                            .font(.caption2)
                                            .foregroundStyle(.tertiary)
                                        Spacer()
                                        Label("Open Word Processor", systemImage: "arrow.up.right.square.fill")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(Color.accentColor)
                                    }
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.accentColor.opacity(0.28)))
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button("Open in Word Processor") { activeEditorTarget = .clinical(proj.id) }
                                if let tmpl {
                                    Button("Start Fresh Run") { startClinicalProject(from: tmpl) }
                                }
                                Button("Delete", role: .destructive) {
                                    state.deleteWritingProject(proj.id)
                                }
                            }
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Text("12 EVIDENCE-BASED WRITING PROTOCOLS")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)

                    Spacer()

                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextField("Search protocols…", text: $clinicalSearchText)
                            .textFieldStyle(.plain)
                            .font(.caption)
                            .frame(width: 190)
                        if !clinicalSearchText.isEmpty {
                            Button { clinicalSearchText = "" } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(.quaternary))
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        Button("All Frameworks") {
                            selectedFrameworkFilter = nil
                        }
                        .buttonStyle(.bordered)
                        .tint(selectedFrameworkFilter == nil ? .accentColor : .secondary)
                        .controlSize(.small)

                        ForEach(availableFrameworks) { fw in
                            Button(fw.shortTitle) {
                                selectedFrameworkFilter = (selectedFrameworkFilter == fw) ? nil : fw
                            }
                            .buttonStyle(.bordered)
                            .tint(selectedFrameworkFilter == fw ? frameworkColor(fw) : .secondary)
                            .controlSize(.small)
                        }
                    }
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 310, maximum: 420), spacing: 14)], spacing: 14) {
                    ForEach(filteredClinicalTemplates) { tmpl in
                        Button {
                            startClinicalProject(from: tmpl)
                        } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: tmpl.symbol)
                                        .font(.title3)
                                        .foregroundStyle(frameworkColor(tmpl.framework))
                                        .frame(width: 32, height: 32)
                                        .background(frameworkColor(tmpl.framework).opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(tmpl.title)
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(.primary)
                                            .multilineTextAlignment(.leading)
                                        Text(tmpl.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                    }
                                    Spacer()
                                }

                                Text(tmpl.introduction)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)

                                HStack {
                                    FrameworkBadge(framework: tmpl.framework)
                                    Text("\(tmpl.prompts.count) steps · \(tmpl.recommendedSessionMinutes)m")
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                    Spacer()
                                    Label("Write", systemImage: "square.and.pencil")
                                        .font(.caption2.weight(.semibold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(frameworkColor(tmpl.framework).opacity(0.16), in: Capsule())
                                        .foregroundStyle(frameworkColor(tmpl.framework))
                                }
                            }
                            .padding(15)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.quaternary))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Creative Hub Content

    private var creativeHubContent: some View {
        VStack(alignment: .leading, spacing: 22) {
            if !state.creativeWritingPieces.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("YOUR CREATIVE PORTFOLIO (\(state.creativeWritingPieces.count))")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 290, maximum: 400), spacing: 12)], spacing: 12) {
                        ForEach(state.creativeWritingPieces) { piece in
                            Button {
                                activeEditorTarget = .creative(piece.id)
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Label(piece.form.shortTitle, systemImage: piece.form.symbol)
                                            .font(.caption2.weight(.bold))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(Color.purple.opacity(0.14), in: Capsule())
                                            .foregroundStyle(.purple)
                                        Spacer()
                                        if let eval = piece.latestEvaluation {
                                            Text(String(format: "★ %.1f / 5.0", eval.overallScore))
                                                .font(.caption2.weight(.bold))
                                                .foregroundStyle(.purple)
                                        }
                                    }

                                    Text(piece.title)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)

                                    HStack {
                                        Text("\(piece.wordCount) words · \(piece.stanzaOrParagraphCount) stanzas/sections")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                        Spacer()
                                        Label("Open Word Processor", systemImage: "arrow.up.right.square.fill")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(.purple)
                                    }
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.purple.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.purple.opacity(0.28)))
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button("Open in Word Processor") { activeEditorTarget = .creative(piece.id) }
                                Button("Send to Journal") { state.exportCreativePieceToJournal(piece) }
                                Button("Delete", role: .destructive) {
                                    state.deleteCreativeWritingPiece(piece.id)
                                }
                            }
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("6 CREATIVE WRITING THERAPY FORMS & STARTER SEEDS")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                    Spacer()
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        Button("All Forms") {
                            selectedCreativeFormFilter = nil
                        }
                        .buttonStyle(.bordered)
                        .tint(selectedCreativeFormFilter == nil ? .purple : .secondary)
                        .controlSize(.small)

                        ForEach(CreativeWritingForm.allCases) { form in
                            Button(form.shortTitle) {
                                selectedCreativeFormFilter = (selectedCreativeFormFilter == form) ? nil : form
                            }
                            .buttonStyle(.bordered)
                            .tint(selectedCreativeFormFilter == form ? .purple : .secondary)
                            .controlSize(.small)
                        }
                    }
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 340, maximum: 540), spacing: 14)], spacing: 14) {
                    ForEach(filteredCreativeForms) { form in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                Image(systemName: form.symbol)
                                    .font(.title3)
                                    .foregroundStyle(.purple)
                                    .frame(width: 30, height: 30)
                                    .background(Color.purple.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                                Text(form.title)
                                    .font(.subheadline.weight(.bold))
                                    .lineLimit(2)

                                Spacer()

                                Button("Blank Page") {
                                    startCreativePiece(form: form, seed: CreativeWritingSeed(title: "New \(form.shortTitle)", prompt: "", craftTip: ""))
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }

                            Text(form.clinicalMechanism)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)

                            VStack(spacing: 7) {
                                ForEach(form.starterPrompts) { seed in
                                    Button {
                                        startCreativePiece(form: form, seed: seed)
                                    } label: {
                                        HStack(alignment: .center, spacing: 10) {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(seed.title)
                                                    .font(.caption.weight(.bold))
                                                    .foregroundStyle(.primary)
                                                Text(seed.prompt)
                                                    .font(.caption2)
                                                    .foregroundStyle(.secondary)
                                                    .lineLimit(2)
                                                    .multilineTextAlignment(.leading)
                                            }
                                            Spacer()
                                            Text("Begin")
                                                .font(.caption2.weight(.bold))
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 4)
                                                .background(Color.purple, in: Capsule())
                                                .foregroundStyle(.white)
                                        }
                                        .padding(10)
                                        .background(Color.purple.opacity(0.08), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Color.purple.opacity(0.18)))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(15)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.quaternary))
                    }
                }
            }
        }
    }

    // MARK: - Launchers

    private func startClinicalProject(from tmpl: WritingTemplate) {
        let p = WritingProject(templateID: tmpl.id, title: tmpl.title)
        state.upsertWritingProject(p)
        activeEditorTarget = .clinical(p.id)
        state.statusBanner = "Opened '\(tmpl.title)' in Word Processor"
    }

    private func startCreativePiece(form: CreativeWritingForm, seed: CreativeWritingSeed?) {
        let chosen = seed ?? form.starterPrompts.first
        let piece = CreativeWritingPiece(
            title: chosen?.title ?? "Untitled \(form.shortTitle)",
            form: form,
            seedPrompt: chosen?.prompt ?? ""
        )
        state.upsertCreativeWritingPiece(piece)
        activeEditorTarget = .creative(piece.id)
        state.statusBanner = "Opened '\(piece.title)' in Word Processor"
    }
}

// MARK: - Purpose-Built Pop-Up AI Word Processor Sheet

private struct WritingWordProcessorSheet: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss

    let target: WordProcessorTarget

    @State private var isFocusMode = false
    @State private var showAIInspector = false
    @State private var inspectorMode: WritingInspectorDrawerMode = .aiCoach

    @State private var typography: WritingTypographyStyle = .serif
    @State private var editorFontSize: Double = 17
    @State private var pageMaxWidth: CGFloat = 780

    @State private var timerTargetMinutes: Int = 20
    @State private var remainingSeconds: Int = 20 * 60
    @State private var timerRunning = false
    @State private var showCoolDownBanner = false
    @State private var showingFullManuscriptPreview = false
    @State private var showingPromptDiffSheet = false
    @ObservedObject private var soundscape = AmbientSoundscapePlayer.shared

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var currentClinicalProject: WritingProject? {
        guard case .clinical(let id) = target else { return nil }
        return state.writingProjects.first(where: { $0.id == id })
    }

    private var currentCreativePiece: CreativeWritingPiece? {
        guard case .creative(let id) = target else { return nil }
        return state.creativeWritingPieces.first(where: { $0.id == id })
    }

    var body: some View {
        VStack(spacing: 0) {
            wordProcessorTopBar
                .fixedSize(horizontal: false, vertical: true)

            if !isFocusMode {
                Divider()
            }

            if showCoolDownBanner {
                coolDownBanner
                    .fixedSize(horizontal: false, vertical: true)
                Divider()
            }

            HStack(spacing: 0) {
                mainPageArea
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if showAIInspector && !isFocusMode {
                    Divider()
                    inspectorDrawer
                        .frame(width: 370)
                        .transition(.move(edge: .trailing))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 1060, idealWidth: 1180, minHeight: 720, idealHeight: 800)
        .background(isFocusMode ? Color(nsColor: .textBackgroundColor) : Color(nsColor: .windowBackgroundColor))
        .onAppear {
            if let proj = currentClinicalProject, let tmpl = WritingTemplates.template(proj.templateID) {
                timerTargetMinutes = tmpl.recommendedSessionMinutes
                remainingSeconds = tmpl.recommendedSessionMinutes * 60
            }
        }
        .onDisappear {
            timerRunning = false
            state.flushAndSnapshotSync()
        }
        .onReceive(ticker) { _ in
            guard timerRunning else { return }
            if remainingSeconds > 0 {
                remainingSeconds -= 1
                incrementFocusedSecond()
            } else {
                timerRunning = false
                showCoolDownBanner = true
                NSSound.beep()
            }
        }
        .sheet(isPresented: $showingFullManuscriptPreview) {
            if let proj = currentClinicalProject, let tmpl = WritingTemplates.template(proj.templateID) {
                ManuscriptPreviewSheet(project: proj, template: tmpl)
                    .environmentObject(state)
            }
        }
        .sheet(isPresented: $showingPromptDiffSheet) {
            if let proj = currentClinicalProject, let tmpl = WritingTemplates.template(proj.templateID) {
                PromptEvolutionDiffSheet(project: proj, template: tmpl)
            }
        }
    }

    // MARK: - Word Processor Top Bar (Explicit Focus Mode, Typography, Timer, Export, AI Drawer)

    private var wordProcessorTopBar: some View {
        HStack(spacing: 10) {
            Button {
                state.flushAndSnapshotSync()
                dismiss()
            } label: {
                Label("Done", systemImage: "chevron.left")
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            if !isFocusMode {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.icloud.fill")
                        .font(.caption2)
                        .foregroundStyle(.teal)
                    Text("Auto-saved")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            // Prominent, unmistakable Focus Mode toggle
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isFocusMode.toggle()
                    if isFocusMode { showAIInspector = false }
                }
            } label: {
                Label(isFocusMode ? "Exit Focus Mode" : "Focus Mode", systemImage: isFocusMode ? "arrow.down.right.and.arrow.up.left" : "viewfinder")
                    .font(.caption.weight(.bold))
            }
            .buttonStyle(.borderedProminent)
            .tint(isFocusMode ? .teal : .secondary.opacity(0.65))
            .controlSize(.small)
            .keyboardShortcut("f", modifiers: [.command, .shift])
            .help("Toggle Distraction-Free Focus Mode (⌘⇧F)")

            if !isFocusMode {
                // Timer Pill
                HStack(spacing: 5) {
                    Image(systemName: timerRunning ? "timer.circle.fill" : "timer")
                        .font(.caption2)
                        .foregroundStyle(timerRunning ? .orange : .secondary)
                    Text(formatMMSS(remainingSeconds))
                        .font(.caption.monospacedDigit().weight(.bold))
                        .foregroundStyle(timerRunning ? .orange : .primary)
                    Button {
                        timerRunning.toggle()
                    } label: {
                        Image(systemName: timerRunning ? "pause.fill" : "play.fill")
                            .font(.system(size: 9))
                    }
                    .buttonStyle(.borderless)
                    Menu {
                        ForEach([10, 15, 20, 30, 45], id: \.self) { mins in
                            Button("\(mins) Minutes") {
                                timerRunning = false
                                timerTargetMinutes = mins
                                remainingSeconds = mins * 60
                            }
                        }
                        Divider()
                        Button("Reset Timer") {
                            timerRunning = false
                            remainingSeconds = timerTargetMinutes * 60
                        }
                    } label: {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Color.secondary.opacity(0.1), in: Capsule())

                // Ambient Focus Soundscape Menu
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
                    Label(
                        soundscape.activeSoundscape == .off ? "Soundscape" : soundscape.activeSoundscape.rawValue,
                        systemImage: soundscape.activeSoundscape.symbol
                    )
                    .font(.caption.weight(.medium))
                }
                .menuStyle(.borderedButton)
                .tint(soundscape.activeSoundscape == .off ? .secondary : .teal)
                .controlSize(.small)
                .fixedSize()

                // Typography & Page Width Menu
                Menu {
                    Picker("Font", selection: $typography) {
                        ForEach(WritingTypographyStyle.allCases) { s in
                            Text(s.rawValue).tag(s)
                        }
                    }
                    Divider()
                    Button("A+ Larger (\(Int(editorFontSize))pt)") { editorFontSize = min(26, editorFontSize + 1) }
                    Button("A- Smaller (\(Int(editorFontSize))pt)") { editorFontSize = max(13, editorFontSize - 1) }
                    Divider()
                    Button("Narrow Page (640pt)") { pageMaxWidth = 640 }
                    Button("Editorial Page (780pt)") { pageMaxWidth = 780 }
                    Button("Wide Page (940pt)") { pageMaxWidth = 940 }
                } label: {
                    Label("Typography", systemImage: "textformat.size")
                        .font(.caption.weight(.medium))
                }
                .menuStyle(.borderedButton)
                .controlSize(.small)
                .fixedSize()

                exportMenuButton

                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        showAIInspector.toggle()
                    }
                } label: {
                    Label(showAIInspector ? "Hide AI Panel" : "AI & Evaluation", systemImage: "sparkles")
                        .font(.caption.weight(.bold))
                }
                .buttonStyle(.borderedProminent)
                .tint(currentCreativePiece != nil ? .purple : .indigo)
                .controlSize(.small)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(isFocusMode ? AnyShapeStyle(Color.clear) : AnyShapeStyle(.bar))
    }

    @ViewBuilder
    private var mainPageArea: some View {
        if let proj = currentClinicalProject, let tmpl = WritingTemplates.template(proj.templateID) {
            ClinicalProjectCanvasView(
                projectID: proj.id,
                template: tmpl,
                typography: typography,
                fontSize: editorFontSize,
                pageMaxWidth: pageMaxWidth,
                isFocusMode: isFocusMode,
                onOpenInspector: { mode in
                    withAnimation(.easeInOut(duration: 0.18)) {
                        inspectorMode = mode
                        showAIInspector = true
                    }
                },
                onOpenCompareSheet: { showingPromptDiffSheet = true }
            )
            .id(proj.id)
        } else if let piece = currentCreativePiece {
            CreativePieceCanvasView(
                pieceID: piece.id,
                typography: typography,
                fontSize: editorFontSize,
                pageMaxWidth: pageMaxWidth,
                isFocusMode: isFocusMode,
                onOpenInspector: { mode in
                    withAnimation(.easeInOut(duration: 0.18)) {
                        inspectorMode = mode
                        showAIInspector = true
                    }
                }
            )
            .id(piece.id)
        } else {
            Text("Document no longer exists.")
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var inspectorDrawer: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 8) {
                HStack {
                    Label(inspectorMode.rawValue, systemImage: inspectorMode.symbol)
                        .font(.headline)
                    Spacer()
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) { showAIInspector = false }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.borderless)
                }

                Picker("Inspector", selection: $inspectorMode) {
                    ForEach(WritingInspectorDrawerMode.allCases) { m in
                        Text(m.rawValue).tag(m)
                    }
                }
                .pickerStyle(.segmented)
            }
            .padding(12)
            .background(.bar)

            Divider()

            if let proj = currentClinicalProject, let tmpl = WritingTemplates.template(proj.templateID) {
                ClinicalProjectInspectorDrawer(projectID: proj.id, template: tmpl, mode: inspectorMode)
                    .id("\(proj.id)-\(inspectorMode.rawValue)")
            } else if let piece = currentCreativePiece {
                CreativePieceInspectorDrawer(pieceID: piece.id, mode: inspectorMode)
                    .id("\(piece.id)-\(inspectorMode.rawValue)")
            }
        }
        .background(.bar)
    }

    private var exportMenuButton: some View {
        Menu {
            if let proj = currentClinicalProject, let tmpl = WritingTemplates.template(proj.templateID) {
                Button("Preview Full Manuscript…") { showingFullManuscriptPreview = true }
                Divider()
                Button("Export as Markdown (.md)…") { exportClinicalMarkdown(proj, template: tmpl) }
                Button("Export as Plain Text (.txt)…") { exportClinicalText(proj, template: tmpl) }
                Button("Export as Printable PDF (.pdf)…") { exportClinicalPDF(proj, template: tmpl) }
                Divider()
                Button("Copy Full Manuscript as Markdown") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(state.renderWritingProjectMarkdown(proj, template: tmpl), forType: .string)
                    state.statusBanner = "Copied full manuscript to clipboard"
                }
                Button("Send to Encrypted Journal") {
                    state.exportWritingProjectToJournal(proj, template: tmpl)
                }
            } else if let piece = currentCreativePiece {
                Button("Export as Markdown (.md)…") { exportCreativeMarkdown(piece) }
                Button("Export as Printable PDF (.pdf)…") { exportCreativePDF(piece) }
                Divider()
                Button("Copy Piece & Evaluation") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(state.renderCreativePieceMarkdown(piece), forType: .string)
                    state.statusBanner = "Copied creative piece to clipboard"
                }
                Button("Send Piece & Evaluation to Journal") {
                    state.exportCreativePieceToJournal(piece)
                }
            }
        } label: {
            Label("Export", systemImage: "square.and.arrow.up")
                .font(.caption)
        }
        .menuStyle(.borderedButton)
        .controlSize(.small)
        .fixedSize()
    }

    private var coolDownBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "leaf.circle.fill")
                .foregroundStyle(.teal)
            Text("Timed Session Complete — Look around the room, name 3 objects, and take one slow exhale.")
                .font(.caption.weight(.medium))
            Spacer()
            Button("3-Min Breathing Reset") {
                state.activeQuickExercise = Curriculum.exercise("breath-extended-exhale")
            }
            .buttonStyle(.borderedProminent)
            .tint(.teal)
            .controlSize(.mini)
            Button("Dismiss") {
                withAnimation { showCoolDownBanner = false }
            }
            .buttonStyle(.bordered)
            .controlSize(.mini)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .background(Color.teal.opacity(0.12))
    }

    private func incrementFocusedSecond() {
        if var proj = currentClinicalProject {
            proj.totalFocusedSeconds += 1
            state.upsertWritingProject(proj)
        } else if var piece = currentCreativePiece {
            piece.focusedSeconds += 1
            state.upsertCreativeWritingPiece(piece)
        }
    }

    private func formatMMSS(_ secs: Int) -> String {
        String(format: "%02d:%02d", secs / 60, secs % 60)
    }

    private func exportClinicalMarkdown(_ proj: WritingProject, template: WritingTemplate) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(proj.title.replacingOccurrences(of: "/", with: "-")).md"
        if panel.runModal() == .OK, let url = panel.url {
            try? state.renderWritingProjectMarkdown(proj, template: template).write(to: url, atomically: true, encoding: .utf8)
            state.statusBanner = "Exported \(url.lastPathComponent)"
        }
    }

    private func exportClinicalText(_ proj: WritingProject, template: WritingTemplate) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(proj.title.replacingOccurrences(of: "/", with: "-")).txt"
        if panel.runModal() == .OK, let url = panel.url {
            try? state.renderWritingProjectPlainText(proj, template: template).write(to: url, atomically: true, encoding: .utf8)
            state.statusBanner = "Exported \(url.lastPathComponent)"
        }
    }

    private func exportClinicalPDF(_ proj: WritingProject, template: WritingTemplate) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(proj.title.replacingOccurrences(of: "/", with: "-")).pdf"
        panel.allowedContentTypes = [.pdf]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let txt = state.renderWritingProjectPlainText(proj, template: template)
        let tv = NSTextView(frame: NSRect(x: 0, y: 0, width: 516, height: 696))
        tv.isVerticallyResizable = true
        tv.textContainer?.widthTracksTextView = true
        tv.string = txt
        tv.font = NSFont(name: "Georgia", size: 12) ?? NSFont.systemFont(ofSize: 12)
        tv.sizeToFit()
        try? tv.dataWithPDF(inside: tv.bounds).write(to: url, options: .atomic)
        state.statusBanner = "Exported PDF to \(url.lastPathComponent)"
    }

    private func exportCreativeMarkdown(_ piece: CreativeWritingPiece) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(piece.title.replacingOccurrences(of: "/", with: "-")).md"
        if panel.runModal() == .OK, let url = panel.url {
            try? state.renderCreativePieceMarkdown(piece).write(to: url, atomically: true, encoding: .utf8)
            state.statusBanner = "Exported \(url.lastPathComponent)"
        }
    }

    private func exportCreativePDF(_ piece: CreativeWritingPiece) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(piece.title.replacingOccurrences(of: "/", with: "-")).pdf"
        panel.allowedContentTypes = [.pdf]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let txt = state.renderCreativePieceMarkdown(piece)
        let tv = NSTextView(frame: NSRect(x: 0, y: 0, width: 516, height: 696))
        tv.isVerticallyResizable = true
        tv.textContainer?.widthTracksTextView = true
        tv.string = txt
        tv.font = NSFont(name: "Georgia", size: 12) ?? NSFont.systemFont(ofSize: 12)
        tv.sizeToFit()
        try? tv.dataWithPDF(inside: tv.bounds).write(to: url, options: .atomic)
        state.statusBanner = "Exported PDF to \(url.lastPathComponent)"
    }
}

// MARK: - Word Processor Page for Clinical Protocols

private struct ClinicalProjectCanvasView: View {
    @EnvironmentObject private var state: AppState
    let projectID: UUID
    let template: WritingTemplate
    let typography: WritingTypographyStyle
    let fontSize: Double
    let pageMaxWidth: CGFloat
    let isFocusMode: Bool
    var onOpenInspector: (WritingInspectorDrawerMode) -> Void
    var onOpenCompareSheet: () -> Void

    @State private var showProtocolInfo = false
    @State private var distressRating: Double = 3

    private var project: WritingProject {
        state.writingProjects.first(where: { $0.id == projectID })
            ?? WritingProject(templateID: template.id, title: template.title)
    }

    private var currentPrompt: WritingPrompt {
        template.prompts[min(max(0, project.currentPromptIndex), template.prompts.count - 1)]
    }

    private var currentWords: Int {
        (project.responses[currentPrompt.id] ?? "").split { $0.isWhitespace || $0.isNewline }.count
    }

    private func updateProject(_ mutate: (inout WritingProject) -> Void) {
        var copy = project
        mutate(&copy)
        state.upsertWritingProject(copy)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .center, spacing: 8) {
                    TextField("Project Title…", text: Binding(
                        get: { project.title },
                        set: { newTitle in updateProject { $0.title = newTitle } }
                    ))
                    .textFieldStyle(.plain)
                    .font(.system(size: 26, weight: .bold, design: .serif))

                    Spacer()

                    if !isFocusMode {
                        FrameworkBadge(framework: template.framework)

                        Button {
                            state.activeQuickExercise = Curriculum.exercise("breath-extended-exhale")
                        } label: {
                            Label("Breathe", systemImage: "wind")
                                .font(.caption2.weight(.semibold))
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)

                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) { showProtocolInfo.toggle() }
                        } label: {
                            Label(showProtocolInfo ? "Hide Guide" : "Guide & Milestones", systemImage: "info.circle")
                                .font(.caption2)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                    }
                }

                if showProtocolInfo && !isFocusMode {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(template.introduction)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)

                        if let safety = template.safetyNote {
                            HStack(alignment: .center, spacing: 8) {
                                Image(systemName: "shield.lefthalf.filled")
                                    .foregroundStyle(.teal)
                                Text(safety)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer()
                                Button("Open Grounding") {
                                    state.activeQuickExercise = Curriculum.exercise("ground-54321")
                                }
                                .buttonStyle(.bordered)
                                .tint(.teal)
                                .controlSize(.mini)
                            }
                            .padding(8)
                            .background(Color.teal.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }

                        if !template.milestones.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(template.milestones) { ms in
                                        let reached = project.reachedMilestones.contains(ms.title)
                                        HStack(spacing: 6) {
                                            Image(systemName: reached ? "checkmark.seal.fill" : "flag.circle")
                                                .foregroundStyle(reached ? .green : .secondary)
                                            VStack(alignment: .leading, spacing: 1) {
                                                Text(ms.title).font(.caption2.weight(.bold))
                                                Text("After prompt \(ms.afterPrompt)").font(.system(size: 9.5)).foregroundStyle(.secondary)
                                            }
                                        }
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 5)
                                        .background((reached ? Color.green : Color.secondary).opacity(0.10), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    }
                                }
                            }
                        }
                    }
                    .padding(12)
                    .background(Color.secondary.opacity(0.05), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                if !isFocusMode {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(Array(template.prompts.enumerated()), id: \.element.id) { idx, p in
                                let answered = !(project.responses[p.id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                let active = idx == project.currentPromptIndex
                                Button {
                                    updateProject { $0.currentPromptIndex = idx }
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: answered ? "checkmark.circle.fill" : "\(idx + 1).circle")
                                            .foregroundStyle(answered ? .green : (active ? .white : .secondary))
                                        Text(p.title)
                                            .font(.caption.weight(active ? .bold : .medium))
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(active ? Color.accentColor : Color.secondary.opacity(0.09)))
                                    .foregroundStyle(active ? .white : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Divider()
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("PROMPT \(project.currentPromptIndex + 1) OF \(template.prompts.count) · \(currentPrompt.title.uppercased())")
                            .font(.system(size: 10.5, weight: .bold))
                            .tracking(0.6)
                            .foregroundStyle(Color.accentColor)
                        Spacer()
                        Text("\(currentWords) / \(currentPrompt.suggestedWords) words · \(project.totalWords) total")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(currentWords >= currentPrompt.suggestedWords ? .green : .secondary)
                    }

                    Text(currentPrompt.prompt)
                        .font(.system(size: 16, weight: .medium))
                        .fixedSize(horizontal: false, vertical: true)

                    if !currentPrompt.guidance.isEmpty && !isFocusMode {
                        Text("Tip: \(currentPrompt.guidance)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                WordProcessorEditorWithToolbar(
                    text: Binding(
                        get: { project.responses[currentPrompt.id] ?? "" },
                        set: { newText in
                            let pid = currentPrompt.id
                            updateProject { copy in
                                copy.responses[pid] = newText
                                let completedPrompts = template.prompts.filter {
                                    !(copy.responses[$0.id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                }.count
                                copy.reachedMilestones = template.milestones
                                    .filter { completedPrompts >= $0.afterPrompt }
                                    .map(\.title)
                                copy.completed = completedPrompts == template.prompts.count
                            }
                        }
                    ),
                    typography: typography,
                    fontSize: fontSize,
                    minHeight: isFocusMode ? 520 : 410,
                    isFocusMode: isFocusMode
                )

                if !isFocusMode {
                    HStack(spacing: 8) {
                        Button {
                            onOpenInspector(.aiCoach)
                            let p = currentPrompt
                            let snapProject = project
                            state.generateWritingPromptFeedback(project: snapProject, template: template, prompt: p) { feedback, _ in
                                updateProject { $0.aiReflections[p.id] = feedback }
                            }
                        } label: {
                            Label("Reflect with AI Guide", systemImage: "sparkles")
                                .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.indigo)
                        .controlSize(.small)
                        .disabled(currentWords < 3 || state.isReflectingWritingPrompt)

                        Button { onOpenInspector(.evaluation) } label: {
                            Label("LIWC Shift", systemImage: "waveform.and.magnifyingglass").font(.caption)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Button { onOpenInspector(.bookPassages) } label: {
                            Label("Book Quotes", systemImage: "books.vertical").font(.caption)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        if template.prompts.count >= 2 {
                            Button { onOpenCompareSheet() } label: {
                                Label("Compare", systemImage: "rectangle.split.2x1").font(.caption)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }

                        Spacer()

                        if template.checkInDistress {
                            HStack(spacing: 5) {
                                Text("SUDs \(Int(distressRating))/10")
                                    .font(.caption2.monospacedDigit().weight(.bold))
                                Slider(value: $distressRating, in: 0...10, step: 1)
                                    .frame(width: 80)
                                Button("Log") {
                                    let val = Int(distressRating)
                                    updateProject { $0.distressLog.append(val) }
                                    state.statusBanner = "Logged SUDs \(val)/10"
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.mini)
                            }
                        }

                        if project.currentPromptIndex + 1 < template.prompts.count {
                            Button {
                                updateProject { $0.currentPromptIndex += 1 }
                            } label: {
                                Label("Next Step", systemImage: "arrow.right")
                                    .font(.caption.weight(.semibold))
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }
                    }
                }
            }
            .padding(isFocusMode ? 28 : 26)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isFocusMode ? Color(nsColor: .textBackgroundColor) : Color(nsColor: .controlBackgroundColor))
                    .shadow(color: .black.opacity(isFocusMode ? 0 : 0.05), radius: 12, y: 3)
            )
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(isFocusMode ? Color.clear : Color.secondary.opacity(0.14)))
            .frame(maxWidth: pageMaxWidth)
            .padding(.horizontal, 28)
            .padding(.vertical, 20)
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Word Processor Page for Creative Writing & Poetry

private struct CreativePieceCanvasView: View {
    @EnvironmentObject private var state: AppState
    let pieceID: UUID
    let typography: WritingTypographyStyle
    let fontSize: Double
    let pageMaxWidth: CGFloat
    let isFocusMode: Bool
    var onOpenInspector: (WritingInspectorDrawerMode) -> Void

    @State private var showSeedPrompt = true

    private var piece: CreativeWritingPiece {
        state.creativeWritingPieces.first(where: { $0.id == pieceID })
            ?? CreativeWritingPiece(title: "Untitled", form: .poetryAndVerse)
    }

    private func updatePiece(_ mutate: (inout CreativeWritingPiece) -> Void) {
        var copy = piece
        mutate(&copy)
        state.upsertCreativeWritingPiece(copy)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if !isFocusMode {
                    HStack(spacing: 8) {
                        Label(piece.form.shortTitle, systemImage: piece.form.symbol)
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.purple.opacity(0.14), in: Capsule())
                            .foregroundStyle(.purple)

                        Text("\(piece.wordCount) words · \(piece.lineCount) lines · \(piece.stanzaOrParagraphCount) stanzas")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)

                        Spacer()

                        Button {
                            ChatSpeechPlayer.shared.toggleSpeak(messageID: piece.id, text: "\(piece.title). \(piece.content)")
                        } label: {
                            Label(
                                ChatSpeechPlayer.shared.speakingMessageID == piece.id ? "Stop" : "Listen",
                                systemImage: ChatSpeechPlayer.shared.speakingMessageID == piece.id ? "stop.circle.fill" : "speaker.wave.2.fill"
                            )
                            .font(.caption2)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                        .disabled(piece.wordCount < 2)

                        Button {
                            pullReceptiveEpigraph()
                        } label: {
                            Label("Pull Epigraph", systemImage: "quote.opening")
                                .font(.caption2)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)

                        Button {
                            updatePiece { p in
                                let snap = CreativeWritingDraftSnapshot(
                                    label: "Snapshot #\(p.snapshots.count + 1) (\(p.wordCount)w)",
                                    content: p.content
                                )
                                p.snapshots.insert(snap, at: 0)
                            }
                            state.statusBanner = "Saved draft snapshot #\(piece.snapshots.count)"
                        } label: {
                            Label("Snapshot", systemImage: "camera.metering.matrix")
                                .font(.caption2)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)

                        if !piece.seedPrompt.isEmpty {
                            Button {
                                withAnimation(.easeInOut(duration: 0.15)) { showSeedPrompt.toggle() }
                            } label: {
                                Image(systemName: showSeedPrompt ? "eye.slash" : "eye")
                                    .font(.caption2)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                            .help("Toggle Creative Seed Prompt")
                        }
                    }
                }

                TextField("Creative Piece Title…", text: Binding(
                    get: { piece.title },
                    set: { newTitle in updatePiece { $0.title = newTitle } }
                ))
                .textFieldStyle(.plain)
                .font(.system(size: 27, weight: .bold, design: .serif))

                if !piece.seedPrompt.isEmpty && showSeedPrompt && !isFocusMode {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 5) {
                            Image(systemName: "sparkles")
                                .foregroundStyle(.purple)
                                .font(.caption2)
                            Text("CREATIVE SEED & CLINICAL MECHANISM")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(.purple)
                        }
                        Text(piece.seedPrompt)
                            .font(.caption)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(piece.form.clinicalMechanism)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.purple.opacity(0.07), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                }

                WordProcessorEditorWithToolbar(
                    text: Binding(
                        get: { piece.content },
                        set: { newContent in updatePiece { $0.content = newContent } }
                    ),
                    typography: typography,
                    fontSize: fontSize,
                    minHeight: isFocusMode ? 520 : 420,
                    isFocusMode: isFocusMode
                )

                if !isFocusMode {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            Button {
                                onOpenInspector(.evaluation)
                                let snapPiece = piece
                                state.requestCreativeWritingEvaluation(piece: snapPiece) { eval in
                                    updatePiece { $0.evaluations.insert(eval, at: 0) }
                                }
                            } label: {
                                Label("Evaluate (5-D Rubric)", systemImage: "chart.bar.doc.horizontal.fill")
                                    .font(.caption.weight(.bold))
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.purple)
                            .controlSize(.small)
                            .disabled(piece.wordCount < 4 || state.isEvaluatingCreativeWriting)

                            ForEach(CreativeWritingAIAction.allCases) { action in
                                Button {
                                    onOpenInspector(.aiCoach)
                                    let snapPiece = piece
                                    state.requestCreativeWritingAssistance(piece: snapPiece, action: action) { note in
                                        updatePiece { $0.assistanceHistory.insert(note, at: 0) }
                                    }
                                } label: {
                                    Label(action.shortTitle, systemImage: action.symbol)
                                        .font(.caption)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                                .disabled(state.isAssistingCreativeWriting)
                            }
                        }
                    }
                }
            }
            .padding(isFocusMode ? 28 : 26)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isFocusMode ? Color(nsColor: .textBackgroundColor) : Color(nsColor: .controlBackgroundColor))
                    .shadow(color: .black.opacity(isFocusMode ? 0 : 0.05), radius: 12, y: 3)
            )
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(isFocusMode ? Color.clear : Color.secondary.opacity(0.14)))
            .frame(maxWidth: pageMaxWidth)
            .padding(.horizontal, 28)
            .padding(.vertical, 20)
            .frame(maxWidth: .infinity)
        }
    }

    private func pullReceptiveEpigraph() {
        let q = "\(piece.form.shortTitle) \(piece.title) healing breath metaphor wholeness"
        Task {
            let hits = (try? await state.knowledgeBase.search(q, options: SearchOptions(limit: 4))) ?? []
            guard let picked = hits.randomElement() ?? hits.first else { return }
            let cit = picked.citation(excerptWords: 30)
            let epigraph = "> \"\(cit.excerpt)\"\n> — \(picked.book.title) (\(picked.book.author))\n\n"
            await MainActor.run {
                updatePiece { $0.content = epigraph + $0.content }
                state.statusBanner = "Inserted receptive epigraph from \(picked.book.title)"
            }
        }
    }
}

// MARK: - Word Processor Right AI & Evaluation Drawer

private struct ClinicalProjectInspectorDrawer: View {
    @EnvironmentObject private var state: AppState
    let projectID: UUID
    let template: WritingTemplate
    let mode: WritingInspectorDrawerMode
    @State private var passages: [RetrievedPassage] = []

    private var project: WritingProject {
        state.writingProjects.first(where: { $0.id == projectID })
            ?? WritingProject(templateID: template.id, title: template.title)
    }

    private func updateProject(_ mutate: (inout WritingProject) -> Void) {
        var copy = project
        mutate(&copy)
        state.upsertWritingProject(copy)
    }

    private var currentPrompt: WritingPrompt {
        template.prompts[min(max(0, project.currentPromptIndex), template.prompts.count - 1)]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                switch mode {
                case .aiCoach:
                    HStack {
                        Text("Prompt: \(currentPrompt.title)")
                            .font(.subheadline.weight(.bold))
                        Spacer()
                        Button {
                            let p = currentPrompt
                            let snapProject = project
                            state.generateWritingPromptFeedback(project: snapProject, template: template, prompt: p) { feedback, _ in
                                updateProject { $0.aiReflections[p.id] = feedback }
                            }
                        } label: {
                            if state.isReflectingWritingPrompt {
                                ProgressView().controlSize(.mini)
                            } else {
                                Label("Reflect Now", systemImage: "sparkles")
                                    .font(.caption2)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.indigo)
                        .controlSize(.small)
                    }

                    if let reflection = project.aiReflections[currentPrompt.id], !reflection.isEmpty {
                        StructuredChatMarkdownView(text: reflection, fontSize: 13.5)
                            .padding(12)
                            .background(Color.indigo.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    } else {
                        Text("Write a few sentences in the word processor and click 'Reflect Now' to get a library-grounded reflection from Stillpoint Guide.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                case .evaluation:
                    let allText = project.responses.values.joined(separator: " ").lowercased()
                    let words = allText.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
                    let total = max(1, words.count)
                    let insightVocab: Set<String> = ["realize", "realized", "understand", "understood", "because", "reason", "meaning", "learned", "notice", "noticed", "perspective", "pattern"]
                    let somaticVocab: Set<String> = ["breath", "breathing", "body", "chest", "shoulders", "jaw", "heart", "stomach", "tension", "warm", "calm", "grounded", "safe"]
                    let compassionVocab: Set<String> = ["kind", "compassion", "gentle", "friend", "forgive", "human", "okay", "survive", "survived", "strength", "proud", "courage"]

                    Text("Pennebaker LIWC Cognitive & Somatic Markers")
                        .font(.subheadline.weight(.bold))
                    Text("Analyzed across \(words.count) total words in this project:")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    metricRow("Cognitive Insight & Meaning", count: words.filter { insightVocab.contains($0) }.count, total: total, color: .indigo)
                    metricRow("Somatic & Grounding Anchors", count: words.filter { somaticVocab.contains($0) }.count, total: total, color: .teal)
                    metricRow("Self-Compassion & Resilience", count: words.filter { compassionVocab.contains($0) }.count, total: total, color: .pink)

                case .bookPassages:
                    Text("Connected Passages from Your 22 Books")
                        .font(.subheadline.weight(.bold))
                    ForEach(Array(passages.enumerated()), id: \.offset) { idx, p in
                        let cit = p.citation(excerptWords: 45)
                        VStack(alignment: .leading, spacing: 5) {
                            Text("[\(idx + 1)] \(p.book.title)").font(.caption.weight(.bold))
                            Text("\"\(cit.excerpt)\"").font(.caption).italic().foregroundStyle(.secondary)
                            HStack {
                                Button("Insert Quote") {
                                    let pid = currentPrompt.id
                                    updateProject { copy in
                                        let existing = copy.responses[pid] ?? ""
                                        copy.responses[pid] = existing + "\n\n> \"\(cit.excerpt)\" — \(p.book.title)\n"
                                    }
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.mini)

                                Button("Open Book") {
                                    state.openBookInReader(p.book.id, chunkIndex: p.chunk.index)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.mini)
                            }
                        }
                        .padding(10)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }

                case .history:
                    Text("Freeform Scratchpad & Closing Reflections")
                        .font(.subheadline.weight(.bold))
                    TextEditor(text: Binding(
                        get: { project.scratchpadNotes },
                        set: { newNotes in updateProject { $0.scratchpadNotes = newNotes } }
                    ))
                    .font(.system(size: 13))
                    .frame(minHeight: 160)
                    .padding(8)
                    .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                    ForEach(template.closingReflections, id: \.self) { q in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(q).font(.caption.weight(.semibold))
                            TextField("Closing reflection…", text: Binding(
                                get: { project.closingReflectionResponses?[q] ?? "" },
                                set: { newVal in
                                    updateProject { copy in
                                        var d = copy.closingReflectionResponses ?? [:]
                                        d[q] = newVal
                                        copy.closingReflectionResponses = d
                                    }
                                }
                            ), axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                            .font(.caption)
                        }
                    }
                }
            }
            .padding(14)
        }
        .task(id: currentPrompt.id) {
            let q = "\(template.title) \(currentPrompt.title) \(currentPrompt.prompt)"
            passages = (try? await state.knowledgeBase.search(q, options: SearchOptions(limit: 3))) ?? []
        }
    }

    private func metricRow(_ label: String, count: Int, total: Int, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(label).font(.caption.weight(.bold)).foregroundStyle(color)
                Spacer()
                Text("\(count) markers (\(String(format: "%.1f%%", Double(count) * 100.0 / Double(total))))")
                    .font(.caption.monospacedDigit().weight(.bold))
            }
            ProgressView(value: min(1.0, Double(count) / Double(max(1, total / 15))))
                .tint(color)
                .controlSize(.mini)
        }
        .padding(10)
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}

private struct CreativePieceInspectorDrawer: View {
    @EnvironmentObject private var state: AppState
    let pieceID: UUID
    let mode: WritingInspectorDrawerMode
    @State private var passages: [RetrievedPassage] = []

    private var piece: CreativeWritingPiece {
        state.creativeWritingPieces.first(where: { $0.id == pieceID })
            ?? CreativeWritingPiece(title: "Untitled", form: .poetryAndVerse)
    }

    private func updatePiece(_ mutate: (inout CreativeWritingPiece) -> Void) {
        var copy = piece
        mutate(&copy)
        state.upsertCreativeWritingPiece(copy)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                switch mode {
                case .aiCoach:
                    Text("6-Lens AI Creative Co-Writer")
                        .font(.subheadline.weight(.bold))
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                        ForEach(CreativeWritingAIAction.allCases) { action in
                            Button {
                                let snapPiece = piece
                                state.requestCreativeWritingAssistance(piece: snapPiece, action: action) { note in
                                    updatePiece { $0.assistanceHistory.insert(note, at: 0) }
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: action.symbol).foregroundStyle(.purple)
                                    Text(action.shortTitle).font(.caption2.weight(.semibold)).lineLimit(1)
                                    Spacer()
                                }
                                .padding(8)
                                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    ForEach(piece.assistanceHistory) { note in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(note.action.title).font(.caption.weight(.bold)).foregroundStyle(.purple)
                                Spacer()
                                Button("Insert") {
                                    updatePiece { $0.content += "\n\n" + note.responseMarkdown }
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.mini)
                            }
                            StructuredChatMarkdownView(text: note.responseMarkdown, fontSize: 12.5)
                        }
                        .padding(10)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }

                case .evaluation:
                    let eval = piece.latestEvaluation ?? (piece.wordCount >= 4 ? CreativeWritingEvaluator.evaluateDeterministically(piece: piece) : nil)
                    HStack {
                        Text("5-Dimension Creative Rubric")
                            .font(.subheadline.weight(.bold))
                        Spacer()
                        Button("Run AI Critique") {
                            let snapPiece = piece
                            state.requestCreativeWritingEvaluation(piece: snapPiece) { res in
                                updatePiece { $0.evaluations.insert(res, at: 0) }
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.purple)
                        .controlSize(.mini)
                        .disabled(piece.wordCount < 4)
                    }

                    if let eval {
                        HStack {
                            Text(String(format: "Overall: %.1f / 5.0", eval.overallScore))
                                .font(.headline)
                                .foregroundStyle(.purple)
                            Spacer()
                            Text("Distance \(Int(eval.aestheticDistanceRatio * 100))% · Sensory \(String(format: "%.1f%%", eval.sensoryDensityPercent))")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        ForEach(eval.dimensions) { d in
                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text(d.dimension).font(.caption.weight(.bold))
                                    Spacer()
                                    Text(String(format: "%.1f/5", d.score)).font(.caption.monospacedDigit().weight(.bold))
                                }
                                ProgressView(value: d.score, total: 5.0).tint(.purple).controlSize(.mini)
                                Text(d.growthSuggestion).font(.caption2).foregroundStyle(.secondary)
                            }
                            .padding(8)
                            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        StructuredChatMarkdownView(text: eval.qualitativeFeedbackMarkdown, fontSize: 12.5)
                    } else {
                        Text("Write at least a few lines to score the 5-Dimension Literary & Clinical Rubric.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                case .bookPassages:
                    Text("22-Book Literary & Symbolic Inspiration")
                        .font(.subheadline.weight(.bold))
                    ForEach(Array(passages.enumerated()), id: \.offset) { idx, p in
                        let cit = p.citation(excerptWords: 40)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("[\(idx + 1)] \(p.book.title)").font(.caption.weight(.bold))
                            Text("\"\(cit.excerpt)\"").font(.caption).italic().foregroundStyle(.secondary)
                            Button("Insert as Epigraph") {
                                updatePiece { $0.content = "> \"\(cit.excerpt)\" — \(p.book.title)\n\n" + $0.content }
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                        }
                        .padding(9)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }

                case .history:
                    Text("Draft Snapshots (\(piece.snapshots.count)) & Author Notes")
                        .font(.subheadline.weight(.bold))
                    TextEditor(text: Binding(
                        get: { piece.authorNotes },
                        set: { newNotes in updatePiece { $0.authorNotes = newNotes } }
                    ))
                    .font(.system(size: 12.5))
                    .frame(minHeight: 90)
                    .padding(6)
                    .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                    ForEach(piece.snapshots) { snap in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(snap.label).font(.caption.weight(.bold))
                                Text(snap.savedAt.formatted(date: .abbreviated, time: .shortened)).font(.caption2).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Restore") {
                                updatePiece { $0.content = snap.content }
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                        }
                        .padding(8)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }
            }
            .padding(14)
        }
        .task(id: piece.id) {
            let q = "\(piece.form.shortTitle) \(piece.title) metaphor healing"
            passages = (try? await state.knowledgeBase.search(q, options: SearchOptions(limit: 3))) ?? []
        }
    }
}

// MARK: - Prompt Evolution Side-by-Side Diff Sheet & Full Manuscript Preview Sheet

private struct PromptEvolutionDiffSheet: View {
    @Environment(\.dismiss) private var dismiss
    let project: WritingProject
    let template: WritingTemplate
    @State private var leftIndex: Int = 0
    @State private var rightIndex: Int = 1

    var body: some View {
        let leftPrompt = template.prompts[min(max(0, leftIndex), template.prompts.count - 1)]
        let rightPrompt = template.prompts[min(max(0, rightIndex), template.prompts.count - 1)]
        let leftText = project.responses[leftPrompt.id] ?? ""
        let rightText = project.responses[rightPrompt.id] ?? ""

        return VStack(spacing: 0) {
            HStack {
                Text("Side-by-Side Narrative & Perspective Comparison")
                    .font(.title3.weight(.bold))
                Spacer()
                Button("Close") { dismiss() }
                    .buttonStyle(.borderedProminent)
            }
            .padding(16)
            .background(.bar)

            Divider()

            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 10) {
                    Picker("Earlier Prompt", selection: $leftIndex) {
                        ForEach(Array(template.prompts.enumerated()), id: \.offset) { idx, p in
                            Text("\(idx + 1). \(p.title)").tag(idx)
                        }
                    }
                    ScrollView {
                        Text(leftText.isEmpty ? "No response written for this prompt yet." : leftText)
                            .font(.system(size: 14.5, design: .serif))
                            .lineSpacing(5)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                    }
                    .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .padding(16)

                Divider()

                VStack(alignment: .leading, spacing: 10) {
                    Picker("Later Prompt", selection: $rightIndex) {
                        ForEach(Array(template.prompts.enumerated()), id: \.offset) { idx, p in
                            Text("\(idx + 1). \(p.title)").tag(idx)
                        }
                    }
                    ScrollView {
                        Text(rightText.isEmpty ? "No response written for this prompt yet." : rightText)
                            .font(.system(size: 14.5, design: .serif))
                            .lineSpacing(5)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                    }
                    .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .padding(16)
            }
        }
        .frame(minWidth: 820, minHeight: 520)
        .onAppear {
            leftIndex = 0
            rightIndex = max(0, template.prompts.count - 1)
        }
    }
}

private struct ManuscriptPreviewSheet: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss
    let project: WritingProject
    let template: WritingTemplate

    var body: some View {
        let md = state.renderWritingProjectMarkdown(project, template: template)
        VStack(spacing: 0) {
            HStack {
                Text("Manuscript Preview: \(project.title)")
                    .font(.headline)
                Spacer()
                Button("Copy Markdown") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(md, forType: .string)
                    state.statusBanner = "Copied full manuscript to clipboard"
                }
                .buttonStyle(.bordered)
                Button("Send to Encrypted Journal") {
                    state.exportWritingProjectToJournal(project, template: template)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                Button("Close") { dismiss() }
                    .buttonStyle(.bordered)
            }
            .padding(16)
            .background(.bar)
            Divider()
            ScrollView {
                StructuredChatMarkdownView(text: md, fontSize: 15)
                    .padding(28)
                    .frame(maxWidth: 760, alignment: .leading)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(minWidth: 760, minHeight: 560)
    }
}

// MARK: - Reusable Open-Access Clinical Resources & Single-Persona Architecture Browser Sheet

public struct OpenTherapeuticResourcesSheet: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss
    public var onSelectWritingTemplate: ((String) -> Void)?

    public init(onSelectWritingTemplate: ((String) -> Void)? = nil) {
        self.onSelectWritingTemplate = onSelectWritingTemplate
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Single-Persona Clinical Stance & Open-Access Therapeutic Resources")
                        .font(.title3.weight(.bold))
                    Text("Grounded in 2026 Digital Therapeutic Nexus research, anti-sycophancy clinical guardrails, and freely available public protocols")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.borderedProminent)
            }
            .padding(18)
            .background(.bar)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("SINGLE-PERSONA CLINICAL STANCE (DIGITAL THERAPEUTIC NEXUS)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)

                        ForEach(CompanionClinicalStance.allCases) { stance in
                            let selected = state.profile.clinicalStance == stance
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: stance.symbol)
                                    .font(.title3)
                                    .foregroundStyle(selected ? .white : Color.accentColor)
                                    .frame(width: 34, height: 34)
                                    .background(selected ? Color.accentColor : Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(stance.title).font(.subheadline.weight(.bold))
                                    Text(stance.clinicalDescription).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button(selected ? "Selected" : "Activate") {
                                    state.profile.clinicalStance = stance
                                    state.saveProfile()
                                    state.statusBanner = "Activated \(stance.title)"
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(selected ? .green : .accentColor)
                                .controlSize(.small)
                            }
                            .padding(12)
                            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("FREELY AVAILABLE OPEN-ACCESS THERAPEUTIC PROTOCOLS & WORKBOOKS")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)

                        ForEach(OpenTherapeuticResourcesCatalog.all) { res in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(res.title).font(.subheadline.weight(.bold))
                                        Text(res.organization).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if let tmplID = res.writingTemplateID {
                                        Button("Start Writing Protocol") {
                                            dismiss()
                                            onSelectWritingTemplate?(tmplID)
                                        }
                                        .buttonStyle(.borderedProminent)
                                        .tint(.teal)
                                        .controlSize(.small)
                                    }
                                    if let url = URL(string: res.url) {
                                        Link("Official Source", destination: url)
                                            .font(.caption)
                                    }
                                }
                                Text(res.summary).font(.caption).foregroundStyle(.secondary)
                            }
                            .padding(14)
                            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                }
                .padding(22)
            }
        }
        .frame(minWidth: 820, minHeight: 620)
    }
}

// MARK: - Native NSTextView Word Processor with Formatting Bar & Find/Replace (⌘F)

@MainActor
private final class WordProcessorTextController: ObservableObject {
    weak var textView: NSTextView?

    func wrapSelection(prefix: String, suffix: String) {
        guard let tv = textView else { return }
        let range = tv.selectedRange()
        let current = (tv.string as NSString).substring(with: range)
        let replacement = current.isEmpty ? "\(prefix)text\(suffix)" : "\(prefix)\(current)\(suffix)"
        tv.insertText(replacement, replacementRange: range)
        if current.isEmpty {
            tv.setSelectedRange(NSRange(location: range.location + prefix.count, length: 4))
        }
    }

    func toggleLinePrefix(_ prefix: String) {
        guard let tv = textView else { return }
        let ns = tv.string as NSString
        let para = ns.paragraphRange(for: tv.selectedRange())
        let line = ns.substring(with: para)
        if line.hasPrefix(prefix) {
            tv.insertText(String(line.dropFirst(prefix.count)), replacementRange: para)
        } else {
            tv.insertText(prefix + line, replacementRange: para)
        }
    }

    func openFindPanel() {
        guard let tv = textView else { return }
        tv.window?.makeFirstResponder(tv)
        let item = NSMenuItem()
        item.tag = NSTextFinder.Action.showFindInterface.rawValue
        tv.performFindPanelAction(item)
    }
}

private struct WordProcessorEditorWithToolbar: View {
    @Binding var text: String
    let typography: WritingTypographyStyle
    let fontSize: Double
    let minHeight: CGFloat
    let isFocusMode: Bool

    @StateObject private var controller = WordProcessorTextController()

    var body: some View {
        VStack(spacing: 0) {
            if !isFocusMode {
                HStack(spacing: 4) {
                    Button { controller.toggleLinePrefix("## ") } label: {
                        Text("H2").font(.caption2.weight(.bold))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .help("Heading")

                    Button { controller.wrapSelection(prefix: "**", suffix: "**") } label: {
                        Image(systemName: "bold").font(.caption2)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .help("Bold")

                    Button { controller.wrapSelection(prefix: "*", suffix: "*") } label: {
                        Image(systemName: "italic").font(.caption2)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .help("Italic")

                    Button { controller.toggleLinePrefix("> ") } label: {
                        Image(systemName: "text.quote").font(.caption2)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .help("Blockquote")

                    Button { controller.toggleLinePrefix("• ") } label: {
                        Image(systemName: "list.bullet").font(.caption2)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .help("Bullet List")

                    Spacer()

                    Button {
                        controller.openFindPanel()
                    } label: {
                        Label("Find (⌘F)", systemImage: "magnifyingglass")
                            .font(.caption2)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color.secondary.opacity(0.05))

                Divider()
            }

            WordProcessorNSTextView(
                text: $text,
                typography: typography,
                fontSize: fontSize,
                controller: controller
            )
            .frame(minHeight: minHeight)
        }
        .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(isFocusMode ? Color.clear : Color.secondary.opacity(0.18)))
    }
}

private struct WordProcessorNSTextView: NSViewRepresentable {
    @Binding var text: String
    let typography: WritingTypographyStyle
    let fontSize: Double
    let controller: WordProcessorTextController

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        scroll.borderType = .noBorder

        let tv = NSTextView()
        tv.isEditable = true
        tv.isSelectable = true
        tv.isRichText = false
        tv.usesFindBar = true
        tv.isIncrementalSearchingEnabled = true
        tv.isAutomaticQuoteSubstitutionEnabled = true
        tv.isAutomaticDashSubstitutionEnabled = true
        tv.isContinuousSpellCheckingEnabled = true
        tv.isGrammarCheckingEnabled = true
        tv.allowsUndo = true
        tv.drawsBackground = true
        tv.backgroundColor = .textBackgroundColor
        tv.textContainerInset = NSSize(width: 18, height: 18)
        tv.minSize = NSSize(width: 0, height: 360)
        tv.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        tv.isVerticallyResizable = true
        tv.isHorizontallyResizable = false
        tv.autoresizingMask = [.width]
        tv.textContainer?.containerSize = NSSize(width: 680, height: CGFloat.greatestFiniteMagnitude)
        tv.textContainer?.widthTracksTextView = true
        tv.delegate = context.coordinator
        applyTypography(to: tv)
        tv.string = text

        scroll.documentView = tv
        controller.textView = tv
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let tv = scroll.documentView as? NSTextView else { return }
        controller.textView = tv
        if tv.string != text {
            let selected = tv.selectedRange()
            tv.string = text
            let clamped = NSRange(location: min(selected.location, (text as NSString).length), length: 0)
            tv.setSelectedRange(clamped)
        }
        applyTypography(to: tv)
    }

    private func applyTypography(to tv: NSTextView) {
        let nsFont: NSFont
        switch typography {
        case .serif:
            nsFont = NSFont(name: "Georgia", size: fontSize) ?? NSFont.systemFont(ofSize: fontSize)
        case .sans:
            nsFont = NSFont.systemFont(ofSize: fontSize)
        case .mono:
            nsFont = NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
        }
        tv.font = nsFont
        let para = NSMutableParagraphStyle()
        para.lineSpacing = 6
        tv.defaultParagraphStyle = para
        tv.typingAttributes[.font] = nsFont
        tv.typingAttributes[.paragraphStyle] = para
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: WordProcessorNSTextView
        init(_ parent: WordProcessorNSTextView) { self.parent = parent }

        func textDidChange(_ notification: Notification) {
            guard let tv = notification.object as? NSTextView else { return }
            if parent.text != tv.string {
                parent.text = tv.string
            }
        }
    }
}
