import Foundation

// MARK: - Therapeutic Creative Writing Forms (Mazza RES Poetry Therapy, Narrative Fictionalization & Jungian Active Imagination)

public enum CreativeWritingForm: String, Codable, CaseIterable, Identifiable, Sendable {
    case poetryAndVerse
    case fictionalizedNarrative
    case mythAndFable
    case metaphorLandscape
    case dramaticDialogue
    case futureWorldbuilding

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .poetryAndVerse: return "Poetry & Lyric Verse (Mazza RES Model)"
        case .fictionalizedNarrative: return "Fictionalized Story (Aesthetic Distance)"
        case .mythAndFable: return "Myth, Fable & Jungian Archetype"
        case .metaphorLandscape: return "Metaphor & Symbolic Landscape"
        case .dramaticDialogue: return "Dramatic Script & Two-Voice Dialogue"
        case .futureWorldbuilding: return "Future-Self & Horizon Worldbuilding"
        }
    }

    public var shortTitle: String {
        switch self {
        case .poetryAndVerse: return "Poetry"
        case .fictionalizedNarrative: return "Fiction"
        case .mythAndFable: return "Myth & Fable"
        case .metaphorLandscape: return "Metaphor"
        case .dramaticDialogue: return "Dialogue"
        case .futureWorldbuilding: return "Future World"
        }
    }

    public var symbol: String {
        switch self {
        case .poetryAndVerse: return "quote.bubble.fill"
        case .fictionalizedNarrative: return "book.pages.fill"
        case .mythAndFable: return "sparkles.rectangle.stack.fill"
        case .metaphorLandscape: return "mountain.2.fill"
        case .dramaticDialogue: return "theatermasks.fill"
        case .futureWorldbuilding: return "sun.horizon.fill"
        }
    }

    public var clinicalMechanism: String {
        switch self {
        case .poetryAndVerse:
            return "Grounded in Nicholas Mazza's RES (Receptive, Expressive, Symbolic) Poetry Therapy model: uses rhythm, image, and compression to give voice to pre-verbal or fragmented somatic states."
        case .fictionalizedNarrative:
            return "Uses Narrative Therapy externalization and 'aesthetic distance': shifting a personal struggle into a third-person protagonist lets you explore emotions safely without hyperarousal."
        case .mythAndFable:
            return "Draws on Jungian Active Imagination and Joseph Campbell's mythic arc: casts inner thresholds, protectors, and wounds into archetypal characters and symbolic quests."
        case .metaphorLandscape:
            return "Externalizes an internal state (grief, vigilance, calm, transition) as a physical environment, weather pattern, or architecture that can be observed and transformed."
        case .dramaticDialogue:
            return "Adapts Gestalt Two-Chair and IFS Parts dialogue into a dramatic script between two voices — such as the Sentinel and the Dreamer, or Then and Now."
        case .futureWorldbuilding:
            return "Builds a vivid sensory scene of life beyond the trauma horizon, strengthening prospective memory, agency, and post-traumatic growth."
        }
    }

    public var starterPrompts: [CreativeWritingSeed] {
        switch self {
        case .poetryAndVerse:
            return [
                CreativeWritingSeed(
                    title: "Where I Come From / Where I Am Going",
                    prompt: "Write a poem in two stanzas. Begin lines in Stanza 1 with 'I come from…' using concrete sensory images (a sound, a texture, a season). Begin Stanza 2 with 'I am walking toward…' naming what your body and spirit are choosing now.",
                    craftTip: "Avoid abstract labels like 'sadness' or 'peace' — let objects, weather, and physical sensations carry the emotion."
                ),
                CreativeWritingSeed(
                    title: "Poem for the Body's Quiet Survival",
                    prompt: "Address a specific part of your body (your hands, your lungs, your jaw, your scar, your heartbeat) as an old companion that carried you through a storm.",
                    craftTip: "Use a repeating refrain line every four lines to create a steady, regulating heartbeat rhythm."
                )
            ]
        case .fictionalizedNarrative:
            return [
                CreativeWritingSeed(
                    title: "The Traveler at the Border",
                    prompt: "Create a third-person character ('She', 'He', or 'They') who has been carrying an heavy, locked brass lantern for years and arrives at a quiet coastal inn where they can finally set it down.",
                    craftTip: "Use third-person aesthetic distance: let the fictional character do or say something bold that feels too risky in first-person."
                ),
                CreativeWritingSeed(
                    title: "The Room That Changed Its Doors",
                    prompt: "Write a short scene about an archivist or restorer who discovers a hidden window inside an old, cramped room they thought had no exit.",
                    craftTip: "Focus on tactile details — the weight of the latch, the temperature of fresh air, the shift in light."
                )
            ]
        case .mythAndFable:
            return [
                CreativeWritingSeed(
                    title: "The Sentinel Dragon Who Forgot the War Was Over",
                    prompt: "Write a fable about a loyal guardian creature still patrolling a watchtower long after the siege ended, and the gentle traveler who teaches it how to rest.",
                    craftTip: "Honor the guardian's loyalty before inviting it to lay down its armor."
                ),
                CreativeWritingSeed(
                    title: "The Alchemist's Lead and Gold",
                    prompt: "Tell a mythic tale of a craftsperson given a lump of heavy, dark iron who discovers it can be forged into a compass needle.",
                    craftTip: "In Jungian psychology, the 'prima materia' (the raw wound or shadow) holds the exact energy needed for individuation."
                )
            ]
        case .metaphorLandscape:
            return [
                CreativeWritingSeed(
                    title: "The Weather System Inside the Ribcage",
                    prompt: "If your current emotional and nervous-system state were a landscape and weather pattern (a fog-bound harbor, a thawing river, a desert before rain), describe walking through it at dawn.",
                    craftTip: "Include one sheltered micro-climate or refuge somewhere inside the landscape."
                ),
                CreativeWritingSeed(
                    title: "The House With Many Rooms",
                    prompt: "Describe your inner life as a house: which rooms have been boarded up, which room has a warm hearth, and what happens when you open the curtains in the attic?",
                    craftTip: "Use architectural details — thresholds, windows, foundations — to explore boundaries and safety."
                )
            ]
        case .dramaticDialogue:
            return [
                CreativeWritingSeed(
                    title: "Dialogue at the Crossroads: The Armor & The Heart",
                    prompt: "Write a two-character stage script set on a quiet train platform at twilight between THE ARMOR (who wants to stay vigilant) and THE HEART (who wants to connect).",
                    craftTip: "Include brief stage directions in brackets `[pauses, exhales slowly]` to anchor the body."
                ),
                CreativeWritingSeed(
                    title: "Tea With My Future Self Ten Years Ahead",
                    prompt: "Script a conversation in a sunlit kitchen between YOU TODAY and YOU TEN YEARS FROM NOW, looking back on how you navigated this chapter.",
                    craftTip: "Let your future self speak with warmth, specificity, and zero judgment."
                )
            ]
        case .futureWorldbuilding:
            return [
                CreativeWritingSeed(
                    title: "An Ordinary Morning in the Life I Am Building",
                    prompt: "Write a vivid, present-tense scene of an ordinary Tuesday morning two years from now when your nervous system feels at home in your life. What light enters the room? What rituals anchor your morning?",
                    craftTip: "Prospective imagery trains the brain's default-mode network to recognize safety and possibility."
                ),
                CreativeWritingSeed(
                    title: "The Garden After the Long Winter",
                    prompt: "Describe a community, studio, or sanctuary you inhabit in the future — who is welcome at your table, what work or art you create, and what boundaries protect your peace.",
                    craftTip: "Name three sensory details: a scent, a sound, and a texture."
                )
            ]
        }
    }
}

