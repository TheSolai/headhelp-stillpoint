import Foundation
import FoundationModels

public struct AIResponse: Sendable {
    public var text: String
    public var provider: String
    public var citations: [Citation]
    public var safetyFlag: RiskLevel
    public var suggestedExerciseID: String?
    public var followUpQuestions: [String]
    public var toolInvocations: [ChatToolInvocation]
    public var promptTokens: Int
    public var completionTokens: Int
}

public protocol LanguageProvider: Sendable {
    var name: String { get }
    var isAvailable: Bool { get }
    var unavailableReason: String? { get }
    func generate(
        systemPrompt: String,
        userPrompt: String,
        maxTokens: Int,
        onPartial: (@Sendable (String) -> Void)?
    ) async throws -> (text: String, promptTokens: Int, completionTokens: Int)
}

// MARK: - Apple Intelligence On-Device FoundationModels Provider

public struct AppleIntelligenceProvider: LanguageProvider {
    public let name = "Apple Intelligence (on-device)"

    public init() {}

    public var isAvailable: Bool {
        if case .available = SystemLanguageModel.default.availability { return true }
        return false
    }

    public var unavailableReason: String? {
        switch SystemLanguageModel.default.availability {
        case .available: return nil
        case .unavailable(let reason): return "Apple Intelligence unavailable (\(reason))"
        @unknown default: return "Apple Intelligence unavailable"
        }
    }

    public func generate(
        systemPrompt: String,
        userPrompt: String,
        maxTokens: Int,
        onPartial: (@Sendable (String) -> Void)?
    ) async throws -> (text: String, promptTokens: Int, completionTokens: Int) {
        let model = SystemLanguageModel(useCase: .general, guardrails: .permissiveContentTransformations)
        let session = LanguageModelSession(model: model, instructions: systemPrompt)
        let options = GenerationOptions(temperature: 0.45, maximumResponseTokens: maxTokens)
        let stream = session.streamResponse(to: userPrompt, options: options)
        var latest = ""
        for try await snapshot in stream {
            latest = snapshot.content
            onPartial?(latest)
        }
        let pTok = max(1, (systemPrompt.count + userPrompt.count) / 4)
        let cTok = max(1, latest.count / 4)
        return (latest.trimmingCharacters(in: .whitespacesAndNewlines), pTok, cTok)
    }
}

// MARK: - MiniMax Optional Cloud Provider (Keychain-backed)

public enum MiniMaxError: Error, LocalizedError {
    case missingAPIKey
    case consentRequired
    case badStatus(Int, String)
    case emptyResponse

    public var errorDescription: String? {
        switch self {
        case .missingAPIKey: return "No MiniMax API key is stored in the macOS Keychain."
        case .consentRequired: return "Cloud processing requires explicit opt-in consent in Settings."
        case .badStatus(let code, let body): return "MiniMax API HTTP \(code): \(body.prefix(200))"
        case .emptyResponse: return "MiniMax API returned an empty response."
        }
    }
}

public struct MiniMaxProvider: LanguageProvider {
    public static let providerKey = "minimax"
    public let apiKey: String
    public let model: String
    public let baseURL: String

