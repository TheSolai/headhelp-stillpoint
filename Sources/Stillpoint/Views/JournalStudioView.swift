import SwiftUI
import AppKit
import StillpointCore

// MARK: - Rich Text Controller & NSTextView Wrapper

public final class JournalRichTextController: ObservableObject {
    fileprivate weak var textView: NSTextView?

    @Published public var isBold = false
    @Published public var isItalic = false
    @Published public var isUnderline = false
    @Published public var isHeading = false
    @Published public var isBulleted = false

    public func toggleBold() { toggleTrait(.bold); refreshState() }
    public func toggleItalic() { toggleTrait(.italic); refreshState() }

    public func toggleUnderline() {
        guard let textView else { return }
        let range = textView.selectedRange()
        if range.length > 0, let storage = textView.textStorage {
            let cur = (storage.attribute(.underlineStyle, at: range.location, effectiveRange: nil) as? Int) ?? 0
            storage.beginEditing()
            if cur != 0 {
                storage.removeAttribute(.underlineStyle, range: range)
            } else {
                storage.addAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: range)
            }
            storage.endEditing()
            textView.didChangeText()
        } else {
            var attrs = textView.typingAttributes
            let cur = (attrs[.underlineStyle] as? Int) ?? 0
            if cur != 0 { attrs.removeValue(forKey: .underlineStyle) }
            else { attrs[.underlineStyle] = NSUnderlineStyle.single.rawValue }
            textView.typingAttributes = attrs
        }
        refreshState()
    }

    public func toggleHeading() {
        guard let textView, let storage = textView.textStorage else { return }
        let ns = storage.string as NSString
        let sel = textView.selectedRange()
        if ns.length == 0 {
            var attrs = textView.typingAttributes
            let font = (attrs[.font] as? NSFont) ?? JournalRichEditor.bodyFont
            attrs[.font] = font.pointSize >= 17 ? JournalRichEditor.bodyFont : JournalRichEditor.headingFont
            textView.typingAttributes = attrs
            refreshState()
            return
        }
        let para = ns.paragraphRange(for: sel)
        let loc = min(para.location, max(0, storage.length - 1))
        let font = (storage.attribute(.font, at: loc, effectiveRange: nil) as? NSFont) ?? JournalRichEditor.bodyFont
        let currentlyHeading = font.pointSize >= 17
        storage.beginEditing()
        storage.addAttribute(.font, value: currentlyHeading ? JournalRichEditor.bodyFont : JournalRichEditor.headingFont, range: para)
        storage.endEditing()
        textView.didChangeText()
        refreshState()
    }

    public func toggleBullets() {
        guard let textView, let storage = textView.textStorage else { return }
        let ns = storage.string as NSString
        let sel = textView.selectedRange()
        if ns.length == 0 {
            textView.insertText("• ", replacementRange: sel)
            refreshState()
            return
        }
        let para = ns.paragraphRange(for: sel)
        let lines = ns.substring(with: para).components(separatedBy: "\n")
        let nonEmpty = lines.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        let allBulleted = !nonEmpty.isEmpty && nonEmpty.allSatisfy { $0.trimmingCharacters(in: .whitespaces).hasPrefix("• ") }
        let updated = lines.map { line -> String in
            if line.trimmingCharacters(in: .whitespaces).isEmpty { return line }
            if allBulleted, let r = line.range(of: "• ") {
                var c = line; c.removeSubrange(r); return c
            }
            return allBulleted ? line : "• " + line
        }.joined(separator: "\n")

        storage.beginEditing()
        storage.replaceCharacters(in: para, with: updated)
        storage.addAttribute(.font, value: JournalRichEditor.bodyFont, range: NSRange(location: para.location, length: (updated as NSString).length))
        storage.endEditing()
        textView.didChangeText()
        refreshState()
    }

    public func appendTemplate(_ text: String) {
        guard let textView, let storage = textView.textStorage else { return }
        let prefix = storage.length > 0 && !storage.string.hasSuffix("\n") ? "\n\n" : ""
        let attr = NSAttributedString(string: prefix + text, attributes: [
            .font: JournalRichEditor.bodyFont,
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: JournalRichEditor.paragraphStyle
        ])
        storage.beginEditing()
        storage.append(attr)
        storage.endEditing()
        textView.didChangeText()
        refreshState()
    }

    private func toggleTrait(_ trait: NSFontDescriptor.SymbolicTraits) {
        guard let textView else { return }
        let range = textView.selectedRange()
        if range.length > 0, let storage = textView.textStorage {
            let f = (storage.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont) ?? JournalRichEditor.bodyFont
            var traits = f.fontDescriptor.symbolicTraits
            if traits.contains(trait) { traits.remove(trait) } else { traits.insert(trait) }
            if let nf = NSFont(descriptor: f.fontDescriptor.withSymbolicTraits(traits), size: f.pointSize) {
                storage.beginEditing()
                storage.addAttribute(.font, value: nf, range: range)
                storage.endEditing()
                textView.didChangeText()
            }
        } else {
            var attrs = textView.typingAttributes
            let f = (attrs[.font] as? NSFont) ?? JournalRichEditor.bodyFont
            var traits = f.fontDescriptor.symbolicTraits
            if traits.contains(trait) { traits.remove(trait) } else { traits.insert(trait) }
            if let nf = NSFont(descriptor: f.fontDescriptor.withSymbolicTraits(traits), size: f.pointSize) {
                attrs[.font] = nf
                textView.typingAttributes = attrs
            }
        }
    }

    fileprivate func refreshState() {
        guard let textView else { return }
        let sel = textView.selectedRange()
        let attrs: [NSAttributedString.Key: Any]
        if sel.length > 0, let storage = textView.textStorage, sel.location < storage.length {
            attrs = storage.attributes(at: sel.location, effectiveRange: nil)
        } else {
            attrs = textView.typingAttributes
        }
        let f = (attrs[.font] as? NSFont) ?? JournalRichEditor.bodyFont
        let traits = f.fontDescriptor.symbolicTraits
        isBold = traits.contains(.bold)
        isItalic = traits.contains(.italic)
        isUnderline = ((attrs[.underlineStyle] as? Int) ?? 0) != 0
        isHeading = f.pointSize >= 17
    }
}

