import Foundation

// MARK: - Complete 9-Type Enneagram System (Triads, Wings, Integration & Disintegration Arrows, Somatic Signatures)

public enum EnneagramCenterTriad: String, Codable, CaseIterable, Sendable {
    case gutBody = "Gut / Body Triad (Instinct & Autonomy — Types 8, 9, 1)"
    case heartFeeling = "Heart / Feeling Triad (Connection & Identity — Types 2, 3, 4)"
    case headThinking = "Head / Thinking Triad (Security & Strategy — Types 5, 6, 7)"

    public var shortTitle: String {
        switch self {
        case .gutBody: return "Gut / Body Triad"
        case .heartFeeling: return "Heart / Feeling Triad"
        case .headThinking: return "Head / Thinking Triad"
        }
    }

    public var somaticFocus: String {
        switch self {
        case .gutBody:
            return "Holds tension in the belly, jaw, and shoulders around autonomy and boundaries. Core underlying affect: Anger / Instinctual Energy."
        case .heartFeeling:
            return "Holds sensation in the chest, heart center, and throat around worth and relational resonance. Core underlying affect: Shame / Longing."
        case .headThinking:
            return "Holds activation behind the eyes, forehead, and shallow upper-chest breathing around certainty and safety. Core underlying affect: Fear / Vigilance."
        }
    }
}

public struct EnneagramTypeProfile: Identifiable, Hashable, Sendable {
    public let number: Int
    public var id: Int { number }
    public let title: String
    public let archetypeSubtitle: String
    public let triad: EnneagramCenterTriad
    public let coreDesire: String
    public let coreFear: String
    public let keyStrengths: [String]
    public let shadowTendencies: [String]
    /// Direction of Integration (Growth / Security Arrow)
    public let integrationTarget: Int
    public let integrationGrowthPractice: String
    /// Direction of Disintegration (Stress / Overload Arrow)
    public let disintegrationTarget: Int
    public let disintegrationWarningSign: String
    public let wingA: (label: String, description: String)
    public let wingB: (label: String, description: String)
    public let somaticPractice: String
    public let recommendedWritingTemplateID: String

    public static func == (lhs: EnneagramTypeProfile, rhs: EnneagramTypeProfile) -> Bool {
        lhs.number == rhs.number
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(number)
    }

    public static let all: [EnneagramTypeProfile] = [
        EnneagramTypeProfile(
            number: 1,
            title: "Type 1 · The Principled Reformer",
            archetypeSubtitle: "Ethical, purposeful, discerning, and integrity-driven",
            triad: .gutBody,
            coreDesire: "To have integrity, be good, balanced, and improve the world.",
            coreFear: "Being corrupt, defective, irresponsible, or making an unforgivable mistake.",
            keyStrengths: ["High moral clarity and reliability", "Dedication to truth and fair standards", "Wise discernment and conscientiousness"],
            shadowTendencies: ["Relentless inner critic ('shoulds')", "Resentment when others don't share the workload", "Muscular rigidity and suppressed anger"],
            integrationTarget: 7,
            integrationGrowthPractice: "Arrow to Type 7 (Growth): Practice playfulness, curiosity, and allowing things to be 'good enough' without needing to fix every imperfection.",
            disintegrationTarget: 4,
            disintegrationWarningSign: "Arrow to Type 4 (Stress): Sliding into melancholy, feeling misunderstood, or ruminating on how everything falls short.",
            wingA: ("1w9 · The Idealist", "Calmer, more philosophical, objective, and measured."),
            wingB: ("1w2 · The Advocate", "Warmer, action-oriented, empathetic, and vocal on behalf of others."),
            somaticPractice: "Unclench the jaw and soften the diaphragm; notice when 'should' tightens your shoulders.",
            recommendedWritingTemplateID: "ifs-parts-dialogue"
        ),
        EnneagramTypeProfile(
            number: 2,
            title: "Type 2 · The Compassionate Helper",
            archetypeSubtitle: "Warm, empathetic, generous, and relationally attuned",
            triad: .heartFeeling,
            coreDesire: "To feel genuinely loved, appreciated, and needed.",
            coreFear: "Being unwanted, dispensable, or unworthy of love unless giving.",
            keyStrengths: ["Deep emotional attunement and warmth", "Generous practical care in crises", "Ability to nurture potential in others"],
            shadowTendencies: ["Over-giving while neglecting own needs", "Difficulty asking for help directly", "Covert resentment or people-pleasing (fawning)"],
            integrationTarget: 4,
            integrationGrowthPractice: "Arrow to Type 4 (Growth): Turn inward to ask 'What do I actually feel and need right now?' and honor your own creative and emotional truth.",
            disintegrationTarget: 8,
            disintegrationWarningSign: "Arrow to Type 8 (Stress): Becoming abruptly controlling, forceful, or indignant after feeling taken for granted.",
            wingA: ("2w1 · The Servant", "Principled, conscientious, discreet, and service-focused."),
            wingB: ("2w3 · The Host/Ambassador", "Outgoing, charismatic, sociable, and affirming."),
            somaticPractice: "Place a hand on your own sternum before tuning into others in the room.",
            recommendedWritingTemplateID: "compassion-letter"
        ),
        EnneagramTypeProfile(
            number: 3,
            title: "Type 3 · The Adaptive Achiever",
            archetypeSubtitle: "Driven, effective, inspiring, and goal-oriented",
            triad: .heartFeeling,
            coreDesire: "To feel valuable, worthwhile, and respected for who you are.",
            coreFear: "Being worthless, failing, or being exposed as inadequate apart from achievements.",
            keyStrengths: ["Remarkable adaptability and momentum", "Inspiring leadership and practical execution", "Resilience in turning setbacks into goals"],
            shadowTendencies: ["Equating human worth with productivity", "Outrunning grief or fatigue through busyness", "Chameleon-like disconnection from authentic feelings"],
            integrationTarget: 6,
            integrationGrowthPractice: "Arrow to Type 6 (Growth): Anchor in authentic loyalty, collaborative vulnerability, and shared community rather than solo performance.",
            disintegrationTarget: 9,
            disintegrationWarningSign: "Arrow to Type 9 (Stress): Sudden exhaustion, apathy, numbing out, or zoning out after prolonged overwork.",
            wingA: ("3w2 · The Charmer", "Warm, encouraging, relational, and team-inspiring."),
            wingB: ("3w4 · The Professional", "Introspective, craft-focused, nuanced, and serious about mastery."),
            somaticPractice: "Practice 3 minutes of non-goal-oriented rest where nothing is being optimized.",
            recommendedWritingTemplateID: "values-compass"
        ),
        EnneagramTypeProfile(
            number: 4,
            title: "Type 4 · The Expressive Individualist",
            archetypeSubtitle: "Depth-seeking, creative, emotionally honest, and symbolic",
            triad: .heartFeeling,
            coreDesire: "To find authentic identity, deep meaning, and emotional truth.",
            coreFear: "Having no personal significance or being fundamentally flawed/missing something essential.",
            keyStrengths: ["Capacity to witness deep grief and beauty", "Creative originality and symbolic depth", "Profound empathy for human suffering"],
            shadowTendencies: ["Envy or longing for what seems missing", "Over-identification with painful moods", "Feeling chronically alien or misunderstood"],
            integrationTarget: 1,
            integrationGrowthPractice: "Arrow to Type 1 (Growth): Ground rich emotional sensitivity in steady daily structure, objective values, and embodied action.",
            disintegrationTarget: 2,
            disintegrationWarningSign: "Arrow to Type 2 (Stress): Over-attaching, testing relationships, or losing boundaries to secure reassurance.",
            wingA: ("4w3 · The Aristocrat", "Expressive, aesthetic, communicative, and eager to share creative work."),
            wingB: ("4w5 · The Bohemian", "Contemplative, symbolic, private, and philosophically deep."),
            somaticPractice: "Press your feet into the floor and orient to ordinary, steady objects when emotional waves crest.",
            recommendedWritingTemplateID: "act-defusion-values"
        ),
        EnneagramTypeProfile(
            number: 5,
            title: "Type 5 · The Perceptive Investigator",
            archetypeSubtitle: "Observant, analytical, curious, and intellectually independent",
            triad: .headThinking,
            coreDesire: "To be capable, understanding, and self-sufficient.",
            coreFear: "Being depleted, intruded upon, or overwhelmed by demands you lack resources to meet.",
            keyStrengths: ["Clear-eyed objectivity in chaos", "Deep synthesis of complex knowledge", "Respectful boundaries and calm presence"],
            shadowTendencies: ["Detaching from the body into pure intellect", "Hoarding time/energy and withdrawing from connection", "Observing life from behind glass rather than participating"],
            integrationTarget: 8,
            integrationGrowthPractice: "Arrow to Type 8 (Growth): Step out of pure observation into embodied confidence, gut instinct, and decisive presence in the world.",
            disintegrationTarget: 7,
            disintegrationWarningSign: "Arrow to Type 7 (Stress): Scattered mental hyper-activity, restless distraction, or jumping between theories without grounding.",
            wingA: ("5w4 · The Iconoclast", "Imaginative, intuitive, artistic, and drawn to inner symbolism."),
            wingB: ("5w6 · The Problem-Solver", "Systematic, practical, loyal, and empirically grounded."),
            somaticPractice: "Drop attention from the head down into the lungs and soles of the feet through 5-minute body scans.",
            recommendedWritingTemplateID: "pennebaker-4day"
        ),
        EnneagramTypeProfile(
            number: 6,
            title: "Type 6 · The Loyal Guardian",
            archetypeSubtitle: "Committed, perceptive, prepared, and community-minded",
            triad: .headThinking,
            coreDesire: "To have security, trustworthy support, and inner guidance.",
            coreFear: "Being without support, blindsided by danger, or unable to trust your own judgment.",
            keyStrengths: ["Fierce loyalty and dedication to allies", "Early risk detection and practical troubleshooting", "Courage when standing up for the vulnerable"],
            shadowTendencies: ["Worst-case scenario scanning (hypervigilance)", "Self-doubt and second-guessing decisions", "Oscillating between compliance (phobic) and defiance (counter-phobic)"],
            integrationTarget: 9,
            integrationGrowthPractice: "Arrow to Type 9 (Growth): Cultivate belly-centered calm, trust in your own inner authority, and receptivity to the present moment.",
            disintegrationTarget: 3,
            disintegrationWarningSign: "Arrow to Type 3 (Stress): Frantic over-functioning, defensive image-management, or rushing to outrun anxiety.",
            wingA: ("6w5 · The Defender", "Analytical, independent, cautious, and perceptive."),
            wingB: ("6w7 · The Buddy", "Warm, humorous, engaging, and collaborative."),
            somaticPractice: "Use orienting and 4s/6s extended-exhale breathing to signal to your amygdala that the room is safe right now.",
            recommendedWritingTemplateID: "cbt-abcde-restructuring"
        ),
        EnneagramTypeProfile(
            number: 7,
            title: "Type 7 · The Enthusiastic Visionary",
            archetypeSubtitle: "Spontaneous, versatile, optimistic, and future-oriented",
            triad: .headThinking,
            coreDesire: "To be free, satisfied, and fully engaged with life's possibilities.",
            coreFear: "Being trapped in unresolvable pain, deprivation, or emotional limitation.",
            keyStrengths: ["Infectious curiosity and creative synthesis", "Rapid cognitive reframing and resilience", "Ability to spark hope and new possibilities"],
            shadowTendencies: ["Outrunning grief or anxiety through constant stimulation", "Difficulty staying present when feelings turn heavy", "Over-committing and leaving projects unfinished"],
            integrationTarget: 5,
            integrationGrowthPractice: "Arrow to Type 5 (Growth): Slow down to inhabit silence, depth, and single-pointed presence — discovering that stillness holds richness rather than trap.",
            disintegrationTarget: 1,
            disintegrationWarningSign: "Arrow to Type 1 (Stress): Becoming unusually rigid, Perfectionistic, irritable, and critical when plans feel boxed in.",
            wingA: ("7w6 · The Entertainer", "Relational, playful, loyal, and collaborative."),
            wingB: ("7w8 · The Opportunist", "Bold, decisive, pragmatic, and fiercely independent."),
            somaticPractice: "Practice RAIN: stay with one tender or uncomfortable body sensation for 90 seconds without silver-lining it.",
            recommendedWritingTemplateID: "act-defusion-values"
        ),
        EnneagramTypeProfile(
            number: 8,
            title: "Type 8 · The Protective Challenger",
            archetypeSubtitle: "Direct, strong-willed, protective, and justice-oriented",
            triad: .gutBody,
            coreDesire: "To protect yourself and those in your care, and determine your own course.",
            coreFear: "Being controlled, betrayed, or harmed while vulnerable.",
            keyStrengths: ["Fearless advocacy for the disempowered", "Directness, grounded vitality, and decisiveness", "Capacity to hold steady under intense pressure"],
            shadowTendencies: ["Armoring against tenderness or grief with anger", "All-or-nothing control in vulnerable moments", "Pushing past physical exhaustion limits"],
            integrationTarget: 2,
            integrationGrowthPractice: "Arrow to Type 2 (Growth): Let your strength be big enough to include open-hearted tenderness, vulnerability, and receiving care.",
            disintegrationTarget: 5,
            disintegrationWarningSign: "Arrow to Type 5 (Stress): Withdrawing behind fortress walls, cutting off contact, and brooding in isolation.",
            wingA: ("8w7 · The Maverick", "Energetic, visionary, bold, and entrepreneurial."),
            wingB: ("8w9 · The Bear", "Steady, grounded, protective, and quietly formidable."),
            somaticPractice: "Practice DBT Willing Hands (palms open) and notice the vulnerable feeling underneath protective anger.",
            recommendedWritingTemplateID: "cpt-impact-themes"
        ),
        EnneagramTypeProfile(
            number: 9,
            title: "Type 9 · The Harmonious Peacemaker",
            archetypeSubtitle: "Receptive, mediating, grounded, and inclusive",
            triad: .gutBody,
            coreDesire: "To have inner stability, wholeness, and peace of mind.",
            coreFear: "Loss of connection, fragmentation, or destructive conflict.",
            keyStrengths: ["Capacity to see and bridge every perspective", "Calming, non-judgmental presence", "Deep connection to nature, rhythm, and acceptance"],
            shadowTendencies: ["Self-forgetting (merging with others' agendas)", "Numbing out or procrastinating on personal priorities", "Stubborn passive resistance when pushed"],
            integrationTarget: 3,
            integrationGrowthPractice: "Arrow to Type 3 (Growth): Step forward and claim your voice, energy, and personal goals — knowing your presence matters.",
            disintegrationTarget: 6,
            disintegrationWarningSign: "Arrow to Type 6 (Stress): Sudden anxious worrying, hyper-scanning for what could go wrong, and self-doubt.",
            wingA: ("9w8 · The Referee", "Grounded, earthy, independent, and quietly assertive when needed."),
            wingB: ("9w1 · The Dreamer", "Idealistic, principled, orderly, and imaginative."),
            somaticPractice: "Practice the somatic wall-pushing boundary exercise and ask: 'What is MY true preference today?'",
            recommendedWritingTemplateID: "values-compass"
        )
    ]

