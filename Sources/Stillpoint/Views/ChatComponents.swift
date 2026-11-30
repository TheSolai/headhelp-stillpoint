import SwiftUI
import AppKit
import AVFoundation
import StillpointCore

// MARK: - Native macOS Speech Synthesizer for Chat Messages

@MainActor
final class ChatSpeechPlayer: ObservableObject {
    static let shared = ChatSpeechPlayer()
    private let synth = AVSpeechSynthesizer()
    @Published var speakingMessageID: UUID?

    func toggleSpeak(messageID: UUID, text: String) {
        if speakingMessageID == messageID && synth.isSpeaking {
            synth.stopSpeaking(at: .immediate)
            speakingMessageID = nil
            return
        }
        if synth.isSpeaking {
            synth.stopSpeaking(at: .immediate)
        }
        let clean = text.replacingOccurrences(of: #"\[\d+\]"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "### ", with: "")
        let utterance = AVSpeechUtterance(string: clean)
        utterance.rate = 0.48
        speakingMessageID = messageID
        synth.speak(utterance)
    }

    func stop() {
        synth.stopSpeaking(at: .immediate)
        speakingMessageID = nil
    }
}

// MARK: - Block-Aware Markdown Chat Renderer (Paragraphs, Numbered Steps, Bullets, Quotes)

struct StructuredChatMarkdownView: View {
    let text: String
    var fontSize: CGFloat = 14