struct JournalRichEditor: NSViewRepresentable {
    @Binding var attributed: NSAttributedString
    var controller: JournalRichTextController

    static let bodyFont = NSFont.systemFont(ofSize: 15, weight: .regular)
    static let headingFont = NSFont.systemFont(ofSize: 19, weight: .semibold)
    static let paragraphStyle: NSParagraphStyle = {
        let p = NSMutableParagraphStyle()
        p.lineSpacing = 5
        p.paragraphSpacing = 8
        return p
    }()

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        let tv = scroll.documentView as? NSTextView
        scroll.hasVerticalScroller = true
        scroll.borderType = .noBorder
        scroll.drawsBackground = false

        tv?.isRichText = true
        tv?.allowsUndo = true
        tv?.drawsBackground = false
        tv?.font = Self.bodyFont
        tv?.textColor = NSColor.labelColor
        tv?.textContainerInset = NSSize(width: 10, height: 12)
        tv?.typingAttributes = [
            .font: Self.bodyFont,
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: Self.paragraphStyle
        ]
        tv?.delegate = context.coordinator
        if attributed.length > 0 {
            tv?.textStorage?.setAttributedString(attributed)
        }
        controller.textView = tv
        return scroll
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let tv = scrollView.documentView as? NSTextView,
              let storage = tv.textStorage else { return }
        if storage.string != attributed.string {
            let sel = tv.selectedRange()
            storage.setAttributedString(attributed)
            tv.setSelectedRange(NSRange(location: min(sel.location, storage.length), length: 0))
        }
        controller.textView = tv
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: JournalRichEditor
        init(_ parent: JournalRichEditor) { self.parent = parent }