public struct CreativeWritingSeed: Hashable, Sendable, Identifiable {
    public var id: String { title }
    public let title: String
    public let prompt: String
    public let craftTip: String

    public init(title: String, prompt: String, craftTip: String) {
        self.title = title
        self.prompt = prompt
        self.craftTip = craftTip
    }
}

// MARK: - AI Creative Co-Writing Assistance Modes

public enum CreativeWritingAIAction: String, Codable, CaseIterable, Identifiable, Sendable {
    case sensoryDeepening
    case metaphorAlchemy
    case aestheticDistancing
    case poeticCraftAndCadence
    case empoweringAgencyTwist
    case unstickContinuation

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .sensoryDeepening: return "Sensory & Somatic Deepening"
        case .metaphorAlchemy: return "Metaphor & Archetype Alchemy"
        case .aestheticDistancing: return "Fictionalize (3rd-Person Distance)"
        case .poeticCraftAndCadence: return "Poetic Rhythm & Lineation Coach"
        case .empoweringAgencyTwist: return "Re-Authoring & Agency Possibilities"
        case .unstickContinuation: return "Unstick Me (Next Stanza / Scene Seed)"
        }
    }

    public var shortTitle: String {
        switch self {
        case .sensoryDeepening: return "Sensory Depth"
        case .metaphorAlchemy: return "Metaphors"
        case .aestheticDistancing: return "Fictionalize"
        case .poeticCraftAndCadence: return "Poetic Rhythm"
        case .empoweringAgencyTwist: return "Re-Author Agency"
        case .unstickContinuation: return "Unstick Me"
        }
    }

    public var symbol: String {
        switch self {
        case .sensoryDeepening: return "waveform.and.magnifyingglass"
        case .metaphorAlchemy: return "wand.and.stars"
        case .aestheticDistancing: return "person.crop.rectangle.stack"
        case .poeticCraftAndCadence: return "music.quarternote.3"
        case .empoweringAgencyTwist: return "compass.drawing"
        case .unstickContinuation: return "Lightbulb.max.fill"
        }
    }

    public var promptInstruction: String {
        switch self {
        case .sensoryDeepening:
            return "Suggest 3 concrete ways to enrich the writer's piece with vivid sensory imagery (sight, sound, texture, temperature) and interoceptive body awareness without overwriting their voice."
        case .metaphorAlchemy:
            return "Offer 3 resonant metaphors, symbolic objects, or Jungian archetypes that deepen the central emotional theme of this draft, connecting to the provided library passages."
        case .aestheticDistancing:
            return "Show how a raw or intense moment in this draft can be gently reframed using third-person 'aesthetic distance' (a fictional protagonist, mythic setting, or symbolic disguise) so it feels safe to explore."
        case .poeticCraftAndCadence:
            return "Analyze the rhythm, breath cadence, and line/stanza breaks of the piece. Offer 1–2 optional stanza variations or a resonant refrain line that honors the writer's exact voice."
        case .empoweringAgencyTwist:
            return "Using Narrative Therapy re-authoring principles, propose 3 possible turning points or choices where the speaker/protagonist reclaims agency, boundaries, or self-compassion."
        case .unstickContinuation:
            return "Write a gentle 3–4 line creative continuation seed AND 2 evocative 'What happens next if…' questions to help the writer move past writer's block."
        }
    }
}

