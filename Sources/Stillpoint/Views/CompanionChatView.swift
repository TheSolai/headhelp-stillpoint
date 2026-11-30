import SwiftUI
import AppKit
import StillpointCore

struct CompanionChatView: View {
    @EnvironmentObject private var state: AppState
    @State private var draftMessage = ""
    @State private var threadSearch = ""
    @State private var showPinnedOnly = false
    @State private var showingOpenResourcesSheet = false
    @State private var showingAllPinnedDrawer = false
    @State private var renamingConversationID: UUID? = nil
    @State private var renameDraftText = ""
    @FocusState private var isInputFocused: Bool

    private static let starterPrompts = [
        "/breathe Guide me through an extended-exhale breathing exercise to calm my nervous system",
        "/cbt Help me examine an automatic self-critical thought with a thought record",
        "/compare Compare what van der Kolk, Tonkov, and Mahasi Sayadaw say about body awareness",
        "How do I recognize an emotional flashback and what steps help me return to the present?",
        "/homework Assign a 5-minute daily somatic grounding practice for this week",
    ]

    private var filteredConversations: [ChatConversation] {
        let q = threadSearch.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return state.conversations }
        return state.conversations.filter { conv in
            conv.title.lowercased().contains(q)
                || conv.messages.contains { $0.text.lowercased().contains(q) }
        }
    }

    var body: some View {
        HSplitView {
            threadsSidebar
                .frame(minWidth: 245, idealWidth: 275, maxWidth: 330)
            conversationDetail
                .frame(minWidth: 560)
        }
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(nsColor: .windowBackgroundColor))
        .sheet(isPresented: $showingOpenResourcesSheet) {
            OpenTherapeuticResourcesSheet()
                .environmentObject(state)
        }
        .sheet(isPresented: $showingAllPinnedDrawer) {
            GlobalPinnedInsightsSheet()
                .environmentObject(state)
        }
    }

    // MARK: - Left Sidebar: Threads, Search & AI Engine Picker

    private var threadsSidebar: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Companion Studio")
                            .font(.headline)
                        Text("Agentic RAG · 22 books · 8 tools")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        state.createConversation()
                    } label: {
                        Label("New Chat", systemImage: "square.and.pencil")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }

                // Thread search
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("Search conversations…", text: $threadSearch)
                        .textFieldStyle(.plain)
                        .font(.caption)
                    if !threadSearch.isEmpty {
                        Button { threadSearch = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(.quaternary))

                Picker("AI Engine", selection: Binding(
                    get: { state.profile.aiMode },
                    set: { state.profile.aiMode = $0; state.saveProfile() }
                )) {
                    ForEach(AIMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.menu)
                .controlSize(.small)
            }
            .padding(12)
            .background(.bar)

            Divider()

            ScrollView {
                LazyVStack(spacing: 6) {
                    ForEach(filteredConversations) { conv in
                        let selected = conv.id == state.activeConversation?.id
                        let pinnedCount = conv.messages.filter(\.isPinned).count
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(conv.title)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                Spacer()
                                if let f = conv.focus {
                                    FrameworkBadge(framework: f)
                                }
                            }
                            HStack(spacing: 6) {
                                Text("\(conv.messages.count) msgs")
                                if let bid = conv.scopedBookID,
                                   let b = state.books.first(where: { $0.id == bid }) {
                                    Text("· @\(String(b.title.prefix(18)))")
                                        .foregroundStyle(Color.accentColor)
                                }
                                if pinnedCount > 0 {
                                    Text("· \(pinnedCount) 📌")
                                }
                                Spacer()
                                Text(conv.updatedAt.formatted(date: .abbreviated, time: .omitted))
                            }
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(selected ? Color.accentColor.opacity(0.15) : Color.secondary.opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(selected ? Color.accentColor.opacity(0.6) : .clear, lineWidth: 1.5)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .onTapGesture {
                            state.activeConversationID = conv.id
                        }
                        .contextMenu {
                            Button("Rename Conversation…") {
                                renamingConversationID = conv.id
                                renameDraftText = conv.title
                            }
                            Button("Compile Session Summary to Journal") {
                                state.summarizeConversationToJournal(conv)
                            }
                            Button("Export Transcript to Journal") {
                                state.exportConversationToJournal(conv)
                            }
                            Divider()
                            Button("Delete Conversation", role: .destructive) {
                                state.deleteConversation(conv.id)
                            }
                        }
                        .popover(isPresented: Binding(
                            get: { renamingConversationID == conv.id },
                            set: { if !$0 { renamingConversationID = nil } }
                        )) {
                            HStack(spacing: 8) {
                                TextField("Conversation title…", text: $renameDraftText)
                                    .textFieldStyle(.roundedBorder)
                                    .frame(width: 210)
                                    .onSubmit {
                                        state.renameConversation(conv.id, newTitle: renameDraftText)
                                        renamingConversationID = nil
                                    }
                                Button("Save") {
                                    state.renameConversation(conv.id, newTitle: renameDraftText)
                                    renamingConversationID = nil
                                }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                            }
                            .padding(10)
                        }
                    }
                }
                .padding(10)
            }
        }
    }

    // MARK: - Right Pane: Conversation Header, Stream & Tool-Enabled Input Bar

    private var conversationDetail: some View {
        let conv = state.activeConversation
        let displayedMessages: [ChatMessage] = {
            let list = conv?.messages ?? []
            return showPinnedOnly ? list.filter(\.isPinned) : list
        }()

        return VStack(spacing: 0) {
            // Top bar: Therapeutic Lens + @Book Scope Selector + Pinned Filter + Export
            HStack(spacing: 8) {
                Text("Lens:")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                Button {
                    state.setConversationFocus(nil)
                } label: {
                    Text("All")
                        .font(.caption2.weight(conv?.focus == nil ? .bold : .regular))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(conv?.focus == nil ? Color.accentColor.opacity(0.22) : Color.secondary.opacity(0.08)))
                }
                .buttonStyle(.plain)

                ForEach(TherapeuticFramework.allCases) { fw in
                    let active = conv?.focus == fw
                    Button {
                        state.setConversationFocus(fw)
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: fw.symbol)
                            Text(fw.shortTitle)
                        }
                        .font(.caption2.weight(active ? .bold : .regular))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(active ? frameworkColor(fw).opacity(0.22) : Color.secondary.opacity(0.08)))
                        .foregroundStyle(active ? frameworkColor(fw) : .primary)
                    }
                    .buttonStyle(.plain)
                }

                Divider().frame(height: 14)

                // @Book Context Scope Menu (Supports Single or Multi-Book Subset)
                Menu {
                    Button("All 22 Books (Entire Library)") {
                        state.setConversationScopedBook(nil)
                    }
                    Divider()
                    Text("Toggle 1 or More Books for Scoped / Comparative RAG:")
                    ForEach(state.books.filter { $0.status == .ready }) { b in
                        let isSelected = (conv?.scopedBookID == b.id) || (conv?.scopedBookIDs.contains(b.id) == true)
                        Button {
                            state.toggleConversationScopedBook(b.id)
                        } label: {
                            HStack {
                                Text(b.title)
                                if isSelected {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "at")
                            .font(.caption2.weight(.bold))
                        let multiCount = conv?.scopedBookIDs.count ?? 0
                        if multiCount > 1 {
                            Text("\(multiCount) Books Selected")
                                .font(.caption2.weight(.semibold))
                        } else if let bid = conv?.scopedBookID ?? conv?.scopedBookIDs.first,
                                  let b = state.books.first(where: { $0.id == bid }) {
                            Text(b.title)
                                .font(.caption2.weight(.semibold))
                                .lineLimit(1)
                                .frame(maxWidth: 135)
                        } else {
                            Text("All 22 Books")
                                .font(.caption2.weight(.medium))
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.accentColor.opacity(0.12), in: Capsule())
                    .foregroundStyle(Color.accentColor)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .help("Scope retrieval to 1 or multiple specific books, or search across all 22 books")

                // Single-Persona Adaptive Clinical Stance Selector
                Menu {
                    Text("Single-Persona Clinical Stance (Stillpoint Guide)")
                    Divider()
                    ForEach(CompanionClinicalStance.allCases) { stance in
                        Button {
                            state.profile.clinicalStance = stance
                            state.saveProfile()
                            state.statusBanner = "Stance set to \(stance.title)"
                        } label: {
                            HStack {
                                Image(systemName: stance.symbol)
                                Text(stance.title)
                                if state.profile.clinicalStance == stance {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                    Divider()
                    Button {
                        showingOpenResourcesSheet = true
                    } label: {
                        Label("Open Clinical Resources & Stance Guide…", systemImage: "globe.americas.fill")
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: state.profile.clinicalStance.symbol)
                            .font(.caption2)
                        Text(state.profile.clinicalStance.shortTitle)
                            .font(.caption2.weight(.semibold))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.indigo.opacity(0.14), in: Capsule())
                    .foregroundStyle(.indigo)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .help(state.profile.clinicalStance.clinicalDescription)

                Button {
                    showingOpenResourcesSheet = true
                } label: {
                    Label("Free Resources", systemImage: "globe.americas.fill")
                        .font(.caption2)
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
                .help("Browse freely available open-access protocols (VA/NCPTSD, WHO, CCI, Pennebaker, Neff)")

                Spacer()

                Button {
                    showPinnedOnly.toggle()
                } label: {
                    Label("Pinned", systemImage: showPinnedOnly ? "pin.fill" : "pin")
                        .font(.caption2)
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)

                Button {
                    showingAllPinnedDrawer = true
                } label: {
                    Image(systemName: "tray.full.fill")
                        .font(.caption2)
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
                .help("Open Global Pinned Insights Vault across all conversations")

                if let conv, !conv.messages.isEmpty {
                    Menu {
                        Button("Compile Clinical Session Note to Journal") {
                            state.summarizeConversationToJournal(conv)
                        }
                        Button("Export Full Transcript to Journal") {
                            state.exportConversationToJournal(conv)
                        }
                    } label: {
                        Label("To Journal", systemImage: "book.closed")
                            .font(.caption2)
                    }
                    .menuStyle(.borderedButton)
                    .controlSize(.mini)
                    .fixedSize()
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 9)
            .background(.bar)

            Divider()

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 16) {
                        if displayedMessages.isEmpty && !showPinnedOnly {
                            welcomeBanner
                        } else if displayedMessages.isEmpty && showPinnedOnly {
                            Text("No pinned messages in this conversation yet. Click the pin icon on any message to bookmark it.")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .padding(24)
                        }

                        ForEach(displayedMessages) { msg in
                            ChatMessageRow(
                                message: msg,
                                onTogglePin: {
                                    if let cid = conv?.id {
                                        state.togglePinMessage(conversationID: cid, messageID: msg.id)
                                    }
                                },
                                onOpenExercise: { exID in
                                    if let ex = Curriculum.exercise(exID) {
                                        state.activeQuickExercise = ex
                                    }
                                },
                                onOpenCitationInReader: { cit in
                                    state.openBookInReader(cit.bookID, chunkIndex: cit.chunkIndex)
                                },
                                onSaveToJournal: {
                                    let entry = JournalEntry(
                                        title: "Companion Insight: \(conv?.title ?? "Session")",
                                        plainText: msg.text,
                                        tags: ["companion", "insight"]
                                    )
                                    state.upsertJournal(entry)
                                    state.statusBanner = "Saved Companion response to Encrypted Journal"
                                },
                                onAskFollowUp: { q in
                                    state.sendChatMessage(q)
                                },
                                onRegenerate: {
                                    state.regenerateLastChatResponse()
                                }
                            )
                            .id(msg.id)
                        }

                        if state.isGeneratingChat {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: "sparkles")
                                    .font(.title3)
                                    .foregroundStyle(Color.accentColor)
                                    .frame(width: 28, height: 28)
                                    .background(Color.accentColor.opacity(0.14), in: Circle())
                                VStack(alignment: .leading, spacing: 6) {
                                    if state.streamingReply.isEmpty {
                                        HStack(spacing: 8) {
                                            ProgressView().controlSize(.small)
                                            Text("Searching 22 books, running tools & composing response…")
                                                .font(.callout)
                                                .foregroundStyle(.secondary)
                                        }
                                    } else {
                                        StructuredChatMarkdownView(text: state.streamingReply, fontSize: 15)
                                    }
                                }
                                .padding(14)
                                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                        }
                        Color.clear.frame(height: 1).id("chatBottom")
                    }
                    .padding(22)
                }
                .onChange(of: conv?.messages.count) { _, _ in
                    withAnimation { proxy.scrollTo("chatBottom", anchor: .bottom) }
                }
            }

            Divider()

            // Slash Command & Interactive Tools Palette Bar + Input Box
            VStack(alignment: .leading, spacing: 8) {
                // Live Slash Command Auto-Complete Strip when typing "/"
                let trimmedDraft = draftMessage.trimmingCharacters(in: .whitespaces)
                if trimmedDraft.hasPrefix("/") && !trimmedDraft.contains(" ") {
                    let matchingTools = ChatToolKind.allCases.filter { $0.slashCommand.hasPrefix(trimmedDraft.lowercased()) }
                    if !matchingTools.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                Text("Matching slash commands:")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(Color.accentColor)
                                ForEach(matchingTools) { tool in
                                    Button {
                                        draftMessage = "\(tool.slashCommand) "
                                        isInputFocused = true
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: tool.symbol)
                                            Text(tool.slashCommand).font(.caption2.monospaced().weight(.bold))
                                            Text("— \(tool.title)").font(.caption2)
                                        }
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 4)
                                        .background(Color.accentColor.opacity(0.15), in: Capsule())
                                        .foregroundStyle(Color.accentColor)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }

                ChatToolsQuickBar { tool in
                    if draftMessage.trimmingCharacters(in: .whitespaces).isEmpty {
                        state.sendChatMessage(tool.slashCommand)
                    } else if !draftMessage.hasPrefix("/") {
                        draftMessage = "\(tool.slashCommand) \(draftMessage)"
                        isInputFocused = true
                    }
                }

                HStack(alignment: .bottom, spacing: 10) {
                    TextField("Ask a question or type /breathe, /cbt, /checkin, /homework, /write, /parts, /compare…", text: $draftMessage, axis: .vertical)
                        .textFieldStyle(.plain)
                        .font(.system(size: 15))
                        .lineLimit(1...5)
                        .padding(10)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(.quaternary))
                        .focused($isInputFocused)
                        .onSubmit(sendCurrent)

                    if state.isGeneratingChat {
                        Button {
                            state.cancelChatGeneration()
                        } label: {
                            Label("Stop", systemImage: "stop.circle.fill")
                                .font(.subheadline.weight(.semibold))
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                        .controlSize(.large)
                    } else {
                        Button(action: sendCurrent) {
                            Label("Send", systemImage: "arrow.up.circle.fill")
                                .font(.subheadline.weight(.semibold))
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(draftMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.bar)
        }
    }

    private var welcomeBanner: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Stillpoint Companion & Therapeutic Tools")
                .font(.title2.weight(.bold))
            Text("Grounded in your 22-book library (1.09M words) with interactive inline tools: launch breathing pacers (`/breathe`), build CBT thought records (`/cbt`), log somatic check-ins (`/checkin`), assign homework (`/homework`), compare authors (`/compare`), or launch guided course modules (`/session`).")
                .font(.callout)
                .foregroundStyle(.secondary)

            // Tool cards grid
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 10)], spacing: 10) {
                ForEach(ChatToolKind.allCases) { tool in
                    Button {
                        state.sendChatMessage(tool.slashCommand)
                    } label: {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: tool.symbol)
                                .font(.title3)
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 30, height: 30)
                                .background(Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 5) {
                                    Text(tool.title)
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.primary)
                                    Text(tool.slashCommand)
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(Color.accentColor)
                                }
                                Text(tool.summary)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer()
                        }
                        .padding(10)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(.quaternary))
                    }
                    .buttonStyle(.plain)
                }
            }

            Text("Try a tool or question")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 4)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(Self.starterPrompts, id: \.self) { prompt in
                    Button {
                        state.sendChatMessage(prompt)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "sparkles")
                                .foregroundStyle(Color.accentColor)
                            Text(prompt)
                                .font(.callout)
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(10)
                        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(.quaternary))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.bottom, 12)
    }

    private func sendCurrent() {
        let msg = draftMessage
        draftMessage = ""
        state.sendChatMessage(msg)
    }
}