        func textDidChange(_ notification: Notification) {
            guard let tv = notification.object as? NSTextView, let s = tv.textStorage else { return }
            parent.attributed = NSAttributedString(attributedString: s)
            parent.controller.refreshState()
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            parent.controller.refreshState()
        }
    }
}

// MARK: - Journal Studio View

struct JournalStudioView: View {
    @EnvironmentObject private var state: AppState

    @State private var searchText = ""
    @State private var favoritesOnly = false
    @State private var selectedEmotionFilter: String?
    @State private var draft = JournalEntry()
    @State private var selectedID: UUID?
    @State private var richText = NSAttributedString(string: "")
    @State private var newTagText = ""
    @State private var isDirty = false
    @State private var promptIndex = 0
    @State private var showingDeleteConfirm = false
    @StateObject private var richController = JournalRichTextController()

    private static let suggestedTags = ["grounding", "body", "sleep", "trigger", "therapy", "gratitude", "boundary", "breathwork"]

    private var filteredEntries: [JournalEntry] {
        state.journalEntries.filter { entry in
            if favoritesOnly && !entry.isFavorite { return false }
            if let emo = selectedEmotionFilter, !entry.emotions.contains(emo) { return false }
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !q.isEmpty else { return true }
            return entry.title.lowercased().contains(q)
                || entry.plainText.lowercased().contains(q)
                || entry.tags.contains(where: { $0.lowercased().contains(q) })
                || entry.emotions.contains(where: { $0.lowercased().contains(q) })
        }
    }