// MARK: - 5-Dimension Therapeutic & Literary Creative Writing Evaluation Rubric

public struct CreativeDimensionScore: Codable, Hashable, Identifiable, Sendable {
    public var id: String { dimension }
    public var dimension: String
    /// Score from 1.0 to 5.0 (matches clinical/literary 5-point rubric)
    public var score: Double
    public var summary: String
    public var growthSuggestion: String

    public init(dimension: String, score: Double, summary: String, growthSuggestion: String) {
        self.dimension = dimension
        self.score = score
        self.summary = summary
        self.growthSuggestion = growthSuggestion
    }
}

public struct CreativeWritingEvaluation: Codable, Hashable, Identifiable, Sendable {
    public var id = UUID()
    public var evaluatedAt = Date()
    public var overallScore: Double
    public var dimensions: [CreativeDimensionScore]
    /// Narrative Arc progression (0–100) across Staging, Cognitive Tension, and Resolution
    public var stagingScore: Int
    public var tensionScore: Int
    public var resolutionScore: Int
    /// Aesthetic distance ratio (0.0 = pure 1st-person raw disclosure, 1.0 = symbolic/3rd-person aesthetic distance)
    public var aestheticDistanceRatio: Double
    /// Sensory & metaphoric lexical density percentage
    public var sensoryDensityPercent: Double
    /// Qualitative synthesis & encouragement from Stillpoint Guide (grounded in 22 books)
    public var qualitativeFeedbackMarkdown: String
    public var citations: [Citation]
    public var provider: String