    public static func profile(for number: Int) -> EnneagramTypeProfile {
        all.first { $0.number == number } ?? all[0]
    }
}

// MARK: - Interactive Quiz & Assessment Models (Supports Both Psychometric 1-5 Scales & Fun Story Choice Cards)

public struct ScenarioChoiceOption: Identifiable, Hashable, Sendable {
    public var id: String { label }
    public let label: String
    public let symbol: String
    /// Dimension or archetype key awarded when this choice is picked
    public let dimensionKey: String
    /// Psychological / Kokology / Symbolic interpretation revealed on the results screen
    public let revealMeaning: String

    public init(_ label: String, symbol: String = "sparkles", dimension: String, reveal: String = "") {
        self.label = label
        self.symbol = symbol
        self.dimensionKey = dimension
        self.revealMeaning = reveal
    }
}

public struct SelfDiscoveryQuestion: Identifiable, Hashable, Sendable {
    public let id: String
    public let text: String
    /// Dimension key scored by this question (e.g., "type1".."type9", "E"/"I", "O"/"C"/"E"/"A"/"N", "Fight"/"Flight"/"Freeze"/"Fawn")
    public let dimensionKey: String
    public let weight: Double
    /// When non-empty, renders as a fun interactive multiple-choice scenario card instead of a 1..5 Likert bar.
    public let scenarioOptions: [ScenarioChoiceOption]

    public init(_ id: String, _ text: String, dimension: String, weight: Double = 1.0, options: [ScenarioChoiceOption] = []) {
        self.id = id
        self.text = text
        self.dimensionKey = dimension
        self.weight = weight
        self.scenarioOptions = options
    }
}

public struct SelfDiscoveryAssessment: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let categoryBadge: String
    public let symbol: String
    public let estimatedMinutes: Int
    public let clinicalFoundation: String
    public let groundedInBooks: [String]
    public let questions: [SelfDiscoveryQuestion]
    public let isFunOrScenarioQuiz: Bool

    public init(
        id: String,
        title: String,
        subtitle: String,
        categoryBadge: String,
        symbol: String,
        estimatedMinutes: Int,
        clinicalFoundation: String,
        groundedInBooks: [String],
        questions: [SelfDiscoveryQuestion],
        isFunOrScenarioQuiz: Bool = false
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.categoryBadge = categoryBadge
        self.symbol = symbol
        self.estimatedMinutes = estimatedMinutes
        self.clinicalFoundation = clinicalFoundation
        self.groundedInBooks = groundedInBooks
        self.questions = questions
        self.isFunOrScenarioQuiz = isFunOrScenarioQuiz
    }
}

public struct DimensionScorePair: Codable, Hashable, Identifiable, Sendable {
    public var id: String { label }
    public var label: String
    public var rawScore: Double
    public var percentage: Int

    public init(label: String, rawScore: Double, percentage: Int) {
        self.label = label
        self.rawScore = rawScore
        self.percentage = percentage
    }
}

public struct SelfDiscoveryResult: Codable, Identifiable, Hashable, Sendable {
    public var id = UUID()
    public var assessmentID: String
    public var assessmentTitle: String
    public var completedAt = Date()
    public var headlineResult: String
    public var subheadlineBadge: String
    public var summaryMarkdown: String
    public var dimensionScores: [DimensionScorePair]
    public var enneagramTypeNumber: Int?
    public var enneagramWingLabel: String?
    public var therapeuticPractices: [String]
    public var aiSynthesisMarkdown: String?

    public init(
        assessmentID: String,
        assessmentTitle: String,
        headlineResult: String,
        subheadlineBadge: String,
        summaryMarkdown: String,
        dimensionScores: [DimensionScorePair],
        enneagramTypeNumber: Int? = nil,
        enneagramWingLabel: String? = nil,
        therapeuticPractices: [String]
    ) {
        self.assessmentID = assessmentID
        self.assessmentTitle = assessmentTitle
        self.headlineResult = headlineResult
        self.subheadlineBadge = subheadlineBadge
        self.summaryMarkdown = summaryMarkdown
        self.dimensionScores = dimensionScores
        self.enneagramTypeNumber = enneagramTypeNumber
        self.enneagramWingLabel = enneagramWingLabel
        self.therapeuticPractices = therapeuticPractices
    }
}

// MARK: - Catalog of 6 Interactive Assessments & Quizzes

public enum SelfDiscoveryCatalog {
    public static func assessment(_ id: String) -> SelfDiscoveryAssessment? {
        all.first { $0.id == id }
    }