    var body: some View {
        HSplitView {
            entriesSidebar
                .frame(minWidth: 265, idealWidth: 300, maxWidth: 360)
            editorCanvas
                .frame(minWidth: 520)
        }
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
            promptIndex = day % JournalPrompts.all.count
            if selectedID == nil {
                if let first = state.journalEntries.first {
                    select(first)
                } else {
                    startNewEntry()
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .stillpointNewJournalEntry)) { _ in
            commitIfDirty()
            startNewEntry()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("stillpoint.flushUnsavedEditors"))) { _ in
            commitIfDirty(silent: true)
        }
        .onDisappear {
            commitIfDirty(silent: true)
        }
        .task(id: richText.string + draft.title) {
            guard isDirty else { return }
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            guard !Task.isCancelled else { return }
            commitIfDirty(silent: true)
        }
    }

    // MARK: - Left Sidebar

    private var entriesSidebar: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Encrypted Journal")
                            .font(.headline)
                        Text("\(state.journalEntries.count) entries · AES-256-GCM")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        commitIfDirty()
                        startNewEntry()
                    } label: {
                        Label("New Entry", systemImage: "square.and.pencil")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }

                // Inline Search
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("Search entries, emotions, tags…", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.callout)
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(.quaternary))

                // Filter Pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        Button {
                            favoritesOnly = false
                            selectedEmotionFilter = nil
                        } label: {
                            Text("All")
                                .font(.caption2.weight(!favoritesOnly && selectedEmotionFilter == nil ? .semibold : .regular))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(!favoritesOnly && selectedEmotionFilter == nil ? Color.accentColor.opacity(0.22) : Color.secondary.opacity(0.08)))
                        }
                        .buttonStyle(.plain)

                        Button {
                            favoritesOnly.toggle()
                        } label: {
                            Label("Starred", systemImage: "star.fill")
                                .font(.caption2.weight(favoritesOnly ? .semibold : .regular))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(favoritesOnly ? Color.yellow.opacity(0.25) : Color.secondary.opacity(0.08)))
                        }
                        .buttonStyle(.plain)

                        ForEach(Array(Set(state.journalEntries.flatMap(\.emotions))).sorted().prefix(6), id: \.self) { emo in
                            let active = selectedEmotionFilter == emo
                            Button {
                                selectedEmotionFilter = active ? nil : emo
                            } label: {
                                Text(emo)
                                    .font(.caption2.weight(active ? .semibold : .regular))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(active ? Color.teal.opacity(0.22) : Color.secondary.opacity(0.08)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(12)
            .background(.bar)

            Divider()

            if filteredEntries.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "book.closed")
                        .font(.title2)
                        .foregroundStyle(.tertiary)
                    Text("No entries match")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 7) {
                        ForEach(filteredEntries) { entry in
                            let selected = entry.id == selectedID
                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    if entry.isFavorite {
                                        Image(systemName: "star.fill")
                                            .font(.caption2)
                                            .foregroundStyle(.yellow)
                                    }
                                    Text(entry.displayTitle)
                                        .font(.subheadline.weight(.semibold))
                                        .lineLimit(1)
                                    Spacer()
                                    if let m = entry.mood {
                                        Text("\(m)/10")
                                            .font(.caption2.monospacedDigit().weight(.bold))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(moodScoreColor(m).opacity(0.18), in: Capsule())
                                            .foregroundStyle(moodScoreColor(m))
                                    }
                                }
                                if !entry.plainText.isEmpty {
                                    Text(entry.plainText.replacingOccurrences(of: "\n", with: " "))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                }
                                HStack(spacing: 6) {
                                    Text(entry.createdAt.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                    Text("· \(entry.wordCount)w")
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(.tertiary)
                                    Spacer()
                                    ForEach(entry.emotions.prefix(2), id: \.self) { emo in
                                        Text(emo)
                                            .font(.caption2)
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 1)
                                            .background(Color.teal.opacity(0.14), in: Capsule())
                                            .foregroundStyle(.teal)
                                    }
                                }
                            }
                            .padding(10)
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
                                commitIfDirty()
                                select(entry)
                            }
                            .contextMenu {
                                Button(entry.isFavorite ? "Unstar" : "Star") {
                                    var copy = entry; copy.isFavorite.toggle()
                                    state.upsertJournal(copy)
                                    if selectedID == copy.id { draft.isFavorite = copy.isFavorite }
                                }
                                Button("Delete", role: .destructive) {
                                    state.deleteJournal(entry.id)
                                    if selectedID == entry.id { startNewEntry() }
                                }
                            }
                        }
                    }
                    .padding(10)
                }
            }
        }
    }

    // MARK: - Right Editor Canvas

    private var editorCanvas: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack(spacing: 12) {
                Label(draft.createdAt.formatted(.dateTime.weekday(.wide).day().month(.wide).year().hour().minute()), systemImage: "calendar")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    draft.isFavorite.toggle()
                    isDirty = true
                } label: {
                    Image(systemName: draft.isFavorite ? "star.fill" : "star")
                        .foregroundStyle(draft.isFavorite ? .yellow : .secondary)
                }
                .buttonStyle(.borderless)
                .help("Star this entry")

                Button {
                    save()
                    state.generateJournalReflection(for: draft) { reflection in
                        draft.reflection = reflection
                        state.upsertJournal(draft)
                    }
                } label: {
                    if state.isReflectingJournal {
                        ProgressView().controlSize(.mini)
                    } else {
                        Label("Reflect with Library AI", systemImage: "sparkles")
                            .font(.caption.weight(.medium))
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(richText.string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || state.isReflectingJournal)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 10)
            .background(.bar)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // Reflection prompt card
                    let prompt = JournalPrompts.all[promptIndex % JournalPrompts.all.count]
                    HStack(spacing: 12) {
                        Image(systemName: "sparkles")
                            .foregroundStyle(Color.accentColor)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("DAILY REFLECTION PROMPT")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(Color.accentColor)
                            Text(prompt)
                                .font(.callout.weight(.medium))
                        }
                        Spacer()
                        Button("Use prompt") {
                            draft.promptUsed = prompt
                            richController.appendTemplate("\(prompt)\n• ")
                            isDirty = true
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Button {
                            promptIndex = (promptIndex + 1) % JournalPrompts.all.count
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                        .buttonStyle(.borderless)
                    }
                    .padding(12)
                    .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.accentColor.opacity(0.25)))

                    // Metadata card: Title, Mood 1-10, Emotion chips, Tag chips
                    VStack(alignment: .leading, spacing: 12) {
                        TextField("Entry title…", text: $draft.title)
                            .textFieldStyle(.plain)
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .onChange(of: draft.title) { _, _ in isDirty = true }

                        Divider()

                        // Mood 1-10 + Emotions
                        HStack(spacing: 14) {
                            Text("Mood:")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            ForEach(1...10, id: \.self) { score in
                                let active = draft.mood == score
                                Button {
                                    draft.mood = active ? nil : score
                                    isDirty = true
                                } label: {
                                    Text("\(score)")
                                        .font(.caption.monospacedDigit().weight(active ? .bold : .medium))
                                        .frame(width: 24, height: 24)
                                        .background(
                                            Circle()
                                                .fill(active ? moodScoreColor(score).opacity(0.28) : Color.secondary.opacity(0.08))
                                        )
                                        .overlay(
                                            Circle()
                                                .strokeBorder(active ? moodScoreColor(score) : .clear, lineWidth: 1.5)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                            Spacer()
                        }

                        // Emotion chips
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                Text("Emotions:")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                ForEach(EmotionCatalog.emotions, id: \.self) { emo in
                                    let selected = draft.emotions.contains(emo)
                                    Button {
                                        if selected { draft.emotions.removeAll { $0 == emo } }
                                        else { draft.emotions.append(emo) }
                                        isDirty = true
                                    } label: {
                                        Text(emo)
                                            .font(.caption.weight(selected ? .semibold : .regular))
                                            .padding(.horizontal, 9)
                                            .padding(.vertical, 4)
                                            .background(Capsule().fill(selected ? Color.teal.opacity(0.22) : Color.secondary.opacity(0.08)))
                                            .foregroundStyle(selected ? .teal : .primary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Divider()

                        // Tags
                        HStack(spacing: 6) {
                            Image(systemName: "tag.fill")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            ForEach(draft.tags, id: \.self) { tag in
                                HStack(spacing: 3) {
                                    Text("#\(tag)").font(.caption.weight(.medium))
                                    Button {
                                        draft.tags.removeAll { $0 == tag }
                                        isDirty = true
                                    } label: {
                                        Image(systemName: "xmark.circle.fill").font(.caption2)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.accentColor.opacity(0.14), in: Capsule())
                                .foregroundStyle(Color.accentColor)
                            }

                            TextField("Add tag…", text: $newTagText)
                                .textFieldStyle(.plain)
                                .font(.caption)
                                .frame(width: 90)
                                .onSubmit(commitTypedTag)

                            Spacer()
                            ForEach(Self.suggestedTags.filter { !draft.tags.contains($0) }.prefix(4), id: \.self) { sug in
                                Button("+ \(sug)") {
                                    draft.tags.append(sug)
                                    isDirty = true
                                }
                                .buttonStyle(.plain)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(16)
                    .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.quaternary))

                    // Rich text canvas
                    VStack(spacing: 0) {
                        HStack(spacing: 6) {
                            formatBtn("textformat.size", active: richController.isHeading) { richController.toggleHeading() }
                            Divider().frame(height: 16)
                            formatBtn("bold", active: richController.isBold) { richController.toggleBold() }
                            formatBtn("italic", active: richController.isItalic) { richController.toggleItalic() }
                            formatBtn("underline", active: richController.isUnderline) { richController.toggleUnderline() }
                            Divider().frame(height: 16)
                            formatBtn("list.bullet", active: richController.isBulleted) { richController.toggleBullets() }
                            Spacer()
                            let wc = richText.string.split { $0.isWhitespace || $0.isNewline }.count
                            Text("\(wc) words")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.background.secondary)

                        Divider()

                        ZStack(alignment: .topLeading) {
                            JournalRichEditor(attributed: $richText, controller: richController)
                                .frame(minHeight: 310)
                                .onChange(of: richText) { _, _ in isDirty = true }

                            if richText.string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Text("Write freely about what happened, what you noticed in your body, and what you want to remember…")
                                    .font(.system(size: 15))
                                    .foregroundStyle(.tertiary)
                                    .padding(14)
                                    .allowsHitTesting(false)
                            }
                        }
                        .background(Color(nsColor: .textBackgroundColor))
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.quaternary))

                    if let reflection = draft.reflection, !reflection.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Label("Stillpoint Companion Reflection", systemImage: "sparkles")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Color.accentColor)
                                Spacer()
                            }
                            Text(.init(reflection))
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                        .padding(14)
                        .background(Color.teal.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.teal.opacity(0.25)))
                    }
                }
                .padding(22)
            }

            Divider()

            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(isDirty ? Color.orange : Color.green)
                        .frame(width: 7, height: 7)
                    Text(isDirty ? "Unsaved changes" : "Encrypted in Vault (\(draft.updatedAt.formatted(date: .omitted, time: .shortened)))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if state.journalEntries.contains(where: { $0.id == draft.id }) {
                    Button(role: .destructive) {
                        showingDeleteConfirm = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                    .buttonStyle(.bordered)
                }
                Button {
                    save()
                } label: {
                    Label("Save Entry", systemImage: "checkmark.circle.fill")
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut("s", modifiers: [.command])
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
            .background(.bar)
        }
        .confirmationDialog("Delete this journal entry?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                state.deleteJournal(draft.id)
                if let first = state.journalEntries.first { select(first) } else { startNewEntry() }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func formatBtn(_ symbol: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: active ? .bold : .regular))
                .frame(width: 28, height: 24)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(active ? Color.accentColor.opacity(0.22) : .clear))
                .foregroundStyle(active ? Color.accentColor : .primary)
        }
        .buttonStyle(.plain)
    }

    private func select(_ entry: JournalEntry) {
        draft = entry
        selectedID = entry.id
        if !entry.rtf.isEmpty,
           let attr = try? NSAttributedString(data: entry.rtf, options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil) {
            richText = attr
        } else {
            richText = NSAttributedString(string: entry.plainText, attributes: [
                .font: JournalRichEditor.bodyFont,
                .foregroundColor: NSColor.labelColor,
                .paragraphStyle: JournalRichEditor.paragraphStyle
            ])
        }
        DispatchQueue.main.async { self.isDirty = false }
    }

    private func startNewEntry() {
        draft = JournalEntry()
        selectedID = draft.id
        richText = NSAttributedString(string: "")
        newTagText = ""
        DispatchQueue.main.async { self.isDirty = false }
    }

    private func commitTypedTag() {
        let t = newTagText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !t.isEmpty && !draft.tags.contains(t) {
            draft.tags.append(t)
        }
        newTagText = ""
        isDirty = true
    }

    private func commitIfDirty(silent: Bool = false) {
        guard isDirty else { return }
        if !draft.title.trimmingCharacters(in: .whitespaces).isEmpty || !richText.string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            save(silent: silent)
        }
    }

    private func save(silent: Bool = false) {
        commitTypedTag()
        draft.plainText = richText.string
        draft.rtf = (try? richText.data(from: NSRange(location: 0, length: richText.length), documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])) ?? Data()
        state.upsertJournal(draft)
        selectedID = draft.id
        isDirty = false
        if !silent {
            state.statusBanner = "Journal entry encrypted and saved"
        }
    }
}