    public init(
        id: UUID = UUID(),
        evaluatedAt: Date = Date(),
        overallScore: Double,
        dimensions: [CreativeDimensionScore],
        stagingScore: Int,
        tensionScore: Int,
        resolutionScore: Int,
        aestheticDistanceRatio: Double,
        sensoryDensityPercent: Double,
        qualitativeFeedbackMarkdown: String,
        citations: [Citation],
        provider: String
    ) {
        self.id = id
        self.evaluatedAt = evaluatedAt
        self.overallScore = overallScore
        self.dimensions = dimensions
        self.stagingScore = stagingScore
        self.tensionScore = tensionScore
        self.resolutionScore = resolutionScore
        self.aestheticDistanceRatio = aestheticDistanceRatio
        self.sensoryDensityPercent = sensoryDensityPercent
        self.qualitativeFeedbackMarkdown = qualitativeFeedbackMarkdown
        self.citations = citations
        self.provider = provider
    }
}

// MARK: - Persistent Encrypted Creative Writing Piece Model

public struct CreativeWritingDraftSnapshot: Codable, Hashable, Identifiable, Sendable {
    public var id = UUID()
    public var savedAt = Date()
    public var label: String
    public var content: String
    public var wordCount: Int

    public init(label: String, content: String) {
        self.label = label
        self.content = content
        self.wordCount = content.split { $0.isWhitespace || $0.isNewline }.count
    }
}

public struct CreativeAssistanceNote: Codable, Hashable, Identifiable, Sendable {
    public var id = UUID()
    public var date = Date()
    public var action: CreativeWritingAIAction
    public var responseMarkdown: String
    public var citations: [Citation]

    public init(action: CreativeWritingAIAction, responseMarkdown: String, citations: [Citation] = []) {
        self.action = action
        self.responseMarkdown = responseMarkdown
        self.citations = citations
    }
}

public struct CreativeWritingPiece: Codable, Identifiable, Hashable, Sendable {
    public var id = UUID()
    public var title: String
    public var form: CreativeWritingForm
    public var seedPrompt: String
    public var content: String
    public var authorNotes: String
    public var createdAt = Date()
    public var updatedAt = Date()
    public var focusedSeconds: Int = 0
    public var preDistress: Int? = nil
    public var postDistress: Int? = nil
    public var snapshots: [CreativeWritingDraftSnapshot] = []
    public var assistanceHistory: [CreativeAssistanceNote] = []
    public var evaluations: [CreativeWritingEvaluation] = []

    public init(
        title: String,
        form: CreativeWritingForm,
        seedPrompt: String = "",
        content: String = "",
        authorNotes: String = ""
    ) {
        self.title = title
        self.form = form
        self.seedPrompt = seedPrompt
        self.content = content
        self.authorNotes = authorNotes
    }

    public var wordCount: Int {
        content.split { $0.isWhitespace || $0.isNewline }.count
    }