    public static let all: [SelfDiscoveryAssessment] = [
        // 1. The Complete 9-Type Enneagram Assessment
        SelfDiscoveryAssessment(
            id: "enneagram-9",
            title: "Enneagram Core Type, Wing & Triad Explorer",
            subtitle: "Discover your core motivation, dominant wing, center of intelligence, and growth/stress arrows",
            categoryBadge: "Enneagram (9 Types)",
            symbol: "circle.hexagongrid.fill",
            estimatedMinutes: 5,
            clinicalFoundation: "Maps core motivational architecture across the Gut (8,9,1), Heart (2,3,4), and Head (5,6,7) triads, identifying your dominant wing and integration/disintegration paths.",
            groundedInBooks: [
                "Psychology's Grand Theorists — Amy Demorest",
                "The Psychological Types — C. G. Jung",
                "The Complex PTSD Coping Skills Workbook — Tamara McClintock Greenberg"
            ],
            questions: [
                SelfDiscoveryQuestion("en1a", "I hold myself to very high internal standards and quickly notice errors or how things ought to be improved.", dimension: "1"),
                SelfDiscoveryQuestion("en1b", "An inner critic often tells me I must be responsible and get things right before I can relax.", dimension: "1"),
                SelfDiscoveryQuestion("en2a", "I naturally sense what other people need emotionally and step in to support them before thinking of my own needs.", dimension: "2"),
                SelfDiscoveryQuestion("en2b", "It is much easier for me to give care than to directly ask someone to take care of me.", dimension: "2"),
                SelfDiscoveryQuestion("en3a", "I feel most energized when I am making visible progress toward clear goals and performing effectively.", dimension: "3"),
                SelfDiscoveryQuestion("en3b", "I sometimes worry that if I slow down or stop achieving, I will lose my value in others' eyes.", dimension: "3"),
                SelfDiscoveryQuestion("en4a", "I long for deep emotional authenticity and often express my inner world through metaphor, art, or reflection.", dimension: "4"),
                SelfDiscoveryQuestion("en4b", "I sometimes feel fundamentally different from others, as though everyone else got an instruction manual I missed.", dimension: "4"),
                SelfDiscoveryQuestion("en5a", "I need plenty of private space and time alone to recharge my energy and think through complex ideas.", dimension: "5"),
                SelfDiscoveryQuestion("en5b", "When situations become emotionally intense, I tend to step back and observe analytically before engaging.", dimension: "5"),
                SelfDiscoveryQuestion("en6a", "My mind automatically scans ahead for potential risks or what could go wrong so I can be prepared.", dimension: "6"),
                SelfDiscoveryQuestion("en6b", "Loyalty, trustworthiness, and knowing where I stand with people are essential for me to feel safe.", dimension: "6"),
                SelfDiscoveryQuestion("en7a", "I love exploring new possibilities, ideas, and adventures, and I dislike feeling boxed in or limited.", dimension: "7"),
                SelfDiscoveryQuestion("en7b", "When painful feelings arise, my mind quickly looks for a silver lining, a future plan, or a fresh activity.", dimension: "7"),
                SelfDiscoveryQuestion("en8a", "I respect directness and strength, and I instinctively step forward to protect myself or people being treated unfairly.", dimension: "8"),
                SelfDiscoveryQuestion("en8b", "Showing vulnerability or feeling controlled by someone else is one of the hardest things for me.", dimension: "8"),
                SelfDiscoveryQuestion("en9a", "I can easily see multiple sides of a conflict and often set my own preferences aside to keep harmony.", dimension: "9"),
                SelfDiscoveryQuestion("en9b", "When stress builds, I tend to tune out, merge with comfortable routines, or put my own priorities on hold.", dimension: "9")
            ]
        ),

        // 2. Jungian Psychological Types & Cognitive Attitudes
        SelfDiscoveryAssessment(
            id: "jungian-types",
            title: "Jungian Psychological Types & Cognitive Lens",
            subtitle: "Map your energy attitude (E/I), perception (N/S), judgment (F/T), and dominant Jungian function",
            categoryBadge: "Jungian Depth Psychology",
            symbol: "sparkles.tv.fill",
            estimatedMinutes: 4,
            clinicalFoundation: "Directly grounded in C. G. Jung's 'The Psychological Types' in your library (Extraverted vs. Introverted orientation across Intuition, Sensing, Feeling, and Thinking) and open OEJTS scales.",
            groundedInBooks: [
                "The Psychological Types — C. G. Jung",
                "Psychology's Grand Theorists — Amy Demorest",
                "The Psychology of Man's Possible Evolution — P.D. Ouspensky"
            ],
            questions: [
                SelfDiscoveryQuestion("jg1", "I restore my deepest energy in quiet solitude and inner reflection rather than busy social environments.", dimension: "I"),
                SelfDiscoveryQuestion("jg2", "I think best by talking ideas out loud and engaging actively with the people and world around me.", dimension: "E"),
                SelfDiscoveryQuestion("jg3", "I am drawn to hidden patterns, archetypes, metaphors, and future possibilities more than literal details.", dimension: "N"),
                SelfDiscoveryQuestion("jg4", "I trust concrete sensory experience, tangible facts, and what is physically present here and now.", dimension: "S"),
                SelfDiscoveryQuestion("jg5", "When making important choices, I prioritize emotional resonance, values, and how people will be affected.", dimension: "F"),
                SelfDiscoveryQuestion("jg6", "When making important choices, I prioritize objective logic, structural coherence, and fair principles.", dimension: "T"),
                SelfDiscoveryQuestion("jg7", "I prefer an open, adaptable flow where I can respond spontaneously as new information emerges.", dimension: "P"),
                SelfDiscoveryQuestion("jg8", "I feel calmer when plans are decided, organized, and brought to clear closure.", dimension: "J"),
                SelfDiscoveryQuestion("jg9", "Sudden inner flashes of insight or symbolic images often guide my understanding of a problem.", dimension: "N"),
                SelfDiscoveryQuestion("jg10", "I need time alone to process my feelings internally before I am ready to share them.", dimension: "I"),
                SelfDiscoveryQuestion("jg11", "I notice subtle shifts in the emotional atmosphere of a room almost immediately.", dimension: "F"),
                SelfDiscoveryQuestion("jg12", "Having a structured rhythm and clear checklist helps my nervous system settle.", dimension: "J")
            ]
        ),

        // 3. Big Five (OCEAN) IPIP Personality Spectrum
        SelfDiscoveryAssessment(
            id: "big-five-ocean",
            title: "Big Five (OCEAN) Personality Spectrum",
            subtitle: "Scientific 5-factor profile: Openness, Conscientiousness, Extraversion, Agreeableness & Sensitivity",
            categoryBadge: "IPIP Open Psychometrics",
            symbol: "pentagon.fill",
            estimatedMinutes: 3,
            clinicalFoundation: "Based on Dr. Lewis Goldberg's public-domain International Personality Item Pool (IPIP) five-factor markers.",
            groundedInBooks: [
                "Psychology's Grand Theorists — Amy Demorest",
                "The Positive Psychology of Buddhism and Yoga — Marvin Levine"
            ],
            questions: [
                SelfDiscoveryQuestion("bf1", "I have a vivid imagination and love exploring philosophical, artistic, or psychological ideas.", dimension: "Openness"),
                SelfDiscoveryQuestion("bf2", "I enjoy poetic imagery, creative writing, and unconventional perspectives.", dimension: "Openness"),
                SelfDiscoveryQuestion("bf3", "I follow through on commitments, keep my environment organized, and value steady discipline.", dimension: "Conscientiousness"),
                SelfDiscoveryQuestion("bf4", "I break large goals into systematic daily steps and stick with them.", dimension: "Conscientiousness"),
                SelfDiscoveryQuestion("bf5", "I feel energized by lively conversation, group collaboration, and shared social activity.", dimension: "Extraversion"),
                SelfDiscoveryQuestion("bf6", "I readily express enthusiasm and initiate connection in new settings.", dimension: "Extraversion"),
                SelfDiscoveryQuestion("bf7", "I care deeply about others' wellbeing and strive to approach conflict with empathy and cooperation.", dimension: "Agreeableness"),
                SelfDiscoveryQuestion("bf8", "People find me warm, forgiving, and willing to assume good intentions.", dimension: "Agreeableness"),
                SelfDiscoveryQuestion("bf9", "My nervous system feels emotions and environmental stressors intensely and deeply.", dimension: "Sensitivity"),
                SelfDiscoveryQuestion("bf10", "When something goes wrong, it can take a while for my body and mind to stop replaying it.", dimension: "Sensitivity")
            ]
        ),

        // 4. 4F Nervous-System Stress & Survival Archetype Quiz
        SelfDiscoveryAssessment(
            id: "stress-4f",
            title: "4F Nervous-System Survival Archetype Quiz",
            subtitle: "Identify your automatic Fight, Flight, Freeze, or Fawn protective response under stress",
            categoryBadge: "Trauma & Somatic 4F",
            symbol: "bolt.heart.fill",
            estimatedMinutes: 4,
            clinicalFoundation: "Grounded in C-PTSD and polyvagal trauma psychology (Pete Walker, Bessel van der Kolk, Tamara Greenberg), mapping sympathetic and dorsal-vagal survival adaptations.",
            groundedInBooks: [
                "The Body Keeps the Score — Bessel van der Kolk",
                "The Complex PTSD Coping Skills Workbook — Tamara McClintock Greenberg",
                "Complex PTSD Recovery Workbook — Kimberly Callis",
                "Somatic Therapy Workbook — Yevhenii Lozovyi"
            ],
            questions: [
                SelfDiscoveryQuestion("f1", "When I feel threatened or cornered, my energy surges into taking control, standing my ground, or confronting the issue head-on.", dimension: "Fight"),
                SelfDiscoveryQuestion("f2", "I notice jaw clenching, heat in my chest, or frustration when people seem careless or cross a boundary.", dimension: "Fight"),
                SelfDiscoveryQuestion("f3", "When anxiety rises, I cope by staying constantly busy, over-planning, researching, or working harder.", dimension: "Flight"),
                SelfDiscoveryQuestion("f4", "Sitting still with nothing to do can make me feel restless, trapped, or uneasy.", dimension: "Flight"),
                SelfDiscoveryQuestion("f5", "When life feels overwhelming, I feel foggy, heavy, spaced-out, or want to retreat under a blanket and disappear.", dimension: "Freeze"),
                SelfDiscoveryQuestion("f6", "In high-conflict moments, my mind goes blank and it feels hard to find words or move.", dimension: "Freeze"),
                SelfDiscoveryQuestion("f7", "To stay safe in relationships, I automatically scan for others' moods and try to appease, apologize, or smooth things over.", dimension: "Fawn"),
                SelfDiscoveryQuestion("f8", "Saying 'no' or disappointing someone triggers an immediate wave of guilt or fear in my stomach.", dimension: "Fawn"),
                SelfDiscoveryQuestion("f9", "I sometimes demand perfection from myself or others so nothing can catch me off guard.", dimension: "Fight"),
                SelfDiscoveryQuestion("f10", "I often keep my calendar or mind packed so uncomfortable feelings don't have room to surface.", dimension: "Flight"),
                SelfDiscoveryQuestion("f11", "Solitude, daydreaming, or screens are my safest refuge when the world feels too loud.", dimension: "Freeze"),
                SelfDiscoveryQuestion("f12", "I frequently know what everyone else in the room wants before I know what I want.", dimension: "Fawn")
            ]
        ),

        // 5. Adult Attachment & Relational Compass (ECR-Informed)
        SelfDiscoveryAssessment(
            id: "attachment-ecr",
            title: "Relational & Attachment Compass",
            subtitle: "Explore your balance of closeness, autonomy, and earned security in relationships",
            categoryBadge: "Attachment Theory",
            symbol: "heart.circle.fill",
            estimatedMinutes: 3,
            clinicalFoundation: "Adapted from the open-access Experiences in Close Relationships (ECR) dimensional model of Attachment Anxiety, Attachment Avoidance, and Earned Security.",
            groundedInBooks: [
                "The Body Keeps the Score — Bessel van der Kolk",
                "The Complex PTSD Coping Skills Workbook — Tamara McClintock Greenberg",
                "Feel to Heal — Giten Tonkov"
            ],
            questions: [
                SelfDiscoveryQuestion("at1", "I feel comfortable depending on trusted people and letting them depend on me while keeping my own identity.", dimension: "Secure"),
                SelfDiscoveryQuestion("at2", "When a disagreement happens with someone I care about, I trust we can repair it without losing the bond.", dimension: "Secure"),
                SelfDiscoveryQuestion("at3", "When someone close to me seems quiet or distant, I quickly worry that I did something wrong or that they are pulling away.", dimension: "Anxious"),
                SelfDiscoveryQuestion("at4", "I crave deep reassurance and closeness, and ambiguity in relationships makes my nervous system spike.", dimension: "Anxious"),
                SelfDiscoveryQuestion("at5", "When relationships get very emotionally intense, I feel a strong urge to pull back and rely only on myself.", dimension: "Avoidant"),
                SelfDiscoveryQuestion("at6", "I pride myself on self-reliance and prefer not to lean on others when I am hurting.", dimension: "Avoidant"),
                SelfDiscoveryQuestion("at7", "I can name my boundaries and needs clearly without feeling ashamed of having them.", dimension: "Secure"),
                SelfDiscoveryQuestion("at8", "Part of me longs for deep closeness while another part fears getting hurt if I let someone all the way in.", dimension: "Anxious")
            ]
        ),

        // 6. Tibetan Medicine & Four-Element Mind-Body Constitution
        SelfDiscoveryAssessment(
            id: "tibetan-elements",
            title: "Elemental Mind-Body Balance Quiz",
            subtitle: "Discover your Wind (rLung), Flame (mKhris-pa), and Earth-Water (Bad-kan) constitutional balance",
            categoryBadge: "Eastern Mind-Body",
            symbol: "leaf.arrow.triangle.circlepath",
            estimatedMinutes: 3,
            clinicalFoundation: "Grounded directly in your library's 'Health Through Balance: An Introduction to Tibetan Medicine' (Dr. Yeshi Donden) and 'Mindfulness of Breathing & Four Elements Meditation' (Ven. Pa-Auk Sayadaw).",
            groundedInBooks: [
                "Health Through Balance - An Introduction to Tibetan Medicine — Yeshi Donden",
                "Mindfulness of Breathing & Four Elements Meditation — Ven. Pa-Auk Sayadaw",
                "Transform Stress into Vitality — Mantak Chia"
            ],
            questions: [
                SelfDiscoveryQuestion("el1", "My mind moves quickly with creative ideas, and when stressed I experience racing thoughts, light sleep, or cold hands.", dimension: "Wind (rLung)"),
                SelfDiscoveryQuestion("el2", "I am sensitive to wind, noise, skipping meals, and changes in routine.", dimension: "Wind (rLung)"),
                SelfDiscoveryQuestion("el3", "I have a sharp, focused drive, strong appetite, and when stressed I tend toward heat, impatience, or intensity.", dimension: "Flame (mKhris-pa)"),
                SelfDiscoveryQuestion("el4", "I excel at cutting through confusion and taking decisive leadership under pressure.", dimension: "Flame (mKhris-pa)"),
                SelfDiscoveryQuestion("el5", "I have a steady, calm endurance, loyal patience, and when out of balance I feel heavy, lethargic, or stuck.", dimension: "Earth-Water (Bad-kan)"),
                SelfDiscoveryQuestion("el6", "People experience me as a soothing, grounding anchor in turbulent times.", dimension: "Earth-Water (Bad-kan)")
            ]
        ),

        // 7. The Classic Desert Cube Game (Japanese Kokology Projective Quiz)
        SelfDiscoveryAssessment(
            id: "kokology-cube",
            title: "The Desert Cube (Classic Kokology Subconscious Game)",
            subtitle: "Close your eyes and picture a cube, a ladder, a horse, a storm, and flowers in a vast desert",
            categoryBadge: "Fun Projective Game",
            symbol: "cube.transparent.fill",
            estimatedMinutes: 3,
            clinicalFoundation: "Adapted from the classic Japanese Kokology ('study of the mind') projective imagination game by Tadahiko Nagao & Isamu Saito. Do not overthink — pick the first image that pops into your mind!",
            groundedInBooks: [
                "The Psychological Types — C. G. Jung",
                "Essential Art Therapy Exercises — Leah Guzman"
            ],
            questions: [
                SelfDiscoveryQuestion("cb1", "1. You are standing in a vast desert and see a CUBE. What is it like?", dimension: "Cube", options: [
                    ScenarioChoiceOption("Clear, glowing glass floating just above the warm sand — you can see light refracting inside", symbol: "sparkles", dimension: "Visionary & Transparent", reveal: "**Your Cube (Your Ego & Self-Image)**: Clear, floating glass reveals an open, idealistic inner world — people can feel your sincerity, and you value imagination alongside truth."),
                    ScenarioChoiceOption("Solid, ancient mossy stone resting firmly on the desert floor — medium-sized and enduring", symbol: "mountain.2.fill", dimension: "Grounded & Steadfast", reveal: "**Your Cube (Your Ego & Self-Image)**: Solid stone resting on the earth reflects deep groundedness, dependability, and an unshakeable sense of core principles."),
                    ScenarioChoiceOption("Polished mirrored gold or bronze reflecting the desert sky — mysterious and self-contained", symbol: "sun.max.fill", dimension: "Sovereign & Protective", reveal: "**Your Cube (Your Ego & Self-Image)**: A mirrored metallic exterior means you reflect others well while keeping your deepest sanctuary private until trust is earned."),
                    ScenarioChoiceOption("Warm carved cedar wood with intricate patterns — cozy, human-scale, and inviting", symbol: "leaf.fill", dimension: "Warm & Artisanal", reveal: "**Your Cube (Your Ego & Self-Image)**: Warm carved wood signals an approachable, tactile, and compassionate sense of self that puts people at ease.")
                ]),
                SelfDiscoveryQuestion("cb2", "2. Somewhere in the desert there is a LADDER. Where is it and what is it like?", dimension: "Ladder", options: [
                    ScenarioChoiceOption("A sturdy wooden ladder leaning gently against the side of the cube, leading to the top", symbol: "stairs", dimension: "Grounded & Steadfast", reveal: "**Your Ladder (Friends, Support & Ambition)**: A sturdy ladder leaning on the cube shows your friends and goals are closely integrated with who you are — you rely on mutual support."),
                    ScenarioChoiceOption("A tall spiral staircase rising high into the clouds beside the cube", symbol: "arrow.up.right", dimension: "Visionary & Transparent", reveal: "**Your Ladder (Friends, Support & Ambition)**: A tall staircase reaching into the sky reveals high creative or spiritual aspirations and friends who inspire your growth."),
                    ScenarioChoiceOption("A strong iron ladder standing a few paces away, ready whenever needed", symbol: "shield.fill", dimension: "Sovereign & Protective", reveal: "**Your Ladder (Friends, Support & Ambition)**: Standing nearby with space between it and the cube shows you value loyal friends while maintaining healthy independence."),
                    ScenarioChoiceOption("A handmade rope-and-driftwood ladder resting in the shade with a lantern", symbol: "lamp.desk.fill", dimension: "Warm & Artisanal", reveal: "**Your Ladder (Friends, Support & Ambition)**: A handcrafted ladder reflects a preference for a small circle of soulful, authentic relationships over status.")
                ]),
                SelfDiscoveryQuestion("cb3", "3. Now a HORSE appears in the desert. What is it doing?", dimension: "Horse", options: [
                    ScenarioChoiceOption("Running wild and free across the dunes, mane flying in the wind, untethered", symbol: "wind", dimension: "Visionary & Transparent", reveal: "**Your Horse (Your Heart & Ideal Partner)**: A wild, untethered horse shows you crave freedom, passion, and an authentic partner who respects your autonomy."),
                    ScenarioChoiceOption("Standing calmly right beside the cube, nuzzling your hand — loyal, saddled, and ready", symbol: "heart.fill", dimension: "Warm & Artisanal", reveal: "**Your Horse (Your Heart & Ideal Partner)**: A calm horse right beside the cube shows you value deep devotion, emotional safety, and steady companionship."),
                    ScenarioChoiceOption("A spirited stallion trotting in circles around the cube, protective and alert", symbol: "bolt.fill", dimension: "Sovereign & Protective", reveal: "**Your Horse (Your Heart & Ideal Partner)**: A spirited, protective horse reveals you are drawn to strength, mutual respect, and someone who has your back."),
                    ScenarioChoiceOption("Grazing peacefully near an oasis a short walk from the cube", symbol: "leaf.circle.fill", dimension: "Grounded & Steadfast", reveal: "**Your Horse (Your Heart & Ideal Partner)**: A peacefully grazing horse reflects a desire for a calm, drama-free, nourishing bond.")
                ]),
                SelfDiscoveryQuestion("cb4", "4. A STORM appears on the desert horizon. How does it interact with your scene?", dimension: "Storm", options: [
                    ScenarioChoiceOption("A distant purple lightning storm far on the horizon — dramatic to watch, but the cube is untouched", symbol: "cloud.bolt.fill", dimension: "Grounded & Steadfast", reveal: "**Your Storm (Current Stress & Challenges)**: A distant storm that leaves the cube untouched shows strong emotional resilience — you acknowledge life's drama without letting it shake your core."),
                    ScenarioChoiceOption("A brief desert rain shower passing right over the cube, cooling the air and washing the dust away", symbol: "cloud.rain.fill", dimension: "Visionary & Transparent", reveal: "**Your Storm (Current Stress & Challenges)**: Seeing the storm as cleansing rain reveals an ability to alchemize emotional turbulence into renewal and growth."),
                    ScenarioChoiceOption("A swirling wind that blows sand around the cube for a moment while the cube stands unmoved", symbol: "tornado", dimension: "Sovereign & Protective", reveal: "**Your Storm (Current Stress & Challenges)**: Though external pressures are active right now, you trust your inner armor to weather the gust."),
                    ScenarioChoiceOption("A passing twilight cloud with a rainbow forming right behind it", symbol: "rainbow", dimension: "Warm & Artisanal", reveal: "**Your Storm (Current Stress & Challenges)**: You naturally look for harmony, repair, and hope even when clouds roll in.")
                ]),
                SelfDiscoveryQuestion("cb5", "5. Finally, you notice FLOWERS in the desert. Where are they?", dimension: "Flowers", options: [
                    ScenarioChoiceOption("A small cluster of rare, glowing desert blooms growing right at the base of the cube", symbol: "camera.macro", dimension: "Warm & Artisanal", reveal: "**Your Flowers (Creative Projects, Joy & Loved Ones)**: A cherished cluster right by the cube shows you pour deep love into a few meaningful passions and close relationships."),
                    ScenarioChoiceOption("A surprise carpet of wildflowers blooming everywhere the rain touched", symbol: "sparkles", dimension: "Visionary & Transparent", reveal: "**Your Flowers (Creative Projects, Joy & Loved Ones)**: A wide field of blooms reflects abundant creative curiosity and joy in seeing ideas multiply."),
                    ScenarioChoiceOption("A single resilient lotus or desert rose thriving in a sheltered crevice of stone", symbol: "star.fill", dimension: "Sovereign & Protective", reveal: "**Your Flowers (Creative Projects, Joy & Loved Ones)**: One resilient bloom symbolizes pride in hard-won personal growth and self-reliance."),
                    ScenarioChoiceOption("A neat, tended garden circle surrounding the oasis and horse", symbol: "circle.grid.cross.fill", dimension: "Grounded & Steadfast", reveal: "**Your Flowers (Creative Projects, Joy & Loved Ones)**: A tended oasis garden shows you find fulfillment in cultivating lasting safety and stewardship.")
                ])
            ],
            isFunOrScenarioQuiz: true
        ),

        // 8. The Enchanted Forest Walk (Projective Subconscious Adventure)
        SelfDiscoveryAssessment(
            id: "forest-walk",
            title: "The Enchanted Forest Walk (Subconscious Adventure)",
            subtitle: "Walk through a mysterious forest clearing and discover what each symbol says about your life right now",
            categoryBadge: "Fun Story Adventure",
            symbol: "tree.fill",
            estimatedMinutes: 3,
            clinicalFoundation: "A classic relational & symbolic projection game. Each object you choose on your walk — the path, the animal, the cabin, the cup, and the water — mirrors a facet of your current psyche.",
            groundedInBooks: [
                "The Psychological Types — C. G. Jung",
                "The Witch's Book of Self-Care — Arin Murphy-Hiscock"
            ],
            questions: [
                SelfDiscoveryQuestion("fw1", "1. You step into an ancient forest. What does the woods look like around you?", dimension: "Forest", options: [
                    ScenarioChoiceOption("Tall redwoods with golden sunbeams filtering through soft morning mist", symbol: "sun.haze.fill", dimension: "The Luminous Seeker", reveal: "**Your Forest (Current State of Mind)**: Sunlit redwoods in morning mist reflect a psyche opening to clarity, renewal, and long-term perspective."),
                    ScenarioChoiceOption("A mossy, winding woodland path filled with ferns, wildflowers, and birdsong", symbol: "leaf.fill", dimension: "The Earth-Heart Healer", reveal: "**Your Forest (Current State of Mind)**: A lush, winding mossy trail shows you value organic warmth, sensory comfort, and gentle pacing."),
                    ScenarioChoiceOption("A twilight pine forest under a canopy of emerging stars and silver moonlight", symbol: "moon.stars.fill", dimension: "The Mystic Alchemist", reveal: "**Your Forest (Current State of Mind)**: A starlit twilight forest signals a rich intuitive life and comfort with depth, mystery, and introspection."),
                    ScenarioChoiceOption("A crisp autumn forest with clear trails, birch trees, and a cool mountain breeze", symbol: "wind", dimension: "The Clear-Eyed Navigator", reveal: "**Your Forest (Current State of Mind)**: Crisp autumn trails show a desire for clarity, truth, and shedding old leaves that no longer serve you.")
                ]),
                SelfDiscoveryQuestion("fw2", "2. On the trail ahead, you meet an ANIMAL. What is it and how do you greet each other?", dimension: "Animal", options: [
                    ScenarioChoiceOption("A wise stag with antlers who pauses, meets your eyes calmly, and nods before walking alongside you", symbol: "sparkles", dimension: "The Luminous Seeker", reveal: "**Your Animal (How You Meet Life's Challenges)**: Meeting a calm stag eye-to-eye shows you approach challenges with quiet dignity and mutual respect."),
                    ScenarioChoiceOption("A curious red fox who trots up playfully and leads you toward a hidden shortcut", symbol: "pawprint.fill", dimension: "The Mystic Alchemist", reveal: "**Your Animal (How You Meet Life's Challenges)**: Following a clever fox shows you navigate obstacles through wit, intuition, and creative pivots."),
                    ScenarioChoiceOption("A gentle golden retriever or wolfhound who leans warmly against your knee", symbol: "heart.fill", dimension: "The Earth-Heart Healer", reveal: "**Your Animal (How You Meet Life's Challenges)**: A warm companion animal reveals that loyalty, kindness, and co-regulation are your greatest problem-solving tools."),
                    ScenarioChoiceOption("A hawk perched on a low branch who takes flight above the trail to scout ahead", symbol: "bird.fill", dimension: "The Clear-Eyed Navigator", reveal: "**Your Animal (How You Meet Life's Challenges)**: A scouting hawk reflects strategic foresight — you like to see the big picture before acting.")
                ]),
                SelfDiscoveryQuestion("fw3", "3. You enter a clearing and see a SANCTUARY DWELLING. What surrounds it?", dimension: "House", options: [
                    ScenarioChoiceOption("A stone-and-timber cottage with a low, ivy-covered stone wall and an unlatched garden gate", symbol: "house.fill", dimension: "The Earth-Heart Healer", reveal: "**Your Dwelling & Fence (Boundaries & Openness)**: A low stone wall with an unlatched gate represents healthy, permeable boundaries — you protect your peace while welcoming trusted kindred spirits."),
                    ScenarioChoiceOption("A glass-and-cedar treehouse pavilion with no fence at all, open to the whole meadow", symbol: "sun.max.fill", dimension: "The Luminous Seeker", reveal: "**Your Dwelling & Fence (Boundaries & Openness)**: An open pavilion with no fence shows expansive curiosity and a dislike of artificial barriers."),
                    ScenarioChoiceOption("A candlelit stone tower library surrounded by a quiet courtyard hedge", symbol: "books.vertical.fill", dimension: "The Mystic Alchemist", reveal: "**Your Dwelling & Fence (Boundaries & Openness)**: A courtyard-hedged library tower reflects a deep need for a sacred, uninterrupted inner sanctum."),
                    ScenarioChoiceOption("A clean, modern mountain cabin with a wide wrap-around porch and clear sightlines", symbol: "mountain.2.fill", dimension: "The Clear-Eyed Navigator", reveal: "**Your Dwelling & Fence (Boundaries & Openness)**: A cabin with wide sightlines reflects self-reliance and appreciation for clarity and order.")
                ]),
                SelfDiscoveryQuestion("fw4", "4. Behind the dwelling, you find a CUP resting on a mossy bench. What is it made of?", dimension: "Cup", options: [
                    ScenarioChoiceOption("A handcrafted ceramic mug, still warm with herbal tea — you cradle it in both hands", symbol: "cup.and.saucer.fill", dimension: "The Earth-Heart Healer", reveal: "**Your Cup (Emotional Durability & Self-Care)**: Warm hand-thrown ceramic shows you treat your emotional life as something living, human, and worthy of daily tending."),
                    ScenarioChoiceOption("An heirloom silver or brass chalice — you rinse it in spring water and keep it in your pack", symbol: "trophy.fill", dimension: "The Mystic Alchemist", reveal: "**Your Cup (Emotional Durability & Self-Care)**: A resilient metal chalice means your emotional core has survived real fires and holds enduring value."),
                    ScenarioChoiceOption("A crystal goblet catching the sunlight — you admire its clarity and place it safely inside", symbol: "sparkles", dimension: "The Luminous Seeker", reveal: "**Your Cup (Emotional Durability & Self-Care)**: Crystal reflects high emotional sensitivity and transparency — you thrive when you honor your need for a gentle environment."),
                    ScenarioChoiceOption("A sturdy enameled camp cup — practical, unbreakable, and ready for the trail ahead", symbol: "Flame.fill", dimension: "The Clear-Eyed Navigator", reveal: "**Your Cup (Emotional Durability & Self-Care)**: An unbreakable trail cup mirrors pragmatic resilience and readiness for action.")
                ]),
                SelfDiscoveryQuestion("fw5", "5. At the edge of the clearing, you reach WATER. What is it and how do you cross?", dimension: "Water", options: [
                    ScenarioChoiceOption("A clear, singing mountain stream — you step across on smooth mossy stepping-stones", symbol: "drop.fill", dimension: "The Earth-Heart Healer", reveal: "**Your Water (Emotional Depth & Forward Momentum)**: Stepping stones across a clear stream show you navigate emotional transitions one mindful, grounded step at a time."),
                    ScenarioChoiceOption("A deep, mirror-still forest lake with a small wooden rowboat waiting at the dock", symbol: "sailboat.fill", dimension: "The Mystic Alchemist", reveal: "**Your Water (Emotional Depth & Forward Momentum)**: Rowing across a deep lake reflects willingness to explore profound emotional depths at your own pace."),
                    ScenarioChoiceOption("An arched stone footbridge spanning a lively, rushing river", symbol: "road.lanes", dimension: "The Clear-Eyed Navigator", reveal: "**Your Water (Emotional Depth & Forward Momentum)**: Choosing a stone bridge over a rushing river shows you combine strong emotional vitality with wise structural planning."),
                    ScenarioChoiceOption("A warm coastal cove where you wade right in and feel the water on your skin", symbol: "water.waves", dimension: "The Luminous Seeker", reveal: "**Your Water (Emotional Depth & Forward Momentum)**: Wading directly in reveals wholehearted immersion and courage to feel life directly.")
                ])
            ],
            isFunOrScenarioQuiz: true
        ),

        // 9. Match Your Mythic & Literary Character Archetype
        SelfDiscoveryAssessment(
            id: "mythic-archetype-12",
            title: "Match Your Mythic & Literary Character Archetype",
            subtitle: "Find out which classic story archetype and kindred literary characters match your personality",
            categoryBadge: "Character Match Quiz",
            symbol: "theatermasks.fill",
            estimatedMinutes: 3,
            clinicalFoundation: "Based on Carl Jung and Carol Pearson's narrative archetypes — revealing the story role you naturally inhabit and your kindred fictional/historical counterparts.",
            groundedInBooks: [
                "The Psychological Types — C. G. Jung",
                "Psychology's Grand Theorists — Amy Demorest"
            ],
            questions: [
                SelfDiscoveryQuestion("ma1", "1. If your life were an epic novel, what role do you naturally play in the fellowship?", dimension: "Role", options: [
                    ScenarioChoiceOption("The Keeper of Ancient Maps & Hidden Lore who sees the deeper pattern nobody else noticed", symbol: "book.closed.fill", dimension: "The Sage-Alchemist", reveal: "You bring wisdom, pattern recognition, and transformative insight to every crisis."),
                    ScenarioChoiceOption("The Fierce-Hearted Healer & Sanctuary Builder who keeps the company whole through the dark woods", symbol: "heart.shield.fill", dimension: "The Empathic Guardian", reveal: "You combine fierce loyalty with deep emotional and somatic care."),
                    ScenarioChoiceOption("The Horizon-Chaser & Trailblazer who refuses cages and discovers uncharted islands", symbol: "safari.fill", dimension: "The Free Explorer", reveal: "You breathe possibility and remind everyone that the story is bigger than the walls they know."),
                    ScenarioChoiceOption("The Poet-Artisan & Dream-Weaver who turns grief and wonder into unforgettable art", symbol: "wand.and.stars", dimension: "The Mythic Creator", reveal: "You translate the invisible emotional truths of the human experience into beauty.")
                ]),
                SelfDiscoveryQuestion("ma2", "2. Which magical tool or artifact would choose you?", dimension: "Artifact", options: [
                    ScenarioChoiceOption("A brass astrolabe and an inkwell that writes only what is true", symbol: "compass.drawing", dimension: "The Sage-Alchemist", reveal: "Your superpower is discernment — seeing truth beneath illusion."),
                    ScenarioChoiceOption("An ever-warm hearthstone and a cloak that shields travelers from storms", symbol: "flame.fill", dimension: "The Empathic Guardian", reveal: "Your superpower is co-regulation — creating a field of safety around you."),
                    ScenarioChoiceOption("A skeleton key that unlocks any locked door and boots that never tire", symbol: "key.fill", dimension: "The Free Explorer", reveal: "Your superpower is liberation — finding exits where others feel trapped."),
                    ScenarioChoiceOption("A silver lute or sketchbook whose drawings come alive at twilight", symbol: "paintbrush.pointed.fill", dimension: "The Mythic Creator", reveal: "Your superpower is symbolic alchemy — turning raw feeling into living form.")
                ]),
                SelfDiscoveryQuestion("ma3", "3. What secret dragon or shadow do you most often have to outwit?", dimension: "Dragon", options: [
                    ScenarioChoiceOption("The Dragon of Over-Analysis — getting lost in the tower of my own thoughts", symbol: "brain.head.profile", dimension: "The Sage-Alchemist", reveal: "Your growth edge is stepping down from the watchtower into the warm, messy present."),
                    ScenarioChoiceOption("The Dragon of Over-Carrying — trying to hold everyone else's sky on my shoulders", symbol: "person.2.fill", dimension: "The Empathic Guardian", reveal: "Your growth edge is letting yourself be held and setting down burdens that aren't yours."),
                    ScenarioChoiceOption("The Dragon of Restlessness — fearing that commitment or stillness will clip my wings", symbol: "wind", dimension: "The Free Explorer", reveal: "Your growth edge is discovering that deep roots can coexist with wide skies."),
                    ScenarioChoiceOption("The Dragon of Melancholy Perfectionism — feeling my inner vision is too fragile for a loud world", symbol: "cloud.moon.fill", dimension: "The Mythic Creator", reveal: "Your growth edge is sharing your voice imperfectly rather than hiding your light.")
                ]),
                SelfDiscoveryQuestion("ma4", "4. Where does your character go at the end of a long chapter to heal?", dimension: "Sanctuary", options: [
                    ScenarioChoiceOption("A high observatory overlooking the sea, with tea and centuries of star-charts", symbol: "sparkles", dimension: "The Sage-Alchemist", reveal: "Quiet perspective and deep knowledge restore your nervous system."),
                    ScenarioChoiceOption("A warm kitchen table surrounded by chosen family, laughter, and soup simmering", symbol: "cup.and.saucer.fill", dimension: "The Empathic Guardian", reveal: "Safe, reciprocal belonging is your deepest medicine."),
                    ScenarioChoiceOption("A ridge trail at sunrise with nothing but a pack and an open horizon", symbol: "mountain.2.fill", dimension: "The Free Explorer", reveal: "Movement, nature, and autonomy reset your spirit."),
                    ScenarioChoiceOption("A rain-tapped attic studio with journals, music, and a sleeping cat", symbol: "music.note", dimension: "The Mythic Creator", reveal: "Creative solitude and sensory beauty bring you back to yourself.")
                ])
            ],
            isFunOrScenarioQuiz: true
        ),

        // 10. Aesthetic & Inner Sanctuary Vibe Match
        SelfDiscoveryAssessment(
            id: "aesthetic-sanctuary",
            title: "Your Inner Sanctuary & Aesthetic Vibe Match",
            subtitle: "Curate your dream rainy Saturday and match your nervous system's ideal sensory aesthetic",
            categoryBadge: "Fun Aesthetic Quiz",
            symbol: "sparkles.rectangle.stack.fill",
            estimatedMinutes: 2,
            clinicalFoundation: "Environmental psychology meets somatic self-care: discovering the sensory textures, lighting, and rhythms that most rapidly signal safety to your nervous system.",
            groundedInBooks: [
                "The Witch's Book of Self-Care — Arin Murphy-Hiscock",
                "The Witch's Guide to Wellness — Krystle L. Jordan",
                "Essential Art Therapy Exercises — Leah Guzman"
            ],
            questions: [
                SelfDiscoveryQuestion("ae1", "1. It's a free Saturday with no obligations. Where do you wake up?", dimension: "Wake", options: [
                    ScenarioChoiceOption("A thatched woodland cottage with rain on the garden herbs and sourdough baking", symbol: "leaf.fill", dimension: "Woodland Cottagecore Sanctuary", reveal: "Earthy, tactile, botanical rhythms ground your body fastest."),
                    ScenarioChoiceOption("A walnut-paneled study with floor-to-ceiling books, cello music, and espresso", symbol: "books.vertical.fill", dimension: "Candlelit Dark Academia Study", reveal: "Depth, history, literature, and intellectual richness make you feel at home."),
                    ScenarioChoiceOption("A breezy cliffside room overlooking ocean waves, linen curtains, and salt air", symbol: "water.waves", dimension: "Coastal Lighthouse Minimalist", reveal: "Open horizons, water acoustics, and uncluttered space clear your mind."),
                    ScenarioChoiceOption("A glass greenhouse loft filled with monstera leaves, warm sun, and watercolors", symbol: "sun.max.fill", dimension: "Sunlit Botanical Conservatory", reveal: "Light, color, creative play, and living greenery recharge your energy.")
                ]),
                SelfDiscoveryQuestion("ae2", "2. Pick a sensory ritual for the afternoon:", dimension: "Ritual", options: [
                    ScenarioChoiceOption("Foraging rosemary and lavender, brewing tea, and tending a fireplace", symbol: "mug.fill", dimension: "Woodland Cottagecore Sanctuary", reveal: "Slow, hands-on herbal and hearth rituals soothe your vagus nerve."),
                    ScenarioChoiceOption("Writing in a leather fountain-pen journal while a thunderstorm rolls outside", symbol: "square.and.pencil", dimension: "Candlelit Dark Academia Study", reveal: "Expressive writing and storm-cozy focus turn your sensitivity into wisdom."),
                    ScenarioChoiceOption("Walking barefoot along wet sand collecting smooth sea-glass and breathing with the tide", symbol: "wind", dimension: "Coastal Lighthouse Minimalist", reveal: "Rhythmic bilateral movement by the water synchronizes your breath."),
                    ScenarioChoiceOption("Painting, rearranging flowers, and opening every window to a warm breeze", symbol: "paintpalette.fill", dimension: "Sunlit Botanical Conservatory", reveal: "Visual expression and fresh light lift you out of stagnation.")
                ]),
                SelfDiscoveryQuestion("ae3", "3. Choose the soundtrack and lighting for your evening:", dimension: "Evening", options: [
                    ScenarioChoiceOption("Beeswax candles, acoustic folk guitar, and a knitted blanket", symbol: "flame.fill", dimension: "Woodland Cottagecore Sanctuary", reveal: "Warm amber light and acoustic warmth signal evening safety."),
                    ScenarioChoiceOption("A green banker's lamp, Chopin nocturnes on vinyl, and rain on leaded glass", symbol: "music.quarternote.3", dimension: "Candlelit Dark Academia Study", reveal: "Low-contrast pools of light and minor-key beauty help you unwind."),
                    ScenarioChoiceOption("A distant lighthouse beam, rhythmic ocean surf, and cool moonlight", symbol: "moon.fill", dimension: "Coastal Lighthouse Minimalist", reveal: "Vast, quiet natural cadences let your busy thoughts dissolve."),
                    ScenarioChoiceOption("Fairy lights strung through indoor trees, lo-fi jazz, and warm chai", symbol: "sparkles", dimension: "Sunlit Botanical Conservatory", reveal: "Playful warmth and gentle rhythm keep your evening buoyant.")
                ])
            ],
            isFunOrScenarioQuiz: true
        ),

        // 11. Circadian Chronotype Animal Match (Lion, Bear, Wolf, Dolphin)
        SelfDiscoveryAssessment(
            id: "chronotype-animal",
            title: "Match Your Chronotype Animal (Lion, Bear, Wolf, Dolphin)",
            subtitle: "Discover your biological energy animal and your ideal daily flow for deep work, rest & creativity",
            categoryBadge: "Chronotype Match",
            symbol: "clock.badge.checkmark.fill",
            estimatedMinutes: 2,
            clinicalFoundation: "Based on circadian biology and sleep-wake chronotype science (Dr. Michael Breus & Morningness-Eveningness Questionnaire research).",
            groundedInBooks: [
                "Health Through Balance - An Introduction to Tibetan Medicine — Yeshi Donden",
                "The Body Keeps the Score — Bessel van der Kolk"
            ],
            questions: [
                SelfDiscoveryQuestion("ch1", "1. If you had no alarm clock and a completely free week, when would you naturally wake and feel sharpest?", dimension: "Wake", options: [
                    ScenarioChoiceOption("Up at dawn (5:30–6:30 AM) — my brain is crystal clear before the world wakes up", symbol: "sunrise.fill", dimension: "The Dawn Lion", reveal: "**Chronotype Rhythm**: Early peak focus (6 AM – 12 PM), ready to wind down by 9:30 PM."),
                    ScenarioChoiceOption("With the sun (7:00–8:00 AM) — I hit my best stride mid-morning through early afternoon", symbol: "sun.max.fill", dimension: "The Solar Bear", reveal: "**Chronotype Rhythm**: Steady solar wave (10 AM – 2 PM peak), sociable and balanced."),
                    ScenarioChoiceOption("Late morning (8:30–10:00 AM) — my creative fire truly ignites after sunset", symbol: "moon.stars.fill", dimension: "The Twilight Wolf", reveal: "**Chronotype Rhythm**: Creative surge in late afternoon and night (5 PM – 11 PM)."),
                    ScenarioChoiceOption("My sleep is light and variable — I wake wired-and-tired and get sudden bursts of focus mid-day", symbol: "waveform.path.ecg", dimension: "The Sensitive Dolphin", reveal: "**Chronotype Rhythm**: High-sensitivity nervous system that thrives with nervous-system down-regulation before bed.")
                ]),
                SelfDiscoveryQuestion("ch2", "2. When do you get your best creative or emotional breakthroughs?", dimension: "Peak", options: [
                    ScenarioChoiceOption("First thing in the quiet morning with a cup of coffee or tea", symbol: "cup.and.saucer.fill", dimension: "The Dawn Lion", reveal: "Schedule your most important therapeutic writing or planning before noon."),
                    ScenarioChoiceOption("Late morning or after a midday walk when my body is warmed up", symbol: "figure.walk", dimension: "The Solar Bear", reveal: "Pair a 10-minute afternoon breathing break to beat the 3 PM dip."),
                    ScenarioChoiceOption("At night when the house is quiet and nobody needs anything from me", symbol: "sparkles", dimension: "The Twilight Wolf", reveal: "Honor your evening creative genius while using a gentle 30-minute wind-down ritual."),
                    ScenarioChoiceOption("In sudden flashes once my anxious mind finally settles down", symbol: "bolt.heart.fill", dimension: "The Sensitive Dolphin", reveal: "Start with 3 minutes of Extended-Exhale breathing before diving into deep work.")
                ]),
                SelfDiscoveryQuestion("ch3", "3. What is your biggest challenge around rest and sleep?", dimension: "Sleep", options: [
                    ScenarioChoiceOption("Running out of social battery by 8:30 PM when evening events are just starting", symbol: "battery.25", dimension: "The Dawn Lion", reveal: "Protect your evening boundary guilt-free — your dawn hours are your superpower."),
                    ScenarioChoiceOption("Hitting an afternoon slump around 2–4 PM if I don't get fresh air", symbol: "cloud.sun.fill", dimension: "The Solar Bear", reveal: "A 15-minute non-sleep deep rest (body scan) at 2:30 PM restores your second wind."),
                    ScenarioChoiceOption("A world built for 8 AM meetings when my brain wants to write poetry at 11 PM", symbol: "moon.fill", dimension: "The Twilight Wolf", reveal: "Use morning sunlight and movement to anchor your rhythm without shaming your night-owl gifts."),
                    ScenarioChoiceOption("A light-sleeping sentinel brain that wakes at the smallest sound or thought", symbol: "ear.fill", dimension: "The Sensitive Dolphin", reveal: "Course 9 (Restorative Sleep & Calm Nights) in Stillpoint was built specifically for your nervous system.")
                ])
            ],
            isFunOrScenarioQuiz: true
        ),

        // 12. The 5 Connection & Appreciation Languages Quiz
        SelfDiscoveryAssessment(
            id: "love-appreciation",
            title: "Your Connection & Appreciation Language Match",
            subtitle: "Discover how you naturally give and receive care, safety, and appreciation in relationships",
            categoryBadge: "Relationship Quiz",
            symbol: "heart.text.square.fill",
            estimatedMinutes: 2,
            clinicalFoundation: "Explores the five relational channels through which human nervous systems co-regulate and experience felt appreciation.",
            groundedInBooks: [
                "The Complex PTSD Coping Skills Workbook — Tamara McClintock Greenberg",
                "Feel to Heal — Giten Tonkov"
            ],
            questions: [
                SelfDiscoveryQuestion("lv1", "1. After a really hard week, what gesture from someone close makes your shoulders drop with relief?", dimension: "Gesture", options: [
                    ScenarioChoiceOption("A heartfelt note or voice message telling me specifically what they appreciate and admire in me", symbol: "quote.bubble.fill", dimension: "Words of Soulful Affirmation", reveal: "Spoken and written truth directly counters your inner critic and anchors worth."),
                    ScenarioChoiceOption("Sitting together for two hours with phones off — undivided, unhurried presence", symbol: "clock.fill", dimension: "Undivided Quality Presence", reveal: "Shared attention is your purest signal of relational safety."),
                    ScenarioChoiceOption("Quietly taking a stressful task off my plate ('I handled dinner and the errands so you can rest')", symbol: "hands.sparkles.fill", dimension: "Acts of Devoted Care", reveal: "Practical support tells your nervous system you don't have to carry the world alone."),
                    ScenarioChoiceOption("A long, warm hug or sitting close on the couch without needing to say a word", symbol: "heart.fill", dimension: "Somatic Warmth & Touch", reveal: "Direct physical co-regulation releases oxytocin and quiets threat circuits."),
                    ScenarioChoiceOption("Bringing me a small, thoughtful token they saw and knew matched my exact taste", symbol: "gift.fill", dimension: "Thoughtful Symbolic Tokens", reveal: "Being remembered when you're not in the room makes you feel deeply seen.")
                ]),
                SelfDiscoveryQuestion("lv2", "2. How do you most naturally show someone that you love or care about them?", dimension: "Give", options: [
                    ScenarioChoiceOption("Writing them encouraging messages, poems, or naming their strengths out loud", symbol: "text.bubble.fill", dimension: "Words of Soulful Affirmation", reveal: "You are a natural verbal encourager and truth-mirror."),
                    ScenarioChoiceOption("Planning a meaningful walk, trip, or deep conversation together", symbol: "figure.2", dimension: "Undivided Quality Presence", reveal: "You offer the rare gift of full, distraction-free presence."),
                    ScenarioChoiceOption("Stepping in to fix problems, cook, organize, or make their day lighter", symbol: "wrench.and.screwdriver.fill", dimension: "Acts of Devoted Care", reveal: "Your care is embodied in reliable, tangible action."),
                    ScenarioChoiceOption("Offering a comforting hand on the shoulder, a big embrace, or cozy closeness", symbol: "hand.raised.fill", dimension: "Somatic Warmth & Touch", reveal: "You communicate safety through somatic warmth."),
                    ScenarioChoiceOption("Finding or crafting a meaningful book, song, or keepsake just for them", symbol: "sparkles", dimension: "Thoughtful Symbolic Tokens", reveal: "You curate symbols of affection that last.")
                ]),
                SelfDiscoveryQuestion("lv3", "3. What stings most when a relationship feels disconnected?", dimension: "Sting", options: [
                    ScenarioChoiceOption("Harsh criticism or going weeks without hearing kind, affirming words", symbol: "exclamationmark.bubble.fill", dimension: "Words of Soulful Affirmation", reveal: "Self-care practice: write yourself a Compassionate Letter in the Writing Studio."),
                    ScenarioChoiceOption("Being around someone who is physically there but distracted on their phone", symbol: "iphone.slash", dimension: "Undivided Quality Presence", reveal: "Self-care practice: give yourself 20 minutes of undivided Focus Mode presence daily."),
                    ScenarioChoiceOption("Feeling like I'm carrying 100% of the mental and practical load alone", symbol: "scalemass.fill", dimension: "Acts of Devoted Care", reveal: "Self-care practice: practice asking for one concrete piece of support this week."),
                    ScenarioChoiceOption("Physical distance or coldness when I'm hurting", symbol: "snowflake", dimension: "Somatic Warmth & Touch", reveal: "Self-care practice: use the Butterfly Hug or a weighted blanket for somatic self-soothing."),
                    ScenarioChoiceOption("Forgotten milestones or feeling like my unique tastes aren't noticed", symbol: "calendar.badge.exclamationmark", dimension: "Thoughtful Symbolic Tokens", reveal: "Self-care practice: curate a physical sanctuary shelf with objects that honor your journey.")
                ])
            ],
            isFunOrScenarioQuiz: true
        )
    ]