    public var name: String { "MiniMax (\(model))" }
    public var isAvailable: Bool { !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    public var unavailableReason: String? { isAvailable ? nil : "No MiniMax API key configured" }

    public init(apiKey: String, model: String = "MiniMax-M3.1-Flash", baseURL: String = "https://api.minimax.io/v1") {
        self.apiKey = apiKey
        self.model = model
        self.baseURL = baseURL
    }

    struct ChatRequest: Encodable {
        struct Msg: Encodable { let role: String; let content: String }
        let model: String
        let messages: [Msg]
        let temperature: Double
        let max_tokens: Int
    }

    struct ChatResponse: Decodable {
        struct Choice: Decodable {
            struct Msg: Decodable { let content: String? }
            let message: Msg
        }
        struct Usage: Decodable {
            let prompt_tokens: Int?
            let completion_tokens: Int?
        }
        let choices: [Choice]?
        let usage: Usage?
    }

    public func generate(
        systemPrompt: String,
        userPrompt: String,
        maxTokens: Int,
        onPartial: (@Sendable (String) -> Void)?
    ) async throws -> (text: String, promptTokens: Int, completionTokens: Int) {
        guard isAvailable else { throw MiniMaxError.missingAPIKey }
        let cleanBase = baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
        guard let url = URL(string: "\(cleanBase)/chat/completions") else {
            throw MiniMaxError.badStatus(0, "Invalid base URL")
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 45
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let payload = ChatRequest(
            model: model,
            messages: [
                .init(role: "system", content: systemPrompt),
                .init(role: "user", content: userPrompt)
            ],
            temperature: 0.4,
            max_tokens: maxTokens
        )
        req.httpBody = try JSONEncoder().encode(payload)

        let (data, resp) = try await URLSession.shared.data(for: req)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw MiniMaxError.badStatus(code, body)
        }
        let decoded = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let text = decoded.choices?.first?.message.content?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else {
            throw MiniMaxError.emptyResponse
        }
        onPartial?(text)
        let pTok = decoded.usage?.prompt_tokens ?? max(1, (systemPrompt.count + userPrompt.count) / 4)
        let cTok = decoded.usage?.completion_tokens ?? max(1, text.count / 4)
        return (text, pTok, cTok)
    }
}

// MARK: - Therapeutic Companion Orchestrator (RAG + Context Window Management + Offline Synthesis)

public actor TherapeuticCompanion {
    private let knowledgeBase: KnowledgeBase
    private let keyStore: APIKeyStore

    public init(knowledgeBase: KnowledgeBase, keyStore: APIKeyStore) {
        self.knowledgeBase = knowledgeBase
        self.keyStore = keyStore
    }

    public func respond(
        userMessage: String,
        conversation: inout ChatConversation,
        profile: UserProfile,
        recentMood: MoodCheckIn?,
        onPartial: (@Sendable (String) -> Void)? = nil
    ) async -> (response: AIResponse, usage: UsageRecord?) {
        // 1. Deterministic on-device safety check first
        let risk = CrisisDetector.assess(userMessage)
        let suggested = Curriculum.suggestExercise(for: userMessage, preferred: profile.preferredFrameworks)

        if risk.level >= .high {
            let crisisText = CrisisResources.safetyMessage(level: risk.level, region: profile.crisisRegion)
            onPartial?(crisisText)
            return (
                AIResponse(
                    text: crisisText,
                    provider: "On-device Safety Screen",
                    citations: [],
                    safetyFlag: risk.level,
                    suggestedExerciseID: "grounding-54321",
                    followUpQuestions: ["Can we do 5-4-3-2-1 grounding together right now?", "Help me review my personal coping plan"],
                    toolInvocations: [
                        ChatToolInvocation(
                            kind: .startBreathing,
                            title: "Extended-Exhale Breathing (4s / 6s)",
                            subtitle: "Slows autonomic arousal immediately",
                            parameters: ["pattern": "extendedExhale"]
                        )
                    ],
                    promptTokens: 0,
                    completionTokens: 0
                ),
                nil
            )
        }

        // 1b. Parse explicit slash commands (/breathe, /cbt, /checkin, /homework, /journal, /session, /compare, /search)
        let (cleanedMessage, explicitToolKind) = parseSlashCommand(userMessage)
        let effectiveMessage = cleanedMessage.isEmpty ? userMessage : cleanedMessage

        // 2. Context-aware query formulation (blend current question + recent user turn + recent assistant topic)
        let recentUserContext = conversation.messages
            .filter { $0.role == .user }
            .suffix(2)
            .map(\.text)
            .joined(separator: " ")
        let recentAssistantContext = conversation.messages
            .filter { $0.role == .assistant }
            .last
            .map { String($0.text.prefix(160)) } ?? ""
        let focusHint = conversation.focus?.title ?? ""
        let isActionQuery = userMessage.lowercased().range(of: #"\b(what can i do|how do i|exercise|practice|steps?|right now|try|help me)\b"#, options: .regularExpression) != nil
        let actionBoost = isActionQuery ? "exercise practice technique steps body breath grounding" : ""
        let retrievalQuery = [userMessage, actionBoost, focusHint, String(recentUserContext.prefix(160)), recentAssistantContext]
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        var searchOpts = SearchOptions(limit: explicitToolKind == .compareBooks ? 6 : 4)
        var scopedBookRecord: BookRecord? = nil
        if let scopedID = conversation.scopedBookID, explicitToolKind != .compareBooks {
            searchOpts.bookIDs = [scopedID]
            searchOpts.maxPerBook = 4
            scopedBookRecord = await knowledgeBase.book(scopedID)
        } else if !conversation.scopedBookIDs.isEmpty {
            searchOpts.bookIDs = conversation.scopedBookIDs
            searchOpts.maxPerBook = conversation.scopedBookIDs.count == 1 ? 4 : 2
            if conversation.scopedBookIDs.count == 1, let singleID = conversation.scopedBookIDs.first {
                scopedBookRecord = await knowledgeBase.book(singleID)
            }
        } else if explicitToolKind == .compareBooks {
            searchOpts.maxPerBook = 1
            searchOpts.diversity = 0.65
        }
        let passages = (try? await knowledgeBase.search(retrievalQuery, options: searchOpts)) ?? []
        let rawCitations = passages.map { $0.citation(excerptWords: 55) }

        // 3. Rolling conversation memory compaction for long threads
        compactHistoryIfNeeded(&conversation)

        // 4. Build system instructions and context-window-managed prompt
        let systemPrompt = buildSystemPrompt(profile: profile, focus: conversation.focus, scopedBook: scopedBookRecord)
        let userPrompt = buildUserPrompt(
            question: userMessage,
            conversation: conversation,
            passages: passages,
            profile: profile,
            recentMood: recentMood,
            scopedBook: scopedBookRecord
        )
        let maxTokens = max(250, profile.responseLength.wordTarget * 2)

        // 5. Execute according to selected AI mode with graceful offline fallback
        var rawAnswer: String?
        var providerLabel = "Local Knowledge Base Synthesis"
        var usageRecord: UsageRecord?

        switch profile.aiMode {
        case .minimax:
            if profile.minimaxConsentGiven,
               let key = (try? keyStore.load(MiniMaxProvider.providerKey)) ?? nil,
               !key.isEmpty {
                let provider = MiniMaxProvider(apiKey: key, model: profile.minimaxModel, baseURL: profile.minimaxBaseURL)
                do {
                    let res = try await provider.generate(
                        systemPrompt: systemPrompt,
                        userPrompt: userPrompt,
                        maxTokens: maxTokens,
                        onPartial: onPartial
                    )
                    rawAnswer = res.text
                    providerLabel = provider.name
                    if profile.usageTrackingEnabled {
                        usageRecord = UsageRecord(
                            provider: "MiniMax",
                            model: profile.minimaxModel,
                            promptTokens: res.promptTokens,
                            completionTokens: res.completionTokens,
                            success: true,
                            feature: "chat"
                        )
                    }
                } catch {
                    if profile.usageTrackingEnabled {
                        usageRecord = UsageRecord(provider: "MiniMax", model: profile.minimaxModel, promptTokens: 0, completionTokens: 0, success: false, feature: "chat")
                    }
                    // Graceful degradation to on-device Apple Intelligence
                }
            }
            if rawAnswer == nil {
                let apple = AppleIntelligenceProvider()
                if apple.isAvailable,
                   let res = try? await apple.generate(systemPrompt: systemPrompt, userPrompt: userPrompt, maxTokens: maxTokens, onPartial: onPartial) {
                    rawAnswer = res.text
                    providerLabel = apple.name + " (offline fallback)"
                }
            }

        case .onDevice:
            let apple = AppleIntelligenceProvider()
            if apple.isAvailable {
                if let res = try? await apple.generate(
                    systemPrompt: systemPrompt,
                    userPrompt: userPrompt,
                    maxTokens: maxTokens,
                    onPartial: onPartial
                ), !res.text.isEmpty {
                    rawAnswer = res.text
                    providerLabel = apple.name
                    if profile.usageTrackingEnabled {
                        usageRecord = UsageRecord(
                            provider: "Apple Intelligence",
                            model: "SystemLanguageModel.default",
                            promptTokens: res.promptTokens,
                            completionTokens: res.completionTokens,
                            success: true,
                            feature: "chat"
                        )
                    }
                }
            }

        case .offlineRetrieval:
            break
        }

        // 6. Deterministic library synthesis fallback (always works 100% offline even if guardrail/LLM refuses)
        var finalAnswer = rawAnswer ?? synthesizeFromPassages(
            question: userMessage,
            passages: passages,
            exercise: suggested,
            focus: conversation.focus
        )

        // Normalize inline citations so [1]..[K] match the displayed citation cards in sequential order
        let (normalizedText, orderedCitations) = normalizeInlineCitations(text: finalAnswer, available: rawCitations)
        finalAnswer = normalizedText

        if risk.level == .elevated {
            let note = CrisisResources.safetyMessage(level: .elevated, region: profile.crisisRegion)
            finalAnswer += "\n\n---\n" + note
        }

        let followUps = buildFollowUpSuggestions(
            question: effectiveMessage,
            passages: passages,
            scopedBook: scopedBookRecord,
            exercise: suggested
        )

        let tools = buildToolInvocations(
            userMessage: effectiveMessage,
            explicitKind: explicitToolKind,
            passages: passages,
            suggestedExercise: suggested,
            scopedBook: scopedBookRecord
        )

        onPartial?(finalAnswer)
        return (
            AIResponse(
                text: finalAnswer,
                provider: providerLabel,
                citations: orderedCitations,
                safetyFlag: risk.level,
                suggestedExerciseID: suggested?.id,
                followUpQuestions: followUps,
                toolInvocations: tools,
                promptTokens: usageRecord?.promptTokens ?? 0,
                completionTokens: usageRecord?.completionTokens ?? 0
            ),
            usageRecord
        )
    }

    /// Generates an on-device gentle reflection for a journal entry, citing relevant books.
    public func reflectOnJournal(entry: JournalEntry, profile: UserProfile) async -> String {
        let query = "\(entry.title) \(entry.emotions.joined(separator: " ")) \(entry.tags.joined(separator: " ")) \(entry.plainText.prefix(300))"
        let passages = (try? await knowledgeBase.search(query, options: SearchOptions(limit: 3))) ?? []
        let apple = AppleIntelligenceProvider()
        let excerptBlock = passages.enumerated().map { idx, p in
            "[\(idx + 1)] \(p.book.title) (\(p.book.author)): \(p.chunk.text.prefix(260))"
        }.joined(separator: "\n")

        if apple.isAvailable && profile.aiMode != .offlineRetrieval {
            let sys = "You are a warm, trauma-informed reflection companion. Offer a brief 3-sentence reflection validating the writer's feelings, noting one pattern or somatic/CBT observation, and citing one relevant book insight with [1] or [2]."
            let usr = """
            Journal entry (\(entry.displayTitle)):
            \(entry.plainText.prefix(900))

            Emotions: \(entry.emotions.joined(separator: ", "))
            Library passages:
            \(excerptBlock)
            """
            if let res = try? await apple.generate(systemPrompt: sys, userPrompt: usr, maxTokens: 220, onPartial: nil),
               !res.text.isEmpty {
                return res.text
            }
        }

        if let first = passages.first {
            return "Thank you for putting this into words. In *\(first.book.title)* (\(first.book.author)), a connected passage notes: \"\(first.citation(excerptWords: 38).excerpt)\" Take a slow breath and notice how your body feels after writing."
        }
        return "Thank you for putting this on the page. Notice any shift in your shoulders, jaw, or breathing after writing this down."
    }

    /// Generates clinical, anti-sycophantic, library-grounded feedback and reflection on a specific therapeutic writing prompt response.
    public func reflectOnWritingPrompt(
        templateTitle: String,
        promptTitle: String,
        promptText: String,
        userResponse: String,
        profile: UserProfile
    ) async -> (feedback: String, citations: [Citation]) {
        let query = "\(templateTitle) \(promptTitle) \(String(userResponse.prefix(320)))"
        let passages = (try? await knowledgeBase.search(query, options: SearchOptions(limit: 3))) ?? []
        let citations = passages.map { $0.citation(excerptWords: 45) }
        let excerptBlock = passages.enumerated().map { idx, p in
            "[\(idx + 1)] \(p.book.title) (\(p.book.author)): \(String(p.chunk.text.prefix(280)))"
        }.joined(separator: "\n")

        let sys = """
        You are Stillpoint Guide, a single-persona therapeutic writing coach.
        \(profile.clinicalStance.systemInstructionDirective)
        Provide a concise 3-part reflection on the user's therapeutic writing response:
        1. **Emotional & Somatic Validation**: Acknowledge the emotion or courage in what they wrote without sycophancy.
        2. **Clinical Insight & Socratic Question**: Connect their writing to a relevant book passage [1] or [2] and offer one thoughtful question to deepen perspective or examine a stuck point.
        3. **Next Step / Grounding**: One brief somatic check-in before moving to the next prompt.
        """
        let usr = """
        Writing Protocol: \(templateTitle)
        Prompt (\(promptTitle)): \(promptText)

        User's Written Response:
        \(String(userResponse.prefix(1_400)))

        Relevant Book Passages:
        \(excerptBlock)
        """

        if profile.aiMode == .minimax,
           profile.minimaxConsentGiven,
           let key = (try? keyStore.load(MiniMaxProvider.providerKey)) ?? nil,
           !key.isEmpty {
            let mm = MiniMaxProvider(apiKey: key, model: profile.minimaxModel, baseURL: profile.minimaxBaseURL)
            if let res = try? await mm.generate(systemPrompt: sys, userPrompt: usr, maxTokens: 320, onPartial: nil),
               !res.text.isEmpty {
                let (norm, ord) = normalizeInlineCitations(text: res.text, available: citations)
                return (norm, ord)
            }
        }

        if profile.aiMode != .offlineRetrieval {
            let apple = AppleIntelligenceProvider()
            if apple.isAvailable,
               let res = try? await apple.generate(systemPrompt: sys, userPrompt: usr, maxTokens: 300, onPartial: nil),
               !res.text.isEmpty {
                let (norm, ord) = normalizeInlineCitations(text: res.text, available: citations)
                return (norm, ord)
            }
        }

        if let first = passages.first {
            let fallback = """
            **Emotional & Somatic Acknowledgment**: Putting "\(promptTitle)" into words helps move raw emotional memory into structured narrative.

            **Connected Library Insight [1]**: In *\(first.book.title)* (\(first.book.author)), a relevant passage notes: *"\(first.citation(excerptWords: 40).excerpt)"*

            **Socratic Reflection**: As you re-read what you wrote above, which sentence feels most true in your body right now, and is there any rigid 'always/never' belief worth softening?
            """
            return (fallback, Array(citations.prefix(2)))
        }

        return (
            "**Reflection**: You've put important words on the page for *\(promptTitle)*. Pause for one slow breath (4s inhale, 6s exhale) and notice which sentence carries the most meaning for you today.",
            []
        )
    }

    // MARK: - AI Creative Writing Co-Authoring Assistant & 5-Dimension Evaluator

    public func assistCreativeWriting(
        piece: CreativeWritingPiece,
        action: CreativeWritingAIAction,
        profile: UserProfile
    ) async -> CreativeAssistanceNote {
        let query = "\(piece.form.title) \(piece.title) \(String(piece.content.prefix(300)))"
        let passages = (try? await knowledgeBase.search(query, options: SearchOptions(limit: 3))) ?? []
        let citations = passages.map { $0.citation(excerptWords: 45) }
        let excerptBlock = passages.enumerated().map { idx, p in
            "[\(idx + 1)] \(p.book.title) (\(p.book.author)): \(String(p.chunk.text.prefix(260)))"
        }.joined(separator: "\n")

        let sys = """
        You are Stillpoint Guide operating as a trauma-informed Literary & Therapeutic Creative Writing Coach.
        \(profile.clinicalStance.systemInstructionDirective)
        Form: \(piece.form.title) (\(piece.form.clinicalMechanism))
        Task: \(action.promptInstruction)
        Honor the writer's voice, preserve emotional safety and aesthetic distance, and cite relevant library passages [1] or [2] where helpful.
        """
        let usr = """
        Title: \(piece.title)
        Creative Form: \(piece.form.title)
        Seed Prompt: \(piece.seedPrompt)

        Current Creative Draft (\(piece.wordCount) words):
        \(String(piece.content.prefix(1_600)))

        Author Notes: \(piece.authorNotes)

        Connected Library Passages:
        \(excerptBlock)
        """

        if profile.aiMode == .minimax,
           profile.minimaxConsentGiven,
           let key = (try? keyStore.load(MiniMaxProvider.providerKey)) ?? nil,
           !key.isEmpty {
            let mm = MiniMaxProvider(apiKey: key, model: profile.minimaxModel, baseURL: profile.minimaxBaseURL)
            if let res = try? await mm.generate(systemPrompt: sys, userPrompt: usr, maxTokens: 380, onPartial: nil),
               !res.text.isEmpty {
                let (norm, ord) = normalizeInlineCitations(text: res.text, available: citations)
                return CreativeAssistanceNote(action: action, responseMarkdown: norm, citations: ord)
            }
        }

        if profile.aiMode != .offlineRetrieval {
            let apple = AppleIntelligenceProvider()
            if apple.isAvailable,
               let res = try? await apple.generate(systemPrompt: sys, userPrompt: usr, maxTokens: 350, onPartial: nil),
               !res.text.isEmpty {
                let (norm, ord) = normalizeInlineCitations(text: res.text, available: citations)
                return CreativeAssistanceNote(action: action, responseMarkdown: norm, citations: ord)
            }
        }

        // Deterministic offline creative writing coach fallback
        let firstCitText = passages.first.map { "In *\($0.book.title)* (\($0.book.author)) [1], a connected passage notes: *\"\($0.citation(excerptWords: 38).excerpt)\"*" } ?? ""
        let snippet = String(piece.content.trimmingCharacters(in: .whitespacesAndNewlines).suffix(180))
        let offlineBody: String = {
            switch action {
            case .sensoryDeepening:
                return """
                ### Sensory & Somatic Deepening Ideas
                1. **Temperature & Texture**: Anchor your opening image in a tactile sensation (the coolness of glass, the weight of a coat, the warmth of breath in the throat).
                2. **Acoustic Space**: Name one subtle background sound (wind against a windowpane, a distant train, a quiet exhale) to deepen the scene's container.
                3. **Interoceptive Echo**: Notice where the emotion of *"\(snippet.prefix(60))…"* sits in the speaker's chest, hands, or shoulders.
                \(firstCitText.isEmpty ? "" : "\n" + firstCitText)
                """
            case .metaphorAlchemy:
                return """
                ### Metaphor & Symbolic Alchemy
                1. **The Architectural Threshold**: Frame the transition in your piece as a doorway, latch, or bridge between two climates.
                2. **The Protective Vessel**: Cast any defensive or vigilant feeling as an old lantern, shield, or sentinel that kept watch during a storm.
                3. **Natural Cycle**: Pair the emotional shift with a seasonal or tidal movement (thawing ice, low tide revealing stone).
                \(firstCitText.isEmpty ? "" : "\n" + firstCitText)
                """
            case .aestheticDistancing:
                return """
                ### Third-Person Aesthetic Distance Variation
                To explore this material with greater safety and perspective, try shifting *"I"* into a third-person figure:
                - **Protagonist Frame**: *"The traveler stood at the edge of the room, noticing how long they had been holding the latch closed…"*
                - **Why It Helps**: Externalizing the scene lets you step into the role of compassionate author rather than overwhelmed witness.
                \(firstCitText.isEmpty ? "" : "\n" + firstCitText)
                """
            case .poeticCraftAndCadence:
                return """
                ### Poetic Lineation & Cadence Suggestions
                - **Breath-Paced Line Breaks**: Try breaking your longest sentence into two shorter lines so the line break acts as a natural 6-second exhale.
                - **Refrain Anchor**: Repeat a 4–6 word grounding phrase at the start and end of your piece to create a ceremonial container (Mazza's Symbolic stage).
                \(firstCitText.isEmpty ? "" : "\n" + firstCitText)
                """
            case .empoweringAgencyTwist:
                return """
                ### Narrative Re-Authoring & Agency Possibilities
                1. **Setting Down the Burden**: Let the speaker or protagonist consciously choose to set down one inherited rule or weight.
                2. **Summoning an Ally**: Introduce a wise witness, older self, or protective element into the scene.
                3. **Claiming the Threshold**: End with an active verb of choice (*"I opened," "She stepped," "We named"*).
                \(firstCitText.isEmpty ? "" : "\n" + firstCitText)
                """
            case .unstickContinuation:
                return """
                ### Creative Continuation Seed & Prompts
                > *"And in the quiet that followed, something small shifted — not all at once, like a wall falling, but softly, like frost loosening from a windowpane at dawn…"*
                - **Question 1**: What object in the scene does the speaker notice for the very first time?
                - **Question 2**: If the silence could speak one honest, kind sentence right here, what would it say?
                \(firstCitText.isEmpty ? "" : "\n" + firstCitText)
                """
            }
        }()
        return CreativeAssistanceNote(action: action, responseMarkdown: offlineBody, citations: Array(citations.prefix(2)))
    }

    public func evaluateCreativeWriting(
        piece: CreativeWritingPiece,
        profile: UserProfile
    ) async -> CreativeWritingEvaluation {
        let query = "\(piece.form.title) \(piece.title) \(String(piece.content.prefix(320)))"
        let passages = (try? await knowledgeBase.search(query, options: SearchOptions(limit: 3))) ?? []
        let citations = passages.map { $0.citation(excerptWords: 45) }
        let baseEval = CreativeWritingEvaluator.evaluateDeterministically(
            piece: piece,
            citations: Array(citations.prefix(2)),
            provider: "On-Device LIWC-22 + Literary Rubric Engine"
        )

        let excerptBlock = passages.enumerated().map { idx, p in
            "[\(idx + 1)] \(p.book.title) (\(p.book.author)): \(String(p.chunk.text.prefix(260)))"
        }.joined(separator: "\n")

        let sys = """
        You are Stillpoint Guide evaluating a piece of therapeutic creative writing.
        \(profile.clinicalStance.systemInstructionDirective)
        Provide a concise, encouraging, non-sycophantic 3-part qualitative evaluation:
        1. **Literary Craft & Symbolic Container**: Comment on imagery, metaphor, aesthetic distance, or rhythm.
        2. **Emotional & Cognitive Integration**: Note how the piece moves from staging (\(baseEval.stagingScore)%) through tension (\(baseEval.tensionScore)%) to agency/resolution (\(baseEval.resolutionScore)%), citing [1] or [2].
        3. **One Craft & Healing Revision Invitation**: A concrete suggestion to deepen either sensory grounding, metaphor, or protagonist agency.
        """
        let usr = """
        Title: \(piece.title) (\(piece.form.title))
        Pre-computed Rubric Scores (1–5):
        \(baseEval.dimensions.map { "• \($0.dimension): \($0.score)/5.0" }.joined(separator: "\n"))
        Aesthetic Distance Index: \(Int(baseEval.aestheticDistanceRatio * 100))% · Sensory Density: \(String(format: "%.1f%%", baseEval.sensoryDensityPercent))

        Creative Text:
        \(String(piece.content.prefix(1_600)))

        Relevant Book Passages:
        \(excerptBlock)
        """

        if profile.aiMode == .minimax,
           profile.minimaxConsentGiven,
           let key = (try? keyStore.load(MiniMaxProvider.providerKey)) ?? nil,
           !key.isEmpty {
            let mm = MiniMaxProvider(apiKey: key, model: profile.minimaxModel, baseURL: profile.minimaxBaseURL)
            if let res = try? await mm.generate(systemPrompt: sys, userPrompt: usr, maxTokens: 380, onPartial: nil),
               !res.text.isEmpty {
                let (norm, ord) = normalizeInlineCitations(text: res.text, available: citations)
                return CreativeWritingEvaluator.evaluateDeterministically(
                    piece: piece,
                    qualitativeOverride: norm,
                    citations: ord,
                    provider: mm.name + " + LIWC-22 Rubric"
                )
            }
        }

        if profile.aiMode != .offlineRetrieval {
            let apple = AppleIntelligenceProvider()
            if apple.isAvailable,
               let res = try? await apple.generate(systemPrompt: sys, userPrompt: usr, maxTokens: 350, onPartial: nil),
               !res.text.isEmpty {
                let (norm, ord) = normalizeInlineCitations(text: res.text, available: citations)
                return CreativeWritingEvaluator.evaluateDeterministically(
                    piece: piece,
                    qualitativeOverride: norm,
                    citations: ord,
                    provider: apple.name + " + LIWC-22 Rubric"
                )
            }
        }

        return baseEval
    }

    // MARK: - AI Holistic Self-Discovery & Enneagram Portrait Synthesizer

    public func synthesizeSelfDiscoveryPortrait(
        results: [SelfDiscoveryResult],
        profile: UserProfile
    ) async -> (markdown: String, citations: [Citation]) {
        let keywords = results.map { "\($0.headlineResult) \($0.subheadlineBadge)" }.joined(separator: " ")
        let query = "personality enneagram jungian types self-awareness shadow integration somatic \(keywords)"
        let passages = (try? await knowledgeBase.search(query, options: SearchOptions(limit: 4))) ?? []
        let citations = passages.map { $0.citation(excerptWords: 45) }
        let excerptBlock = passages.enumerated().map { idx, p in
            "[\(idx + 1)] \(p.book.title) (\(p.book.author)): \(String(p.chunk.text.prefix(260)))"
        }.joined(separator: "\n")

        let sys = """
        You are Stillpoint Guide composing an integrative, compassionate Self-Discovery & Personality Portrait.
        \(profile.clinicalStance.systemInstructionDirective)
        Synthesize the user's completed assessments (Enneagram, Jungian Type, Big Five, 4F Survival Response, Attachment, Elemental Balance) into:
        1. **Core Strengths & Gifts**: How their personality and motivational architecture serve them.
        2. **Nervous-System & Stress Signature**: How their Enneagram stress arrow, 4F pattern, and somatic triad interact under pressure, citing [1] or [2].
        3. **Tailored Integration Path**: 2 concrete daily practices from Stillpoint's courses, writing studio, and 22-book library.
        """
        let resultsSummary = results.map { "• \($0.assessmentTitle): \($0.headlineResult) (\($0.subheadlineBadge))" }.joined(separator: "\n")
        let usr = """
        Completed Self-Discovery Assessments:
        \(resultsSummary)

        Relevant Library Passages:
        \(excerptBlock)
        """

        if profile.aiMode == .minimax,
           profile.minimaxConsentGiven,
           let key = (try? keyStore.load(MiniMaxProvider.providerKey)) ?? nil,
           !key.isEmpty {
            let mm = MiniMaxProvider(apiKey: key, model: profile.minimaxModel, baseURL: profile.minimaxBaseURL)
            if let res = try? await mm.generate(systemPrompt: sys, userPrompt: usr, maxTokens: 420, onPartial: nil),
               !res.text.isEmpty {
                let (norm, ord) = normalizeInlineCitations(text: res.text, available: citations)
                return (norm, ord)
            }
        }

        if profile.aiMode != .offlineRetrieval {
            let apple = AppleIntelligenceProvider()
            if apple.isAvailable,
               let res = try? await apple.generate(systemPrompt: sys, userPrompt: usr, maxTokens: 380, onPartial: nil),
               !res.text.isEmpty {
                let (norm, ord) = normalizeInlineCitations(text: res.text, available: citations)
                return (norm, ord)
            }
        }

        var fallbackLines: [String] = [
            "### Integrative Stillpoint Self-Discovery Portrait",
            "Based on your completed assessments (\(results.map(\.headlineResult).joined(separator: " · "))):",
            "",
            "1. **Your Core Architecture**: Your profile blends \(results.first?.headlineResult ?? "reflective depth") with \(results.dropFirst().first?.headlineResult ?? "adaptive resilience"). Remember the core therapeutic principle of typology: *You are not a rigid box — your personality pattern is the intelligent toolkit you built to navigate the world.*",
            "2. **Integration & Nervous-System Balance**: When stress rises, pause and notice your body's earliest triad signal (jaw/belly tension, chest constriction, or mental over-scanning) before your automatic stress arrow takes over."
        ]
        if let first = passages.first {
            fallbackLines.append("3. **Connected Library Wisdom [1]**: In *\(first.book.title)* (\(first.book.author)): *\"\(first.citation(excerptWords: 42).excerpt)\"*")
        }
        return (fallbackLines.joined(separator: "\n\n"), Array(citations.prefix(3)))
    }

    /// Generates a context-aware explanation for an individual paragraph, selected passage, or entire chapter
    /// within a specific book, maintaining surrounding context from the chapter and cross-referencing other chunks in the book.
    public func explainBookContent(
        book: BookRecord,
        chapterTitle: String,
        targetChunkIndex: Int?,
        selectedText: String?,
        scope: ExplanationScope,
        surroundingChunks: [BookChunk],
        profile: UserProfile,
        onPartial: (@Sendable (String) -> Void)? = nil
    ) async -> BookExplanationResult {
        let targetText: String = {
            if let sel = selectedText?.trimmingCharacters(in: .whitespacesAndNewlines), !sel.isEmpty {
                return sel
            }
            if scope == .chapter {
                return surroundingChunks.prefix(6).map(\.text).joined(separator: "\n\n")
            }
            if let idx = targetChunkIndex, let c = surroundingChunks.first(where: { $0.index == idx }) {
                return c.text
            }
            return surroundingChunks.first?.text ?? ""
        }()

        let neighborText = surroundingChunks
            .map { "[Chunk \($0.index + 1)\($0.pageLabel.map { ", p. \($0)" } ?? "")]: \($0.text)" }
            .joined(separator: "\n\n")

        var searchOpts = SearchOptions(limit: 4)
        searchOpts.bookIDs = [book.id]
        searchOpts.maxPerBook = 4
        let query = "\(chapterTitle) \(String(targetText.prefix(280)))"
        let relatedPassages = (try? await knowledgeBase.search(query, options: searchOpts)) ?? []
        let citations = relatedPassages.map { $0.citation(excerptWords: 55) }

        let systemPrompt = """
        You are Stillpoint's literary and therapeutic reading guide for "\(book.title)" by \(book.author).
        Explain the requested \(scope == .chapter ? "chapter" : "passage") clearly, compassionately, and accurately using the surrounding book context.
        Structure your response with:
        1. **Core Meaning**: Plain-language explanation of what the author is conveying in context.
        2. **Clinical / Therapeutic Significance**: How this connects to nervous-system regulation, CBT, somatic awareness, or trauma recovery.
        3. **Practical Takeaway**: One gentle reflection or exercise the reader can try while reading.
        """

        let userPrompt = """
        Book: \(book.title) — \(book.author)
        Chapter / Section: \(chapterTitle)
        Scope: \(scope.title)

        Target passage to explain:
        "\(String(targetText.prefix(1_400)))"

        Surrounding context from this chapter:
        \(String(neighborText.prefix(2_200)))

        Provide a clear, structured explanation grounded in the book's context.
        """

        var generatedText: String?
        var providerLabel = "On-Device Contextual Synthesis"

        if profile.aiMode == .minimax,
           profile.minimaxConsentGiven,
           let key = (try? keyStore.load(MiniMaxProvider.providerKey)) ?? nil,
           !key.isEmpty {
            let mm = MiniMaxProvider(apiKey: key, model: profile.minimaxModel, baseURL: profile.minimaxBaseURL)
            if let res = try? await mm.generate(systemPrompt: systemPrompt, userPrompt: userPrompt, maxTokens: 450, onPartial: onPartial),
               !res.text.isEmpty {
                generatedText = res.text
                providerLabel = mm.name
            }
        }

        if generatedText == nil && profile.aiMode != .offlineRetrieval {
            let apple = AppleIntelligenceProvider()
            if apple.isAvailable,
               let res = try? await apple.generate(systemPrompt: systemPrompt, userPrompt: userPrompt, maxTokens: 420, onPartial: onPartial),
               !res.text.isEmpty {
                generatedText = res.text
                providerLabel = apple.name
            }
        }

        let takeaways = extractKeyPoints(from: targetText, surrounding: surroundingChunks)
        let suggestedEx = Curriculum.suggestExercise(for: targetText, preferred: profile.preferredFrameworks)
        let practiceText = suggestedEx.map { "\($0.title) (\($0.minutes) min) — \($0.summary)" }
            ?? "Pause for one slow breath (inhale 4s, exhale 6s) and notice which sentence in this passage resonates most in your body."

        let markdown: String = generatedText ?? buildOfflineExplanation(
            book: book,
            chapterTitle: chapterTitle,
            scope: scope,
            targetText: targetText,
            surroundingChunks: surroundingChunks,
            related: relatedPassages,
            practiceText: practiceText
        )

        onPartial?(markdown)
        return BookExplanationResult(
            bookID: book.id,
            chapterTitle: chapterTitle,
            chunkIndex: targetChunkIndex,
            scope: scope,
            targetExcerpt: String(targetText.prefix(240)),
            explanationMarkdown: markdown,
            keyTakeaways: takeaways,
            therapeuticPractice: practiceText,
            relatedCitations: citations,
            provider: providerLabel
        )
    }

    private func extractKeyPoints(from target: String, surrounding: [BookChunk]) -> [String] {
        let combined = target + " " + surrounding.prefix(2).map(\.text).joined(separator: " ")
        let rawSentences = combined
            .components(separatedBy: CharacterSet(charactersIn: ".!?"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.count >= 45 && $0.count <= 220 }
        var seen = Set<String>()
        var points: [String] = []
        for s in rawSentences {
            let key = s.lowercased()
            if !seen.contains(key) {
                seen.insert(key)
                points.append(s + ".")
            }
            if points.count >= 3 { break }
        }
        return points.isEmpty ? ["Focuses on building awareness and regulation at a manageable pace."] : points
    }

    private func buildOfflineExplanation(
        book: BookRecord,
        chapterTitle: String,
        scope: ExplanationScope,
        targetText: String,
        surroundingChunks: [BookChunk],
        related: [RetrievedPassage],
        practiceText: String
    ) -> String {
        let excerpt = String(targetText.prefix(260)) + (targetText.count > 260 ? "…" : "")
        let beforeChunk = surroundingChunks.first
        let afterChunk = surroundingChunks.count > 1 ? surroundingChunks.last : nil

        var lines: [String] = [
            "### \(scope.title) — *\(book.title)*",
            "**Section**: \(chapterTitle) · **Author**: \(book.author)",
            "",
            "**Core Meaning in Context**:",
            "> \"\(excerpt)\"",
        ]
        if let b = beforeChunk, b.text != targetText {
            lines.append("\n- **Surrounding Context**: Earlier in *\(chapterTitle)*, \(book.author.isEmpty ? "the author" : book.author) frames this with: \"\(String(b.text.prefix(170)))…\"")
        }
        if let a = afterChunk, a.text != targetText, a.index != beforeChunk?.index {
            lines.append("- **Where It Leads**: The chapter continues by developing: \"\(String(a.text.prefix(170)))…\"")
        }
        if !related.isEmpty {
            lines.append("\n**Connected Passages Elsewhere in This Book**:")
            for (i, r) in related.prefix(2).enumerated() {
                let loc = r.chunk.location.isEmpty ? "Passage \(r.chunk.index + 1)" : r.chunk.location
                lines.append("- **[\(i + 1)] \(loc)**: \"\(r.citation(excerptWords: 36).excerpt)\"")
            }
        }
        lines.append("\n**Therapeutic Application**:\n\(practiceText)")
        return lines.joined(separator: "\n")
    }

    // MARK: - Helpers

    private func compactHistoryIfNeeded(_ conversation: inout ChatConversation) {
        let keepRecent = 6
        guard conversation.messages.count - conversation.summarizedThroughIndex > keepRecent + 2 else { return }
        let upper = conversation.messages.count - keepRecent
        let slice = conversation.messages[conversation.summarizedThroughIndex..<upper]
        let bullets = slice.filter { $0.role == .user }.map { "• User shared: \(String($0.text.prefix(110)))" }
        if !bullets.isEmpty {
            let addition = bullets.joined(separator: "\n")
            conversation.memorySummary = (conversation.memorySummary.isEmpty ? addition : conversation.memorySummary + "\n" + addition)
            if conversation.memorySummary.count > 900 {
                conversation.memorySummary = String(conversation.memorySummary.suffix(900))
            }
        }
        conversation.summarizedThroughIndex = upper
    }

    private func buildSystemPrompt(profile: UserProfile, focus: TherapeuticFramework?, scopedBook: BookRecord?) -> String {
        let mod = focus?.title ?? "evidence-based CBT, somatic therapy, mindfulness, and trauma-informed stabilization"
        let bookRole: String = {
            if let b = scopedBook {
                return "You are the dedicated Book Guide for \"\(b.title)\" by \(b.author.isEmpty ? "the author" : b.author). Answer directly from this book's chapters and practices."
            }
            return "You are Stillpoint, a direct, grounded, trauma-informed mental health practice companion running natively on macOS."
        }()
        let personalityLine = profile.personalityContextSummary.map {
            "User's Self-Discovery Profile (adapt metaphors & pacing gently to fit): \($0)\n"
        } ?? ""
        return """
        \(bookRole)
        \(profile.clinicalStance.systemInstructionDirective)
        \(personalityLine)Ground your guidance in \(mod) and in the numbered excerpts [1]..[4] provided.
        Rules for clear, high-value responses:
        - NEVER start with filler cliches like "Thank you for sharing this" or "I hear you". Answer the user's question directly in the first sentence.
        - Avoid sycophancy: validate feelings warmly, but gently question cognitive distortions or self-blame using evidence from the books.
        - When the user asks "what can I do now?" or asks for help with a symptom, give 2 or 3 concrete, numbered steps they can do right now, citing the book passage [1], [2] that supports each step.
        - Use clean markdown formatting (short paragraphs or numbered steps with **bold** lead-ins) so it is easy to scan in a narrow or wide pane.
        - Target roughly \(profile.responseLength.wordTarget) words. Do not diagnose or replace clinical care.
        """
    }

    private func buildUserPrompt(
        question: String,
        conversation: ChatConversation,
        passages: [RetrievedPassage],
        profile: UserProfile,
        recentMood: MoodCheckIn?,
        scopedBook: BookRecord?
    ) -> String {
        var sections: [String] = []

        if let b = scopedBook {
            sections.append("Active Book in Reader: \"\(b.title)\" by \(b.author).")
        }
        if (!profile.aiMode.isCloud || profile.cloudShareProfileContext), let mood = recentMood {
            sections.append("Recent check-in: mood \(mood.mood)/10, distress \(mood.distress)/10, emotions: \(mood.emotions.joined(separator: ", ")).")
        }
        if !conversation.memorySummary.isEmpty {
            sections.append("Earlier conversation context:\n\(conversation.memorySummary)")
        }
        let recentTurns = conversation.messages.suffix(4)
        if !recentTurns.isEmpty {
            let transcript = recentTurns.map { "\($0.role == .user ? "User" : "Guide"): \(String($0.text.prefix(260)))" }.joined(separator: "\n")
            sections.append("Recent turns:\n\(transcript)")
        }
        if !passages.isEmpty {
            let sourceBlock = passages.enumerated().map { i, p in
                let loc = p.chunk.location.isEmpty ? "" : " (\(p.chunk.location))"
                return "[\(i + 1)] \(p.book.title) — \(p.book.author)\(loc):\n\(String(p.chunk.text.prefix(520)))"
            }.joined(separator: "\n\n")
            sections.append("Numbered book passages to cite from:\n\(sourceBlock)")
        }
        sections.append("User's question:\n\(question)\n\nAnswer directly without filler greetings, cite the numbered passages [1]..[\(max(1, passages.count))] you use, and give actionable steps.")
        return sections.joined(separator: "\n\n")
    }

    /// Ensures inline bracket citations `[n]` are sequentially numbered `[1]..[k]` and match the returned `Citation` array.
    private func normalizeInlineCitations(text: String, available: [Citation]) -> (String, [Citation]) {
        guard !available.isEmpty else { return (text, []) }
        guard let regex = try? NSRegularExpression(pattern: #"\[(\d+)\]"#) else {
            return (text, Array(available.prefix(3)))
        }
        let ns = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
        if matches.isEmpty {
            return (text, Array(available.prefix(3)))
        }

        var oldToNew: [Int: Int] = [:]
        var ordered: [Citation] = []
        for m in matches {
            if let num = Int(ns.substring(with: m.range(at: 1))),
               num >= 1 && num <= available.count {
                if oldToNew[num] == nil {
                    ordered.append(available[num - 1])
                    oldToNew[num] = ordered.count
                }
            }
        }
        if ordered.isEmpty {
            return (text, Array(available.prefix(3)))
        }

        var result = text
        for m in matches.reversed() {
            if let num = Int(ns.substring(with: m.range(at: 1))),
               let mapped = oldToNew[num],
               let swiftRange = Range(m.range, in: result) {
                result.replaceSubrange(swiftRange, with: "[\(mapped)]")
            }
        }
        return (result, ordered)
    }

    private func buildFollowUpSuggestions(
        question: String,
        passages: [RetrievedPassage],
        scopedBook: BookRecord?,
        exercise: Exercise?
    ) -> [String] {
        var out: [String] = []
        if let first = passages.first, !first.chunk.section.isEmpty {
            let cleanSec = first.chunk.section.count > 36 ? String(first.chunk.section.prefix(36)) + "…" : first.chunk.section
            out.append("Walk me through an exercise from \(cleanSec)")
        }
        if let ex = exercise {
            out.append("How does \(ex.title) calm the nervous system?")
        }
        if scopedBook != nil {
            out.append("What is the single most practical takeaway in this chapter?")
        } else {
            out.append("Which workbook exercise fits how I'm feeling today?")
        }
        return Array(out.prefix(2))
    }

    /// Parses leading slash commands like `/breathe`, `/cbt`, `/checkin`, `/homework`, `/journal`, `/session`, `/compare`, `/search`.
    public func parseSlashCommand(_ input: String) -> (cleaned: String, tool: ChatToolKind?) {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("/") else { return (trimmed, nil) }
        let parts = trimmed.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
        guard let cmd = parts.first?.lowercased() else { return (trimmed, nil) }
        let rest = parts.count > 1 ? String(parts[1]).trimmingCharacters(in: .whitespaces) : ""

        for kind in ChatToolKind.allCases where kind.slashCommand == cmd {
            let fallbackQuery: String = {
                switch kind {
                case .startBreathing: return "Guide me through a breathing exercise to calm my nervous system."
                case .thoughtRecord: return "Help me examine an automatic thought with a CBT thought record."
                case .somaticCheckIn: return "Let's do a somatic mood and body sensation check-in."
                case .assignHomework: return "Suggest a daily therapeutic homework practice based on our conversation."
                case .saveJournalNote: return "Summarize the key insight from this exchange for my journal."
                case .startCourseModule: return "Which guided course module should I start right now?"
                case .compareBooks: return "Compare what different books in my library say about trauma recovery and nervous-system regulation."
                case .searchLibrary: return "Search my library for practical grounding and regulation exercises."
                case .expressiveWrite: return "Guide me into a Pennebaker expressive writing sprint to process what I'm feeling."
                case .partsDialogue: return "Help me unblend from an inner critic or protective part using IFS parts dialogue."
                }
            }()
            return (rest.isEmpty ? fallbackQuery : rest, kind)
        }
        return (trimmed, nil)
    }

    /// Automatically selects and configures interactive tool cards for the response based on user intent and slash commands.
    private func buildToolInvocations(
        userMessage: String,
        explicitKind: ChatToolKind?,
        passages: [RetrievedPassage],
        suggestedExercise: Exercise?,
        scopedBook: BookRecord?
    ) -> [ChatToolInvocation] {
        var tools: [ChatToolInvocation] = []
        let lower = userMessage.lowercased()

        // 1. Breathing pacer tool
        if explicitKind == .startBreathing || lower.range(of: #"\b(breath(e|ing|work)?|inhale|exhale|sigh|panic|heart racing|hyperventilat)\b"#, options: .regularExpression) != nil {
            let patternKey: String = {
                if lower.contains("box") { return "box" }
                if lower.contains("sigh") { return "physiologicalSigh" }
                if lower.contains("coherent") { return "coherent" }
                return "extendedExhale"
            }()
            tools.append(ChatToolInvocation(
                kind: .startBreathing,
                title: "Interactive Breathing Pacer",
                subtitle: "Practice paced breathing inline with visual inhale/exhale guidance",
                parameters: ["pattern": patternKey]
            ))
        }

        // 2. CBT Thought Record tool
        if explicitKind == .thoughtRecord || lower.range(of: #"\b(thought record|cbt|distortion|catastroph|self[- ]?critic|automatic thought|stuck point|always my fault|believe)\b"#, options: .regularExpression) != nil {
            tools.append(ChatToolInvocation(
                kind: .thoughtRecord,
                title: "Interactive CBT Thought Record",
                subtitle: "Examine the automatic thought, weigh evidence, and save a balanced alternative to your journal",
                parameters: ["seedThought": String(userMessage.prefix(120))]
            ))
        }

        // 3. Somatic & Mood Check-In tool
        if explicitKind == .somaticCheckIn || lower.range(of: #"\b(check[- ]?in|suds|rate my mood|distress level|how i feel in my body)\b"#, options: .regularExpression) != nil {
            tools.append(ChatToolInvocation(
                kind: .somaticCheckIn,
                title: "Inline Somatic & Mood Check-In",
                subtitle: "Log Mood (1–10), Distress SUDs (0–10), and body sensations directly from chat",
                parameters: [:]
            ))
        }

        // 4. Homework assignment builder tool
        if explicitKind == .assignHomework || lower.range(of: #"\b(homework|assign|daily practice|habit|between sessions|practice this week)\b"#, options: .regularExpression) != nil {
            let hwTitle = suggestedExercise.map { "Daily \($0.title)" }
                ?? (scopedBook.map { "Practice from \($0.title)" } ?? "Daily Somatic & Grounding Practice")
            let hwInstructions = suggestedExercise?.summary
                ?? (passages.first.map { "Apply insight from \($0.book.title): \($0.citation(excerptWords: 28).excerpt)" } ?? "Practice 5 minutes of mindful regulation daily.")
            tools.append(ChatToolInvocation(
                kind: .assignHomework,
                title: "Assign Practice: \(hwTitle)",
                subtitle: hwInstructions,
                parameters: [
                    "title": hwTitle,
                    "instructions": hwInstructions,
                    "framework": (suggestedExercise?.framework ?? .somatic).rawValue
                ]
            ))
        }

        // 5. Course module launcher tool
        if explicitKind == .startCourseModule || lower.range(of: #"\b(course|module|lesson|guided session|workbook session)\b"#, options: .regularExpression) != nil {
            let matchedCourse = Curriculum.courses.first { c in
                lower.contains(c.framework.shortTitle.lowercased()) || lower.contains(c.id)
            } ?? Curriculum.courses.first!
            if let mod = matchedCourse.modules.first {
                tools.append(ChatToolInvocation(
                    kind: .startCourseModule,
                    title: "Launch Session: \(mod.title)",
                    subtitle: "\(matchedCourse.title) · \(mod.minutes) min guided module",
                    parameters: ["courseID": matchedCourse.id, "moduleID": mod.id]
                ))
            }
        }

        // 6. Multi-book comparison tool
        if explicitKind == .compareBooks && passages.count >= 2 {
            let distinctBooks = Array(Set(passages.map { "\($0.book.title) (\($0.book.author))" })).prefix(4)
            tools.append(ChatToolInvocation(
                kind: .compareBooks,
                title: "Cross-Book Comparison (\(distinctBooks.count) books)",
                subtitle: distinctBooks.joined(separator: " · "),
                parameters: ["query": String(userMessage.prefix(120))]
            ))
        }

        // 6b. Expressive Writing Sprint tool (/write)
        if explicitKind == .expressiveWrite || lower.range(of: #"\b(expressive writing|pennebaker|write about|writing sprint|wet protocol)\b"#, options: .regularExpression) != nil {
            tools.append(ChatToolInvocation(
                kind: .expressiveWrite,
                title: "Pennebaker Expressive Writing Sprint",
                subtitle: "Write continuously without censoring, then save to your Encrypted Journal or open Writing Studio",
                parameters: ["prompt": "Write continuously for 5–20 minutes about your deepest thoughts and feelings right now."]
            ))
        }

        // 6c. IFS Parts & Inner-Critic Check-In tool (/parts)
        if explicitKind == .partsDialogue || lower.range(of: #"\b(inner critic|parts work|ifs|protector|exile|unblend|part of me)\b"#, options: .regularExpression) != nil {
            tools.append(ChatToolInvocation(
                kind: .partsDialogue,
                title: "IFS Parts & Inner-Critic Unblending Card",
                subtitle: "Name the active part, check how you feel toward it, and ask what it is trying to protect you from",
                parameters: [:]
            ))
        }

        // 7. If the user asked an action query ("what can I do now?") and no specific widget fired yet, attach a 1-click Homework + Breathing pacer tool
        if tools.isEmpty && lower.range(of: #"\b(what can i do|right now|help me settle|overwhelmed|anxious|stressed)\b"#, options: .regularExpression) != nil {
            tools.append(ChatToolInvocation(
                kind: .startBreathing,
                title: "Extended-Exhale Breathing (4s in / 6s out)",
                subtitle: "Tap to open the live breathing pacer right inside this message",
                parameters: ["pattern": "extendedExhale"]
            ))
        }

        return Array(tools.prefix(2))
    }

    private func synthesizeFromPassages(
        question: String,
        passages: [RetrievedPassage],
        exercise: Exercise?,
        focus: TherapeuticFramework?
    ) -> String {
        var lines: [String] = []
        if let f = focus {
            lines.append("Drawing on **\(f.title)** and your therapeutic library:")
        } else {
            lines.append("Here is what your foundational therapeutic library highlights for this:")
        }
        if passages.isEmpty {
            lines.append("\nNo specific book passages matched yet — import or enable books in the **Library** tab to see cited excerpts here.")
        } else {
            for (idx, p) in passages.prefix(3).enumerated() {
                let loc = p.chunk.location.isEmpty ? "" : " (*\(p.chunk.location)*)"
                let snippet = p.citation(excerptWords: 45).excerpt
                lines.append("\n- **\(p.book.title)** (\(p.book.author))\(loc) [\(idx + 1)]:\n  > \"\(snippet)\"")
            }
        }
        if let ex = exercise {
            lines.append("\n### A practice to try right now: \(ex.title) (\(ex.minutes) min)")
            lines.append(ex.summary)
            for (i, step) in ex.steps.prefix(5).enumerated() {
                lines.append("\(i + 1). \(step)")
            }
        }
        return lines.joined(separator: "\n")
    }
}

private extension AIMode {
    var isCloud: Bool { self == .minimax }
}