private struct ChatMessageRow: View {
    @ObservedObject private var speech = ChatSpeechPlayer.shared
    let message: ChatMessage
    var onTogglePin: () -> Void
    var onOpenExercise: (String) -> Void
    var onOpenCitationInReader: (Citation) -> Void
    var onSaveToJournal: () -> Void
    var onAskFollowUp: (String) -> Void
    var onRegenerate: () -> Void

    var body: some View {
        if message.role == .user {
            HStack {
                Spacer(minLength: 80)
                VStack(alignment: .trailing, spacing: 4) {
                    Text(message.text)
                        .font(.system(size: 15))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color.accentColor)
                        )
                    Text(message.date.formatted(date: .omitted, time: .shortened))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        } else {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "sparkles")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 30, height: 30)
                    .background(Color.accentColor.opacity(0.14), in: Circle())

                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        Text("Stillpoint Companion")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color.accentColor)
                        if let p = message.provider {
                            Text("· \(p)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()

                        Button {
                            speech.toggleSpeak(messageID: message.id, text: message.text)
                        } label: {
                            Label(speech.speakingMessageID == message.id ? "Stop" : "Speak", systemImage: speech.speakingMessageID == message.id ? "stop.circle.fill" : "speaker.wave.2")
                                .font(.caption2)
                        }
                        .buttonStyle(.borderless)

                        Button(action: onTogglePin) {
                            Image(systemName: message.isPinned ? "pin.fill" : "pin")
                                .font(.caption2)
                                .foregroundStyle(message.isPinned ? .orange : .secondary)
                        }
                        .buttonStyle(.borderless)
                        .help("Pin this message")

                        Button {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(message.text, forType: .string)
                        } label: {
                            Label("Copy", systemImage: "doc.on.doc")
                                .font(.caption2)
                        }
                        .buttonStyle(.borderless)

                        Button(action: onSaveToJournal) {
                            Label("To Journal", systemImage: "book.closed")
                                .font(.caption2)
                        }
                        .buttonStyle(.borderless)

                        Button(action: onRegenerate) {
                            Image(systemName: "arrow.clockwise")
                                .font(.caption2)
                        }
                        .buttonStyle(.borderless)
                        .help("Regenerate response using your active Clinical Stance")

                        Text(message.date.formatted(date: .omitted, time: .shortened))
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }

                    StructuredChatMarkdownView(text: message.text, fontSize: 15)

                    // Agentic Interactive Tool Invocations
                    ForEach(message.toolInvocations) { tool in
                        InteractiveChatToolCard(invocation: tool)
                    }

                    if let exID = message.suggestedExerciseID, let ex = Curriculum.exercise(exID) {
                        HStack(spacing: 12) {
                            Image(systemName: ex.framework.symbol)
                                .font(.title3)
                                .foregroundStyle(.teal)
                                .frame(width: 34, height: 34)
                                .background(Color.teal.opacity(0.15), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Guided Practice: \(ex.title) (\(ex.minutes) min)")
                                    .font(.caption.weight(.bold))
                                Text(ex.summary)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Start Practice") {
                                onOpenExercise(ex.id)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.teal)
                            .controlSize(.small)
                        }
                        .padding(11)
                        .background(Color.teal.opacity(0.09), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.teal.opacity(0.25)))
                    }

                    if !message.citations.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("GROUNDED IN YOUR THERAPEUTIC LIBRARY (\(message.citations.count))")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(0.5)
                                .foregroundStyle(.secondary)

                            ForEach(Array(message.citations.enumerated()), id: \.element.id) { i, cit in
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text("[\(i + 1)]")
                                            .font(.caption.monospacedDigit().weight(.bold))
                                            .foregroundStyle(Color.accentColor)
                                        Text(cit.bookTitle)
                                            .font(.caption.weight(.semibold))
                                            .lineLimit(1)
                                        if !cit.author.isEmpty {
                                            Text("· \(cit.author)")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                        if !cit.location.isEmpty {
                                            Text("· \(cit.location)")
                                                .font(.caption2)
                                                .foregroundStyle(.tertiary)
                                                .lineLimit(1)
                                        }
                                        Spacer()
                                        Button {
                                            onOpenCitationInReader(cit)
                                        } label: {
                                            Label("Open in Reader", systemImage: "text.book.closed.fill")
                                                .font(.caption2.weight(.semibold))
                                        }
                                        .buttonStyle(.bordered)
                                        .controlSize(.mini)
                                    }
                                    Text("\"\(cit.excerpt)\"")
                                        .font(.caption)
                                        .italic()
                                        .foregroundStyle(.secondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .padding(10)
                                .background(Color.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                            }
                        }
                    }

                    if !message.followUpQuestions.isEmpty {
                        HStack(spacing: 8) {
                            ForEach(message.followUpQuestions, id: \.self) { q in
                                Button {
                                    onAskFollowUp(q)
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: "arrow.turn.down.right")
                                            .font(.caption2)
                                        Text(q)
                                            .font(.caption.weight(.medium))
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color.accentColor.opacity(0.1), in: Capsule())
                                    .foregroundStyle(Color.accentColor)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(nsColor: .controlBackgroundColor))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(message.safetyFlag != nil ? Color.red.opacity(0.45) : (message.isPinned ? Color.orange.opacity(0.6) : Color.secondary.opacity(0.15)), lineWidth: message.isPinned ? 1.5 : 1)
                )
            }
        }
    }
}