    // MARK: - Deterministic Psychometric & Scenario Scorer

    /// Scores an assessment given user ratings (`1...5` for Likert questions, or option index `0...N` for scenario choice questions).
    public static func score(
        assessment: SelfDiscoveryAssessment,
        answers: [String: Int]
    ) -> SelfDiscoveryResult {
        var totals: [String: Double] = [:]
        var counts: [String: Double] = [:]
        var scenarioReveals: [String] = []

        for q in assessment.questions {
            if !q.scenarioOptions.isEmpty {
                let pickedIdx = min(max(0, answers[q.id] ?? 0), q.scenarioOptions.count - 1)
                let chosen = q.scenarioOptions[pickedIdx]
                totals[chosen.dimensionKey, default: 0] += 5.0 * q.weight
                for opt in q.scenarioOptions {
                    counts[opt.dimensionKey] = max(counts[opt.dimensionKey] ?? 0, Double(assessment.questions.count) * 5.0)
                }
                if !chosen.revealMeaning.isEmpty {
                    scenarioReveals.append("- \(chosen.revealMeaning)")
                }
            } else {
                let val = Double(answers[q.id] ?? 3)
                totals[q.dimensionKey, default: 0] += val * q.weight
                counts[q.dimensionKey, default: 0] += 5.0 * q.weight
            }
        }

        let pairs: [DimensionScorePair] = totals.keys.sorted().map { key in
            let raw = totals[key] ?? 0
            let maxPossible = max(1.0, counts[key] ?? 10.0)
            let pct = Int(((raw / maxPossible) * 100.0).rounded())
            return DimensionScorePair(label: key, rawScore: raw, percentage: min(100, max(0, pct)))
        }.sorted { $0.rawScore > $1.rawScore }

        switch assessment.id {
        case "enneagram-9":
            let topNum = Int(pairs.first?.label ?? "9") ?? 9
            let profile = EnneagramTypeProfile.profile(for: topNum)
            let leftNeighbor = topNum == 1 ? 9 : topNum - 1
            let rightNeighbor = topNum == 9 ? 1 : topNum + 1
            let leftScore = totals["\(leftNeighbor)"] ?? 0
            let rightScore = totals["\(rightNeighbor)"] ?? 0
            let wingChoice = leftScore >= rightScore ? profile.wingA : profile.wingB

            let summary = """
            ### \(profile.title) · Dominant Wing: **\(wingChoice.label)**
            **Center of Intelligence**: \(profile.triad.rawValue)
            **Wing Flavor**: \(wingChoice.description)

            - **Core Desire**: \(profile.coreDesire)
            - **Core Vulnerability / Fear**: \(profile.coreFear)
            - **Somatic Triad Pattern**: \(profile.triad.somaticFocus)

            #### Dynamic Arrows (Integration & Stress)
            - **Growth / Integration Arrow (→ Type \(profile.integrationTarget))**: \(profile.integrationGrowthPractice)
            - **Stress / Overload Arrow (→ Type \(profile.disintegrationTarget))**: \(profile.disintegrationWarningSign)
            """
            let formattedPairs = pairs.map { p in
                let num = Int(p.label) ?? 1
                let prof = EnneagramTypeProfile.profile(for: num)
                return DimensionScorePair(label: "Type \(num): \(prof.title.replacingOccurrences(of: "Type \(num) · ", with: ""))", rawScore: p.rawScore, percentage: p.percentage)
            }
            return SelfDiscoveryResult(
                assessmentID: assessment.id,
                assessmentTitle: assessment.title,
                headlineResult: profile.title,
                subheadlineBadge: "\(wingChoice.label) · \(profile.triad.shortTitle)",
                summaryMarkdown: summary,
                dimensionScores: formattedPairs,
                enneagramTypeNumber: topNum,
                enneagramWingLabel: wingChoice.label,
                therapeuticPractices: [
                    profile.somaticPractice,
                    profile.integrationGrowthPractice,
                    "Try the linked writing protocol: \(WritingTemplates.template(profile.recommendedWritingTemplateID)?.title ?? "Values Compass")"
                ]
            )

        case "jungian-types":
            let e = totals["E"] ?? 0, i = totals["I"] ?? 0
            let n = totals["N"] ?? 0, s = totals["S"] ?? 0
            let f = totals["F"] ?? 0, t = totals["T"] ?? 0
            let p = totals["P"] ?? 0, j = totals["J"] ?? 0
            let code = "\(i >= e ? "I" : "E")\(n >= s ? "N" : "S")\(f >= t ? "F" : "T")\(j >= p ? "J" : "P")"
            let domFunction: String = {
                switch code {
                case "INFJ", "INTJ": return "Introverted Intuition (Ni) — Archetypal Foresight & Deep Pattern Synthesis"
                case "INFP", "ISFP": return "Introverted Feeling (Fi) — Deep Inner Values & Moral Authenticity"
                case "INTP", "ISTP": return "Introverted Thinking (Ti) — Structural Clarity & First-Principles Understanding"
                case "ISFJ", "ISTJ": return "Introverted Sensing (Si) — Embodied Memory, Continuity & Grounded Stewardship"
                case "ENFP", "ENTP": return "Extraverted Intuition (Ne) — Creative Possibility & Cross-Pollinating Vision"
                case "ENFJ", "ESFJ": return "Extraverted Feeling (Fe) — Relational Harmony & Empathic Co-Regulation"
                case "ENTJ", "ESTJ": return "Extraverted Thinking (Te) — Purposeful Organization & Decisive Architecture"
                default: return "Extraverted Sensing (Se) — Immediate Present-Moment Presence & Sensory Attunement"
                }
            }()
            let summary = """
            ### Jungian Orientation: **\(code)**
            **Dominant Cognitive Attitude**: \(domFunction)

            In C. G. Jung's *The Psychological Types* (indexed in your Stillpoint library), individuation is not about staying locked inside your dominant function — it is about honoring your natural gift while gently befriending your less-developed *inferior function* so your psyche moves toward wholeness.
            """
            return SelfDiscoveryResult(
                assessmentID: assessment.id,
                assessmentTitle: assessment.title,
                headlineResult: "Jungian Type: \(code)",
                subheadlineBadge: domFunction,
                summaryMarkdown: summary,
                dimensionScores: pairs,
                therapeuticPractices: [
                    "Read C. G. Jung's 'The Psychological Types' in the Book Reader to explore your dominant and auxiliary attitude.",
                    "Balance your preferred perception (\(n >= s ? "Intuition" : "Sensing")) by spending 3 minutes in its complement today."
                ]
            )

        case "big-five-ocean":
            let topTwo = pairs.prefix(2).map { "\($0.label) (\($0.percentage)%)" }.joined(separator: " · ")
            let summary = """
            ### Big Five (OCEAN) Profile
            **Highest Domains**: \(topTwo)

            - **Openness (\(pairs.first { $0.label == "Openness" }?.percentage ?? 50)%)**: Appreciation for imagination, symbolism, art, and psychological exploration.
            - **Conscientiousness (\(pairs.first { $0.label == "Conscientiousness" }?.percentage ?? 50)%)**: Intentional structure, follow-through, and self-organization.
            - **Extraversion (\(pairs.first { $0.label == "Extraversion" }?.percentage ?? 50)%)**: Outward social vitality vs. inward reflective restoration.
            - **Agreeableness (\(pairs.first { $0.label == "Agreeableness" }?.percentage ?? 50)%)**: Relational warmth, empathy, and cooperative trust.
            - **Emotional Sensitivity (\(pairs.first { $0.label == "Sensitivity" }?.percentage ?? 50)%)**: Depth of emotional and autonomic responsiveness.
            """
            return SelfDiscoveryResult(
                assessmentID: assessment.id,
                assessmentTitle: assessment.title,
                headlineResult: "Big Five Spectrum",
                subheadlineBadge: topTwo,
                summaryMarkdown: summary,
                dimensionScores: pairs,
                therapeuticPractices: [
                    "Leverage your top trait (\(pairs.first?.label ?? "Openness")) as a resource during challenging weeks.",
                    "Pair emotional sensitivity with daily coherent breathing or Pennebaker expressive writing."
                ]
            )

        case "stress-4f":
            let primary = pairs.first?.label ?? "Flight"
            let secondary = pairs.dropFirst().first?.label ?? "Fawn"
            let guidance: String = {
                switch primary {
                case "Fight":
                    return "**Fight (Protective Control & Boundaries)**: Under threat, your sympathetic nervous system mobilizes to protect boundaries and prevent helplessness. *Healing antidote*: Soften the jaw and hands (DBT Willing Hands), and notice the vulnerable fear or hurt underneath protective anger."
                case "Flight":
                    return "**Flight (Protective Motion & Perfectionism)**: Under threat, your system tries to outrun anxiety through doing, planning, or over-working. *Healing antidote*: Practice 2 minutes of safe stillness and extended-exhale breathing, reminding yourself that your worth does not depend on constant motion."
                case "Freeze":
                    return "**Freeze (Protective Conservation & Camouflage)**: Under overwhelm, your dorsal-vagal brake engages to conserve energy through numbness, fog, or retreat. *Healing antidote*: Use gentle upward activation — orienting to colors in the room, warm tea, and micro-steps without self-judgment."
                default:
                    return "**Fawn (Protective Appeasement & Over-Attunement)**: Under threat, your system seeks safety by merging with others' needs and smoothing conflict. *Healing antidote*: Practice the somatic boundary wall-push and check in with your own body before saying 'yes'."
                }
            }()
            let summary = """
            ### Primary Stress Response: **\(primary)** · Secondary: **\(secondary)** (Hybrid **\(primary)-\(secondary)**)
            \(guidance)

            Remember: every 4F response was an intelligent survival adaptation that helped you navigate an earlier environment.
            """
            return SelfDiscoveryResult(
                assessmentID: assessment.id,
                assessmentTitle: assessment.title,
                headlineResult: "\(primary)–\(secondary) Survival Pattern",
                subheadlineBadge: "Primary: \(primary) (\(pairs.first?.percentage ?? 0)%)",
                summaryMarkdown: summary,
                dimensionScores: pairs,
                therapeuticPractices: [
                    "Complete the 'Living with Complex PTSD' and 'Body Wisdom' course modules.",
                    "Use the IFS Parts & Inner-Critic Dialogue writing template to thank and unblend from your \(primary) protector."
                ]
            )

        case "attachment-ecr":
            let top = pairs.first?.label ?? "Secure"
            let titleMap: [String: String] = [
                "Secure": "Grounded / Earned Security Anchor",
                "Anxious": "Connection-Seeking (Attachment Vigilance)",
                "Avoidant": "Self-Reliant Protector (Autonomy-First)"
            ]
            let headline = titleMap[top] ?? top
            let summary = """
            ### Relational Compass: **\(headline)**
            Attachment patterns are **plastic, not permanent** — trauma-informed neuroscience shows that *earned security* grows through consistent self-compassion, somatic co-regulation, and clear boundaries.
            """
            return SelfDiscoveryResult(
                assessmentID: assessment.id,
                assessmentTitle: assessment.title,
                headlineResult: headline,
                subheadlineBadge: pairs.map { "\($0.label) \($0.percentage)%" }.joined(separator: " · "),
                summaryMarkdown: summary,
                dimensionScores: pairs,
                therapeuticPractices: [
                    "Try the 'Letter to Your Younger Self' reparenting protocol in the Writing Studio.",
                    "Map your Circles of Safety in Module 5 of the Complex PTSD course."
                ]
            )

        case "kokology-cube", "forest-walk":
            let topArchetype = pairs.first?.label ?? "Visionary & Transparent"
            let summary = """
            ### Subconscious Symbol Interpretation: **\(topArchetype)**
            Here is what each symbol you chose in **\(assessment.title)** reveals about your inner landscape right now:

            \(scenarioReveals.joined(separator: "\n\n"))
            """
            return SelfDiscoveryResult(
                assessmentID: assessment.id,
                assessmentTitle: assessment.title,
                headlineResult: topArchetype,
                subheadlineBadge: "\(assessment.categoryBadge) · \(assessment.questions.count) Symbols Decoded",
                summaryMarkdown: summary,
                dimensionScores: pairs,
                therapeuticPractices: [
                    "Turn your favorite symbol from this journey into a poem or fable in the Creative Writing Studio.",
                    "Sketch your scene in the Creative Healing (Art Therapy) course."
                ]
            )

        case "mythic-archetype-12":
            let topArch = pairs.first?.label ?? "The Sage-Alchemist"
            let kindredMap: [String: String] = [
                "The Sage-Alchemist": "Gandalf, Hermione Granger, Carl Jung, Ged (Earthsea), & Morpheus",
                "The Empathic Guardian": "Samwise Gamgee, Remus Lupin, Uncle Iroh (Avatar), & Anne Shirley",
                "The Free Explorer": "Aragorn, Elizabeth Bennet, Lyra Belacqua, & Snufkin (Moominvalley)",
                "The Mythic Creator": "Luna Lovegood, Jo March, Orpheus, & Howl Jenkins Pendragon"
            ]
            let kindred = kindredMap[topArch] ?? "Gandalf, Uncle Iroh, & Luna Lovegood"
            let summary = """
            ### Your Story Archetype: **\(topArch)**
            **Kindred Literary & Mythic Characters**: **\(kindred)**

            \(scenarioReveals.joined(separator: "\n\n"))
            """
            return SelfDiscoveryResult(
                assessmentID: assessment.id,
                assessmentTitle: assessment.title,
                headlineResult: topArch,
                subheadlineBadge: "Kindred Match: \(kindred)",
                summaryMarkdown: summary,
                dimensionScores: pairs,
                therapeuticPractices: [
                    "Write a third-person story starring your archetype in the Creative Writing Studio.",
                    "Explore Jung's 'The Psychological Types' in the Book Reader."
                ]
            )

        case "aesthetic-sanctuary", "chronotype-animal", "love-appreciation":
            let topMatch = pairs.first?.label ?? "Woodland Cottagecore Sanctuary"
            let summary = """
            ### Your Match: **\(topMatch)**
            \(scenarioReveals.joined(separator: "\n\n"))
            """
            return SelfDiscoveryResult(
                assessmentID: assessment.id,
                assessmentTitle: assessment.title,
                headlineResult: topMatch,
                subheadlineBadge: pairs.prefix(2).map { "\($0.label) (\($0.percentage)%)" }.joined(separator: " · "),
                summaryMarkdown: summary,
                dimensionScores: pairs,
                therapeuticPractices: [
                    "Incorporate one sensory cue from **\(topMatch)** into your daily Stillpoint regulation routine.",
                    "Save this profile to your Encrypted Journal to track how your needs evolve across seasons."
                ]
            )

        default:
            let top = pairs.first?.label ?? "Wind (rLung)"
            let summary = """
            ### Dominant Elemental Energy: **\(top)**
            Grounded in Dr. Yeshi Donden's *Health Through Balance: An Introduction to Tibetan Medicine* and Ven. Pa-Auk Sayadaw's *Mindfulness of Breathing & Four Elements Meditation*:
            - **Wind (rLung)**: Creative movement, breath, and nervous-system signaling. Balanced by warmth, routine, nourishing rest, and slow exhalations.
            - **Flame (mKhris-pa)**: Discernment, metabolic fire, and focus. Balanced by coolness, compassion, and releasing perfectionistic pressure.
            - **Earth-Water (Bad-kan)**: Stability, endurance, and grounding. Balanced by gentle movement, fresh air, and values-driven activation.
            """
            return SelfDiscoveryResult(
                assessmentID: assessment.id,
                assessmentTitle: assessment.title,
                headlineResult: "Elemental Balance: \(top)",
                subheadlineBadge: pairs.map { "\($0.label) \($0.percentage)%" }.joined(separator: " · "),
                summaryMarkdown: summary,
                dimensionScores: pairs,
                therapeuticPractices: [
                    "Read 'Health Through Balance' or 'Mindfulness of Breathing & Four Elements Meditation' in the Book Reader.",
                    "Practice 3 minutes of Coherent Breathing (5.5s in / 5.5s out) to harmonize rLung (Wind)."
                ]
            )
        }
    }
}