    private var blocks: [String] {
        text.replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                if block.hasPrefix("### ") || block.hasPrefix("## ") || block.hasPrefix("# ") {
                    let clean = block.replacingOccurrences(of: #"^#{1,4}\s*"#, with: "", options: .regularExpression)
                    Text(.init(clean))
                        .font(.system(size: fontSize + 1, weight: .bold))
                        .padding(.top, 2)
                } else if block.components(separatedBy: "\n").allSatisfy({
                    let t = $0.trimmingCharacters(in: .whitespaces)
                    return t.isEmpty || t.hasPrefix("- ") || t.hasPrefix("• ") || t.range(of: #"^\d+[\.\)]\s"#, options: .regularExpression) != nil
                }) {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(block.components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in
                            let trimmed = line.trimmingCharacters(in: .whitespaces)
                            if !trimmed.isEmpty {
                                HStack(alignment: .top, spacing: 7) {
                                    if let m = trimmed.range(of: #"^\d+[\.\)]"#, options: .regularExpression) {
                                        let num = String(trimmed[m])
                                        let rest = String(trimmed[m.upperBound...]).trimmingCharacters(in: .whitespaces)
                                        Text(num)
                                            .font(.system(size: fontSize - 1, weight: .bold, design: .rounded))
                                            .foregroundStyle(Color.accentColor)
                                            .frame(width: 20, alignment: .leading)
                                        Text(.init(rest))
                                            .font(.system(size: fontSize))
                                            .lineSpacing(3)
                                            .fixedSize(horizontal: false, vertical: true)
                                    } else {
                                        let rest = trimmed.replacingOccurrences(of: #"^[-•]\s*"#, with: "", options: .regularExpression)
                                        Circle()
                                            .fill(Color.accentColor)
                                            .frame(width: 5, height: 5)
                                            .padding(.top, 6)
                                        Text(.init(rest))
                                            .font(.system(size: fontSize))
                                            .lineSpacing(3)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                        }
                    }
                } else {
                    Text(.init(block))
                        .font(.system(size: fontSize))
                        .lineSpacing(3.5)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

// MARK: - Interactive Agentic Tool Card Renderer (Inline Widgets inside Chat Bubbles)

struct InteractiveChatToolCard: View {
    @EnvironmentObject private var state: AppState
    let invocation: ChatToolInvocation

    // Inline widget state
    @State private var showBreathingPacer = false
    @State private var cbtSituation = ""
    @State private var cbtHotThought = ""
    @State private var cbtEvidenceAgainst = ""
    @State private var cbtBalancedThought = ""
    @State private var cbtSaved = false

    @State private var checkInMood: Double = 6
    @State private var checkInDistress: Double = 4
    @State private var checkInSaved = false

    @State private var homeworkSaved = false

    @State private var expressiveText = ""
    @State private var expressiveSaved = false

    @State private var partName = ""
    @State private var partBodyLocation = ""
    @State private var partProtectiveJob = ""
    @State private var partSelfResponse = ""
    @State private var partSaved = false

    private var breathPattern: BreathPattern {
        switch invocation.parameters["pattern"] {
        case "box": return .box
        case "physiologicalSigh": return .physiologicalSigh
        case "coherent": return .coherent
        default: return .extendedExhale
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: invocation.kind.symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 28, height: 28)
                    .background(Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 7, style: .continuous))

                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 5) {
                        Text("TOOL · \(invocation.kind.slashCommand.uppercased())")
                            .font(.system(size: 9.5, weight: .bold))
                            .tracking(0.5)
                            .foregroundStyle(Color.accentColor)
                        Text("· \(invocation.title)")
                            .font(.caption.weight(.bold))
                            .lineLimit(1)
                    }
                    Text(invocation.subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Spacer()
                primaryActionButton
            }

            // Expanded Interactive Body per Tool Kind
            switch invocation.kind {
            case .startBreathing:
                if showBreathingPacer {
                    BreathingPacerView(pattern: breathPattern)
                        .frame(height: 225)
                }

            case .thoughtRecord:
                VStack(alignment: .leading, spacing: 7) {
                    TextField("Situation / Trigger…", text: $cbtSituation)
                        .textFieldStyle(.roundedBorder)
                        .font(.caption)
                    TextField("Automatic hot thought…", text: $cbtHotThought)
                        .textFieldStyle(.roundedBorder)
                        .font(.caption)
                    TextField("Evidence that doesn't fit this thought…", text: $cbtEvidenceAgainst)
                        .textFieldStyle(.roundedBorder)
                        .font(.caption)
                    TextField("More balanced, compassionate alternative thought…", text: $cbtBalancedThought)
                        .textFieldStyle(.roundedBorder)
                        .font(.caption)

                    HStack {
                        Spacer()
                        Button(cbtSaved ? "Saved to Encrypted Journal ✓" : "Save Thought Record to Journal") {
                            let body = """
                            CBT Thought Record
                            • Situation: \(cbtSituation)
                            • Automatic Thought: \(cbtHotThought)
                            • Evidence Against: \(cbtEvidenceAgainst)
                            • Balanced Alternative: \(cbtBalancedThought)
                            """
                            state.upsertJournal(JournalEntry(
                                title: "CBT Thought Record: \(cbtHotThought.isEmpty ? "Reflection" : String(cbtHotThought.prefix(36)))",
                                plainText: body,
                                tags: ["cbt", "thought-record"]
                            ))
                            cbtSaved = true
                            state.markToolInvocationCompleted(toolID: invocation.id)
                            state.statusBanner = "Saved CBT Thought Record to Encrypted Journal"
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .disabled(cbtSaved || invocation.isCompleted || (cbtHotThought.isEmpty && cbtBalancedThought.isEmpty))
                    }
                }
                .onAppear {
                    if cbtHotThought.isEmpty, let seed = invocation.parameters["seedThought"] {
                        cbtHotThought = seed
                    }
                }

            case .somaticCheckIn:
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Mood: \(Int(checkInMood))/10")
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .frame(width: 85, alignment: .leading)
                        Slider(value: $checkInMood, in: 1...10, step: 1)
                    }
                    HStack {
                        Text("SUDs: \(Int(checkInDistress))/10")
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .frame(width: 85, alignment: .leading)
                        Slider(value: $checkInDistress, in: 0...10, step: 1)
                    }
                    HStack {
                        Spacer()
                        Button((checkInSaved || invocation.isCompleted) ? "Check-In Logged ✓" : "Log Check-In") {
                            state.logMood(MoodCheckIn(mood: Int(checkInMood), distress: Int(checkInDistress), note: "Logged via Chat Tool"))
                            checkInSaved = true
                            state.markToolInvocationCompleted(toolID: invocation.id)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .disabled(checkInSaved || invocation.isCompleted)
                    }
                }

            case .expressiveWrite:
                VStack(alignment: .leading, spacing: 7) {
                    Text(invocation.parameters["prompt"] ?? "Write continuously without worrying about grammar or structure:")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    TextEditor(text: $expressiveText)
                        .font(.system(size: 13.5, design: .serif))
                        .frame(minHeight: 110)
                        .padding(6)
                        .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(.quaternary))
                    HStack {
                        Text("\(expressiveText.split { $0.isWhitespace || $0.isNewline }.count) words")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Open Full Writing Studio") {
                            state.selectedTab = .writing
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Button((expressiveSaved || invocation.isCompleted) ? "Saved to Journal ✓" : "Save Sprint to Journal") {
                            state.upsertJournal(JournalEntry(
                                title: "Expressive Writing Sprint",
                                plainText: expressiveText,
                                tags: ["expressive-writing", "pennebaker"]
                            ))
                            expressiveSaved = true
                            state.markToolInvocationCompleted(toolID: invocation.id)
                            state.statusBanner = "Saved Expressive Writing Sprint to Encrypted Journal"
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .disabled(expressiveSaved || invocation.isCompleted || expressiveText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }

            case .partsDialogue:
                VStack(alignment: .leading, spacing: 7) {
                    TextField("1. Name of the part (e.g., Harsh Critic, Over-Worker, Numb Protector)…", text: $partName)
                        .textFieldStyle(.roundedBorder)
                        .font(.caption)
                    TextField("2. Where do you feel it in/around your body?", text: $partBodyLocation)
                        .textFieldStyle(.roundedBorder)
                        .font(.caption)
                    TextField("3. What is this part's protective job (what is it afraid would happen if it stopped)?", text: $partProtectiveJob)
                        .textFieldStyle(.roundedBorder)
                        .font(.caption)
                    TextField("4. Compassionate response from your core adult Self…", text: $partSelfResponse)
                        .textFieldStyle(.roundedBorder)
                        .font(.caption)
                    HStack {
                        Spacer()
                        Button((partSaved || invocation.isCompleted) ? "Saved Parts Dialogue ✓" : "Save Parts Dialogue to Journal") {
                            let body = """
                            IFS Parts & Inner-Critic Check-In
                            • Active Part: \(partName)
                            • Somatic Location: \(partBodyLocation)
                            • Protective Job / Fear: \(partProtectiveJob)
                            • Compassionate Self Response: \(partSelfResponse)
                            """
                            state.upsertJournal(JournalEntry(
                                title: "Parts Dialogue: \(partName.isEmpty ? "Protective Part" : partName)",
                                plainText: body,
                                tags: ["ifs", "parts-work", "inner-critic"]
                            ))
                            partSaved = true
                            state.markToolInvocationCompleted(toolID: invocation.id)
                            state.statusBanner = "Saved IFS Parts Dialogue to Encrypted Journal"
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .disabled(partSaved || invocation.isCompleted || (partName.isEmpty && partProtectiveJob.isEmpty))
                    }
                }

            default:
                EmptyView()
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.accentColor.opacity(0.07), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(Color.accentColor.opacity(0.24), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var primaryActionButton: some View {
        switch invocation.kind {
        case .startBreathing:
            Button(showBreathingPacer ? "Hide Pacer" : "Start Pacer") {
                withAnimation(.easeInOut(duration: 0.18)) { showBreathingPacer.toggle() }
            }
            .buttonStyle(.borderedProminent)
            .tint(.teal)
            .controlSize(.mini)

        case .assignHomework:
            Button((homeworkSaved || invocation.isCompleted) ? "Assigned ✓" : "Add Homework") {
                let title = invocation.parameters["title"] ?? invocation.title
                let instructions = invocation.parameters["instructions"] ?? invocation.subtitle
                let fwRaw = invocation.parameters["framework"] ?? "somatic"
                let fw = TherapeuticFramework(rawValue: fwRaw) ?? .somatic
                let due = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
                let hw = HomeworkAssignment(
                    title: title,
                    instructions: instructions,
                    framework: fw,
                    dueDate: due,
                    frequency: .daily,
                    targetCount: 5
                )
                state.upsertHomework(hw)
                homeworkSaved = true
                state.markToolInvocationCompleted(toolID: invocation.id)
                state.statusBanner = "Assigned homework: \(title)"
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.mini)
            .disabled(homeworkSaved || invocation.isCompleted)

        case .startCourseModule:
            Button("Begin Session") {
                if let cID = invocation.parameters["courseID"],
                   let mID = invocation.parameters["moduleID"],
                   let c = Curriculum.course(cID),
                   let m = Curriculum.module(cID, mID) {
                    state.activeSession = ActiveSessionTarget(course: c, module: m)
                } else if let next = state.nextRecommendedSession() {
                    state.activeSession = next
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.mini)

        default:
            EmptyView()
        }
    }
}

// MARK: - Slash Command & Tool Palette Bar for Chat Input

struct ChatToolsQuickBar: View {
    var onSelectTool: (ChatToolKind) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: "wrench.and.screwdriver.fill")
                        .font(.caption2)
                        .foregroundStyle(Color.accentColor)
                    Text("Tools:")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                }

                ForEach(ChatToolKind.allCases) { tool in
                    Button {
                        onSelectTool(tool)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: tool.symbol)
                                .font(.caption2)
                            Text(tool.slashCommand)
                                .font(.caption2.monospaced().weight(.bold))
                            Text(tool.title)
                                .font(.caption2)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.secondary.opacity(0.09), in: Capsule())
                        .foregroundStyle(.primary)
                    }
                    .buttonStyle(.plain)
                    .help(tool.summary)
                }
            }
        }
    }
}

// MARK: - Rich Assistant Message Card for Book Chat

struct BookChatAssistantCard: View {
    @ObservedObject private var speech = ChatSpeechPlayer.shared
    let message: ChatMessage
    let book: BookRecord
    var onJumpToChunk: (Int) -> Void
    var onOpenExercise: (String) -> Void
    var onSaveToJournal: () -> Void
    var onAskFollowUp: (String) -> Void

    @State private var expandedCitationID: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            // Header
            HStack(spacing: 6) {
                Image(systemName: "text.book.closed.fill")
                    .font(.caption)
                    .foregroundStyle(Color.accentColor)
                Text("Book Guide")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.accentColor)
                Spacer()

                Button {
                    speech.toggleSpeak(messageID: message.id, text: message.text)
                } label: {
                    Image(systemName: speech.speakingMessageID == message.id ? "stop.circle.fill" : "speaker.wave.2")
                        .font(.caption2)
                        .foregroundStyle(speech.speakingMessageID == message.id ? Color.accentColor : .secondary)
                }
                .buttonStyle(.borderless)
                .help("Read response aloud")

                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(message.text, forType: .string)
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .help("Copy answer")

                Button(action: onSaveToJournal) {
                    Label("To Journal", systemImage: "book.closed")
                        .font(.caption2)
                }
                .buttonStyle(.borderless)
                .help("Save this response to your Encrypted Journal")

                Text(message.date.formatted(date: .omitted, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            // Structured Markdown Content
            StructuredChatMarkdownView(text: message.text, fontSize: 13.5)

            // Agentic Interactive Tool Invocations
            ForEach(message.toolInvocations) { tool in
                InteractiveChatToolCard(invocation: tool)
            }

            // Interactive Recommended Exercise Card
            if let exID = message.suggestedExerciseID, let ex = Curriculum.exercise(exID) {
                HStack(spacing: 10) {
                    Image(systemName: ex.framework.symbol)
                        .font(.subheadline)
                        .foregroundStyle(.teal)
                        .frame(width: 28, height: 28)
                        .background(Color.teal.opacity(0.14), in: RoundedRectangle(cornerRadius: 7, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Try Now: \(ex.title) (\(ex.minutes)m)")
                            .font(.caption.weight(.bold))
                        Text(ex.summary)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    Spacer()
                    Button("Practice") {
                        onOpenExercise(ex.id)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.teal)
                    .controlSize(.mini)
                }
                .padding(9)
                .background(Color.teal.opacity(0.09), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Color.teal.opacity(0.25)))
            }

            // Expandable Source Citations with Snippet Preview + Jump to Reader
            if !message.citations.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("CITED PASSAGES IN THIS BOOK")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.5)
                        .foregroundStyle(.secondary)

                    ForEach(Array(message.citations.enumerated()), id: \.element.id) { idx, cit in
                        let isExpanded = expandedCitationID == cit.id
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 6) {
                                Text("[\(idx + 1)]")
                                    .font(.caption2.monospacedDigit().weight(.bold))
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Color.accentColor.opacity(0.16), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                                    .foregroundStyle(Color.accentColor)

                                Text(cit.location.isEmpty ? "Passage #\(cit.chunkIndex + 1)" : cit.location)
                                    .font(.caption.weight(.semibold))
                                    .lineLimit(1)

                                Spacer()

                                Button {
                                    withAnimation(.easeInOut(duration: 0.15)) {
                                        expandedCitationID = isExpanded ? nil : cit.id
                                    }
                                } label: {
                                    Text(isExpanded ? "Hide quote" : "Quote")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)

                                Button {
                                    onJumpToChunk(cit.chunkIndex)
                                } label: {
                                    HStack(spacing: 3) {
                                        Text("Go")
                                        Image(systemName: "arrow.turn.down.left")
                                    }
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(Color.accentColor)
                                }
                                .buttonStyle(.plain)
                                .help("Scroll the reader directly to this passage")
                            }

                            if isExpanded {
                                Text("\"\(cit.excerpt)\"")
                                    .font(.caption)
                                    .italic()
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .padding(.top, 2)
                            }
                        }
                        .padding(8)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(.quaternary))
                    }
                }
            }

            // Follow-up question chips
            if !message.followUpQuestions.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(message.followUpQuestions, id: \.self) { q in
                        Button {
                            onAskFollowUp(q)
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "arrow.turn.down.right")
                                    .font(.caption2)
                                    .foregroundStyle(Color.accentColor)
                                Text(q)
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                Spacer()
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.15), lineWidth: 1)
        )
    }
}