// MARK: - Global Pinned Insights Sheet Across All Conversations

private struct GlobalPinnedInsightsSheet: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss

    private var pinnedItems: [(convTitle: String, message: ChatMessage)] {
        var out: [(String, ChatMessage)] = []
        for conv in state.conversations {
            for m in conv.messages where m.isPinned {
                out.append((conv.title, m))
            }
        }
        for (_, conv) in state.bookConversations {
            for m in conv.messages where m.isPinned {
                out.append((conv.title, m))
            }
        }
        return out.sorted { $0.1.date > $1.1.date }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Pinned Companion Insights (\(pinnedItems.count))")
                        .font(.title3.weight(.bold))
                    Text("Bookmarked messages across all Companion and Book Guide conversations")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Close") { dismiss() }
                    .buttonStyle(.borderedProminent)
            }
            .padding(16)
            .background(.bar)

            Divider()

            if pinnedItems.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "pin.slash")
                        .font(.title)
                        .foregroundStyle(.tertiary)
                    Text("No Pinned Messages Yet")
                        .font(.headline)
                    Text("Click the pin icon on any Companion response to save it to this central drawer.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(pinnedItems, id: \.message.id) { item in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Image(systemName: "pin.fill")
                                        .foregroundStyle(.orange)
                                        .font(.caption)
                                    Text(item.convTitle)
                                        .font(.caption.weight(.bold))
                                    Spacer()
                                    Text(item.message.date.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    Button("Send to Journal") {
                                        state.upsertJournal(JournalEntry(
                                            title: "Pinned Insight: \(item.convTitle)",
                                            plainText: item.message.text,
                                            tags: ["pinned", "companion"]
                                        ))
                                        state.statusBanner = "Saved pinned insight to Encrypted Journal"
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.mini)
                                }
                                StructuredChatMarkdownView(text: item.message.text, fontSize: 13.5)
                            }
                            .padding(14)
                            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.orange.opacity(0.35)))
                        }
                    }
                    .padding(20)
                }
            }
        }
        .frame(minWidth: 720, minHeight: 520)
    }
}