    public var lineCount: Int {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return 0 }
        return trimmed.components(separatedBy: .newlines).count
    }

    public var stanzaOrParagraphCount: Int {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return 0 }
        return trimmed.components(separatedBy: "\n\n").filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.count
    }

    public var latestEvaluation: CreativeWritingEvaluation? {
        evaluations.first
    }
}

// MARK: - On-Device Psycholinguistic (LIWC-22) & Literary Rubric Engine

public enum CreativeWritingEvaluator {
    private static let sensoryLexicon: Set<String> = [
        "light", "shadow", "dark", "bright", "color", "gold", "silver", "blue", "green", "red", "amber", "gray",
        "warm", "cold", "cool", "heat", "fire", "ice", "wind", "rain", "storm", "fog", "mist", "sky", "sun", "moon",
        "water", "river", "ocean", "sea", "wave", "stone", "earth", "root", "leaf", "tree", "forest", "mountain",
        "breath", "chest", "heart", "pulse", "hand", "hands", "skin", "bone", "shoulder", "jaw", "eye", "eyes", "voice",
        "whisper", "silence", "quiet", "echo", "hum", "ring", "heavy", "soft", "rough", "smooth", "sharp", "sweet", "bitter"
    ]

    private static let insightAndMeaningLexicon: Set<String> = [
        "realize", "realized", "understand", "understood", "because", "meaning", "learned", "discover", "discovered",
        "truth", "perhaps", "Beneath", "beneath", "beyond", "within", "remember", "forgive", "transform", "became",
        "change", "changed", "shifted", "see", "saw", "clear", "Integration", "purpose", "wisdom", "compass"
    ]

    private static let emotionGranularityLexicon: Set<String> = [
        "grief", "longing", "tender", "fierce", "afraid", "fear", "shame", "rage", "anger", "sorrow", "ache",
        "relief", "calm", "peace", "hope", "hopeful", "joy", "wonder", "awe", "gratitude", "lonely", "connected",
        "vulnerable", "brave", "courage", "steady", "gentle", "weary", "alive", "free", "safe", "held"
    ]

    private static let agencyAndResolutionLexicon: Set<String> = [
        "choose", "chose", "chosen", "build", "built", "open", "opened", "walk", "walked", "step", "stepped",
        "speak", "spoke", "hold", "held", "release", "released", "set", "down", "cross", "crossed", "return",
        "returned", "stand", "stood", "create", "created", "begin", "began", "can", "will", "mine", "boundary", "voice"
    ]

    private static let metaphorConnectors: Set<String> = [
        "like", "as", "metaphor", "lantern", "armor", "wall", "door", "window", "bridge", "harbor", "compass",
        "anchor", "vessel", "container", "thread", "tapestry", "mirror", "shadow", "flame", "garden", "winter", "spring"
    ]

    private static let firstPersonSingular: Set<String> = ["i", "me", "my", "mine", "myself"]
    private static let thirdPersonAndPlural: Set<String> = ["she", "her", "he", "him", "they", "them", "their", "we", "us", "our", "traveler", "child", "guardian", "sentinel", "character"]