// MARK: - Personality Type Matchmaker (Kindred Characters, Ideal Compatibility & Soul-Book Match)

public struct PersonalityMatchProfile: Sendable, Hashable {
    public let signatureTitle: String
    public let kindredCharacters: [String]
    public let bestSoulAllies: String
    public let complementaryGrowthMatch: String
    public let relationalFrictionWatchOut: String
    public let matchedLibraryBookTitle: String
    public let matchedLibraryBookReason: String
    public let idealWeekendRitual: String
}

public enum PersonalityTypeMatchmaker {
    public static func buildMatchProfile(from results: [SelfDiscoveryResult]) -> PersonalityMatchProfile {
        let enneagramNum = results.first(where: { $0.enneagramTypeNumber != nil })?.enneagramTypeNumber ?? 4
        let jungCode = results.first(where: { $0.assessmentID == "jungian-types" })?.headlineResult.replacingOccurrences(of: "Jungian Type: ", with: "") ?? "INFJ"
        let mythic = results.first(where: { $0.assessmentID == "mythic-archetype-12" })?.headlineResult ?? "The Sage-Alchemist"
        let aesthetic = results.first(where: { $0.assessmentID == "aesthetic-sanctuary" })?.headlineResult ?? "Candlelit Dark Academia Study"
        let chrono = results.first(where: { $0.assessmentID == "chronotype-animal" })?.headlineResult ?? "The Twilight Wolf"

        switch enneagramNum {
        case 1, 8:
            return PersonalityMatchProfile(
                signatureTitle: "\(jungCode) · Type \(enneagramNum) · \(mythic)",
                kindredCharacters: [
                    "Uncle Iroh (Avatar: The Last Airbender) — Fierce strength tempered into tea, humour, and wisdom",
                    "Elizabeth Bennet / Aragorn — Principled integrity and protective loyalty",
                    "Marcus Aurelius — Stoic self-command paired with civic care"
                ],
                bestSoulAllies: "Enneagram Types 2, 6, & 9 (and warm NF/SF types) who honor your loyalty and invite your nervous system to soften its armor.",
                complementaryGrowthMatch: "Enneagram Type 7 & Type 4 spirits who bring spontaneous play, poetic ambiguity, and permission to rest without having to fix the world.",
                relationalFrictionWatchOut: "Power struggles or unspoken resentment when you carry 100% of the responsibility instead of expressing vulnerable needs early.",
                matchedLibraryBookTitle: "The Psychological Types — C. G. Jung",
                matchedLibraryBookReason: "Explores how strong judging/principled orientations achieve wholeness by befriending their playful, receptive counter-function.",
                idealWeekendRitual: "A morning hike in crisp air followed by an afternoon in a \(aesthetic.lowercased()) with zero obligations."
            )
        case 2, 4, 9:
            return PersonalityMatchProfile(
                signatureTitle: "\(jungCode) · Type \(enneagramNum) · \(mythic)",
                kindredCharacters: [
                    "Luna Lovegood & Samwise Gamgee — Radical emotional honesty and steadfast heart",
                    "Anne Shirley / Jo March — Deep symbolic imagination and fierce devotion to kindred spirits",
                    "Snufkin (Moominvalley) — Gentle poetic autonomy and harmony with nature"
                ],
                bestSoulAllies: "Enneagram Types 1, 5, & 9 (and INFJ / INFP / ENFP kindreds) who listen beneath the surface and treasure emotional and symbolic depth.",
                complementaryGrowthMatch: "Grounded Type 3 and Type 8 allies who champion your voice, encourage clear boundaries, and help turn your inner visions into tangible reality.",
                relationalFrictionWatchOut: "Self-forgetting (fawning/merging) to keep the peace, or retreating into hurt silence hoping others will read your mind.",
                matchedLibraryBookTitle: "The Witch's Book of Self-Care — Arin Murphy-Hiscock",
                matchedLibraryBookReason: "Combines sensory sanctuary-building, gentle boundaries, and restorative rituals tailored to empathic nervous systems.",
                idealWeekendRitual: "Honoring your **\(chrono)** rhythm inside a **\(aesthetic)** with tea, music, and creative writing."
            )
        default: // 3, 5, 6, 7
            return PersonalityMatchProfile(
                signatureTitle: "\(jungCode) · Type \(enneagramNum) · \(mythic)",
                kindredCharacters: [
                    "Gandalf / Hermione Granger — Deep pattern mastery and loyal guardianship",
                    "Ged (A Wizard of Earthsea) — Naming shadows to restore balance",
                    "Sherlock Holmes / Doctor Who — Endless curiosity and rapid synthesis under pressure"
                ],
                bestSoulAllies: "Enneagram Types 4, 8, & 9 (and INTJ / INTP / ENFP minds) who love deep late-night conversations while respecting your autonomy and space.",
                complementaryGrowthMatch: "Embodied Type 9 and Type 2 partners who anchor you in somatic warmth, present-moment ease, and heart-centered trust.",
                relationalFrictionWatchOut: "Retreating into over-analysis or busyness when emotions run high instead of staying grounded in the body.",
                matchedLibraryBookTitle: "Meditators Handbook — David Fontana",
                matchedLibraryBookReason: "Bridges Eastern and Western contemplative psychology with clear, structured techniques for quieting an active mind.",
                idealWeekendRitual: "An unhurried **\(chrono)** schedule exploring ideas and art inside a **\(aesthetic)**."
            )
        }
    }
}