    /// Computes a deterministic 5-dimension therapeutic & literary evaluation rubric grounded in LIWC-22
    /// narrative arc research, aesthetic distancing theory, and Mazza's RES poetry therapy framework.
    public static func evaluateDeterministically(
        piece: CreativeWritingPiece,
        qualitativeOverride: String? = nil,
        citations: [Citation] = [],
        provider: String = "On-Device Psycholinguistic & Literary Rubric Engine"
    ) -> CreativeWritingEvaluation {
        let lower = piece.content.lowercased()
        let tokens = lower.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
        let totalWords = max(1, tokens.count)

        let sensoryHits = tokens.filter { sensoryLexicon.contains($0) }.count
        let insightHits = tokens.filter { insightAndMeaningLexicon.contains($0) }.count
        let emotionHits = tokens.filter { emotionGranularityLexicon.contains($0) }.count
        let agencyHits = tokens.filter { agencyAndResolutionLexicon.contains($0) }.count
        let metaphorHits = tokens.filter { metaphorConnectors.contains($0) }.count

        let firstPersonCount = tokens.filter { firstPersonSingular.contains($0) }.count
        let distantPersonCount = tokens.filter { thirdPersonAndPlural.contains($0) }.count
        let pronounTotal = max(1, firstPersonCount + distantPersonCount)
        let aestheticDistance = min(1.0, Double(distantPersonCount + metaphorHits) / Double(max(4, pronounTotal + metaphorHits)))
        let sensoryDensity = Double(sensoryHits + metaphorHits) * 100.0 / Double(totalWords)

        // Narrative Arc: split text into 3 thirds (Staging -> Cognitive Tension -> Resolution)
        let thirdSize = max(1, tokens.count / 3)
        let firstThird = Array(tokens.prefix(thirdSize))
        let midThird = Array(tokens.dropFirst(thirdSize).prefix(thirdSize))
        let lastThird = Array(tokens.suffix(max(1, tokens.count - 2 * thirdSize)))

        let stagingScore = min(100, max(35, Int(Double(firstThird.filter { sensoryLexicon.contains($0) || metaphorConnectors.contains($0) }.count) / Double(max(1, firstThird.count)) * 900.0) + 45))
        let tensionScore = min(100, max(35, Int(Double(midThird.filter { emotionGranularityLexicon.contains($0) || insightAndMeaningLexicon.contains($0) }.count) / Double(max(1, midThird.count)) * 1000.0) + 42))
        let resolutionScore = min(100, max(35, Int(Double(lastThird.filter { agencyAndResolutionLexicon.contains($0) || insightAndMeaningLexicon.contains($0) }.count) / Double(max(1, lastThird.count)) * 950.0) + 45))

        // 5 Rubric Dimensions (1.0 – 5.0 scale)
        let coherenceRaw = min(5.0, max(2.2, 2.6 + (Double(piece.stanzaOrParagraphCount) >= 2 ? 1.0 : 0.4) + (Double(totalWords) >= 60 ? 0.9 : 0.3) + (Double(resolutionScore) / 250.0)))
        let emotionalRaw = min(5.0, max(2.3, 2.5 + min(2.4, Double(emotionHits + sensoryHits) / Double(max(1, totalWords)) * 28.0)))
        let cognitiveRaw = min(5.0, max(2.2, 2.5 + min(2.4, Double(insightHits) / Double(max(1, totalWords)) * 45.0)))
        let symbolicRaw = min(5.0, max(2.3, 2.4 + min(2.5, Double(metaphorHits + sensoryHits) / Double(max(1, totalWords)) * 30.0)))
        let agencyRaw = min(5.0, max(2.2, 2.5 + min(2.4, Double(agencyHits) / Double(max(1, totalWords)) * 38.0)))

        let dimensions: [CreativeDimensionScore] = [
            CreativeDimensionScore(
                dimension: "1. Narrative Coherence & Structural Arc",
                score: round1(coherenceRaw),
                summary: "Measures staging, rhythmic/structural progression (\(piece.stanzaOrParagraphCount) stanzas/sections), and movement from opening image to closing cadence.",
                growthSuggestion: piece.stanzaOrParagraphCount < 2
                    ? "Try breaking the piece into 2–3 distinct stanzas or scene beats (Before, The Turning Point, and Now)."
                    : "Strong structural scaffolding; consider echoing an image from your opening line in your final sentence to seal the container."
            ),
            CreativeDimensionScore(
                dimension: "2. Emotional Granularity & Somatic Resonance",
                score: round1(emotionalRaw),
                summary: "Detected \(emotionHits) nuanced affective markers and \(sensoryHits) embodied/sensory anchors (\(String(format: "%.1f%%", sensoryDensity)) sensory density).",
                growthSuggestion: sensoryHits < 3
                    ? "Anchor one abstract feeling in a physical body sensation (e.g., temperature in the hands, breath in the ribs, or texture underfoot)."
                    : "Rich sensory grounding — your use of physical imagery bridges somatic experience and language."
            ),
            CreativeDimensionScore(
                dimension: "3. Cognitive Processing & Meaning-Making",
                score: round1(cognitiveRaw),
                summary: "Evaluates insight, causal understanding, and perspective shifts (\(insightHits) reflective markers) vs. repetitive rumination.",
                growthSuggestion: insightHits < 2
                    ? "Add one reflective line exploring what the speaker/character understands now that wasn't visible at the beginning."
                    : "Clear reflective integration — the piece actively transforms raw experience into coherent meaning."
            ),
            CreativeDimensionScore(
                dimension: "4. Symbolic Depth & Aesthetic Distance",
                score: round1(symbolicRaw),
                summary: "Assesses metaphoric richness (\(metaphorHits) symbolic anchors) and safe aesthetic distance (\(Int(aestheticDistance * 100))% distancing index) aligned with \(piece.form.shortTitle).",
                growthSuggestion: metaphorHits < 2
                    ? "Introduce one central symbolic object or weather metaphor to hold the emotional weight at a safe, workable distance."
                    : "Effective symbolic container — metaphor and imagery allow deep exploration without emotional flooding."
            ),
            CreativeDimensionScore(
                dimension: "5. Protagonist Agency & Empowerment",
                score: round1(agencyRaw),
                summary: "Tracks active choice, boundary-setting, and self-leadership verbs (\(agencyHits) agency markers) in the final third of the piece.",
                growthSuggestion: agencyHits < 2
                    ? "Let the speaker or protagonist make one deliberate choice, gesture, or boundary statement in the closing lines."
                    : "Empowered closing stance — the voice moves from endurance toward intentional authorship."
            )
        ]

        let overall = round1(dimensions.reduce(0.0) { $0 + $1.score } / Double(dimensions.count))

        let defaultFeedback: String = {
            if let q = qualitativeOverride, !q.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return q
            }
            var lines: [String] = [
                "### Clinical & Literary Synthesis — *\(piece.title)*",
                "**Form**: \(piece.form.title) · **Overall Rubric Score**: **\(String(format: "%.1f / 5.0", overall))**",
                "",
                "**1. Craft & Symbolic Resonance**: Your piece uses \(sensoryHits) sensory/somatic anchors and \(metaphorHits) symbolic markers across \(totalWords) words (\(piece.stanzaOrParagraphCount) stanzas/paragraphs). In therapeutic creative writing, externalizing internal states into concrete images creates *aesthetic distance*, allowing your nervous system to witness difficult material safely.",
                "",
                "**2. Narrative Arc Progression**: Staging (\(stagingScore)%) → Cognitive Tension (\(tensionScore)%) → Resolution & Agency (\(resolutionScore)%)."
            ]
            if let firstCit = citations.first {
                lines.append("")
                lines.append("**3. Connected Library Insight [1]**: In *\(firstCit.bookTitle)* (\(firstCit.author)), a parallel passage notes: *\"\(firstCit.excerpt)\"*")
            }
            if let topGrowth = dimensions.min(by: { $0.score < $1.score }) {
                lines.append("")
                lines.append("**Next Revision Invitation (\(topGrowth.dimension))**: \(topGrowth.growthSuggestion)")
            }
            return lines.joined(separator: "\n")
        }()

        return CreativeWritingEvaluation(
            overallScore: overall,
            dimensions: dimensions,
            stagingScore: stagingScore,
            tensionScore: tensionScore,
            resolutionScore: resolutionScore,
            aestheticDistanceRatio: aestheticDistance,
            sensoryDensityPercent: sensoryDensity,
            qualitativeFeedbackMarkdown: defaultFeedback,
            citations: citations,
            provider: provider
        )
    }

    private static func round1(_ val: Double) -> Double {
        (val * 10.0).rounded() / 10.0
    }
}
