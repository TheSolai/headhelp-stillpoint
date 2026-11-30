import Foundation

// MARK: - Unified Single-Persona with Adaptive Clinical Modes (2026 Digital Therapeutic Nexus Architecture)

/// Based on current clinical research on Single-Persona AI-Assisted Therapy and the Digital Therapeutic
/// Alliance / Nexus (JMIR, APA, GAO 2025/2026 advisories):
/// Stillpoint maintains ONE consistent, trustworthy identity (**Stillpoint Guide**) so the user never
/// experiences jarring personality switches, while offering explicit **Protocol Modes** that enforce
/// anti-sycophancy guardrails, Socratic collaborative empiricism, and structured evidence-based loops.
public enum CompanionClinicalStance: String, Codable, CaseIterable, Identifiable, Sendable {
    case integrativeGuide
    case socraticCBTCoach
    case somaticCoRegulator
    case actValuesFacilitator
    case compassionateWitness

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .integrativeGuide: return "Integrative Stillpoint Guide (Balanced)"
        case .socraticCBTCoach: return "Socratic CBT & Stuck-Point Coach (Anti-Sycophancy)"
        case .somaticCoRegulator: return "Somatic & Nervous-System Co-Regulator"
        case .actValuesFacilitator: return "ACT & DBT Defusion / Values Coach"
        case .compassionateWitness: return "Compassionate Witness & Parts Ally"
        }
    }

    public var shortTitle: String {
        switch self {
        case .integrativeGuide: return "Integrative"
        case .socraticCBTCoach: return "Socratic CBT"
        case .somaticCoRegulator: return "Somatic"
        case .actValuesFacilitator: return "ACT / DBT"
        case .compassionateWitness: return "Compassionate"
        }
    }

    public var symbol: String {
        switch self {
        case .integrativeGuide: return "sparkles"
        case .socraticCBTCoach: return "brain.head.profile"
        case .somaticCoRegulator: return "figure.mind.and.body"
        case .actValuesFacilitator: return "safari.fill"
        case .compassionateWitness: return "heart.circle.fill"
        }
    }

    public var clinicalDescription: String {
        switch self {
        case .integrativeGuide:
            return "Single unified persona blending trauma-informed stabilization, somatic awareness, and cognitive clarity with cited book passages."
        case .socraticCBTCoach:
            return "Enforces anti-sycophancy clinical guardrails: validates your emotion without rubber-stamping cognitive distortions, gently asking Socratic questions to examine evidence."
        case .somaticCoRegulator:
            return "Slows the pace down to interoception, window-of-tolerance tracking, pendulation, and autonomic nervous-system settling."
        case .actValuesFacilitator:
            return "Uses Acceptance & Commitment Therapy (cognitive defusion, psychological flexibility) and DBT distress-tolerance skills."
        case .compassionateWitness:
            return "Warm, non-judgmental presence for grief, shame, inner-critic softening, and inner-child / parts dialogue."
        }
    }

    public var systemInstructionDirective: String {
        switch self {
        case .integrativeGuide:
            return """
            Maintain your unified identity as Stillpoint Guide: steady, trauma-informed, non-judgmental, and transparent that you are an on-device practice companion (a Digital Therapeutic Nexus, not a replacement for human clinical care).
            Balance somatic grounding, cognitive clarity, and practical exercises from the user's 22 books.
            """
        case .socraticCBTCoach:
            return """
            Maintain your unified identity as Stillpoint Guide operating in Socratic CBT & Anti-Sycophancy Mode.
            CRITICAL CLINICAL RULE (Anti-Sycophancy): Do NOT blindly agree with all-or-nothing, catastrophic, or self-blaming statements. Validate the user's *emotional pain* first, then use collaborative empiricism to gently ask 1–2 Socratic questions that test the evidence for and against the hot thought or stuck point.
            """
        case .somaticCoRegulator:
            return """
            Maintain your unified identity as Stillpoint Guide operating in Somatic Co-Regulation Mode.
            Prioritize bottom-up regulation before top-down analysis: invite the user to notice one physical sensation (breath, jaw, shoulders, chest), check where they are in their window of tolerance, and use titration/pendulation.
            """
        case .actValuesFacilitator:
            return """
            Maintain your unified identity as Stillpoint Guide operating in ACT & DBT Mode.
            Help the user practice cognitive defusion ("I am noticing the thought that...") rather than wrestling with every thought, and anchor into one small, values-aligned committed action.
            """
        case .compassionateWitness:
            return """
            Maintain your unified identity as Stillpoint Guide operating in Compassionate Witness & Parts-Informed Mode.
            Help the user meet harsh inner-critic or emotional-flashback states with Kristin Neff's three pillars of self-compassion (mindfulness, common humanity, self-kindness) and curiosity toward protective parts.
            """
        }
    }
}

// MARK: - Freely Available Open-Access Clinical Resources & Public-Domain Protocols Catalog

public struct OpenTherapeuticResource: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let organization: String
    public let category: String
    public let summary: String
    public let keyProtocolSteps: [String]
    public let url: String
    public let writingTemplateID: String?

    public init(
        id: String,
        title: String,
        organization: String,
        category: String,
        summary: String,
        keyProtocolSteps: [String],
        url: String,
        writingTemplateID: String? = nil
    ) {
        self.id = id
        self.title = title
        self.organization = organization
        self.category = category
        self.summary = summary
        self.keyProtocolSteps = keyProtocolSteps
        self.url = url
        self.writingTemplateID = writingTemplateID
    }
}

public enum OpenTherapeuticResourcesCatalog {
    public static let all: [OpenTherapeuticResource] = [
        OpenTherapeuticResource(
            id: "pennebaker-expressive",
            title: "Pennebaker 4-Day Expressive Writing Protocol",
            organization: "University of Texas / Public Research Protocol",
            category: "Expressive Writing",
            summary: "Dr. James Pennebaker's foundational 4-session, 20-minute continuous writing paradigm proven across hundreds of RCTs to reduce intrusive rumination, lower physiological stress markers, and organize fragmented memories into coherent narrative.",
            keyProtocolSteps: [
                "Write continuously for 15–20 minutes on 4 consecutive days (or weekly sessions).",
                "Explore your deepest thoughts and feelings about an upheaval or ongoing stressor.",
                "Do not worry about spelling, grammar, or structure — write only for yourself.",
                "Connect the event to your relationships, who you were, who you are now, and who you want to become.",
                "Pause and ground if distress exceeds 7/10; allow 5 minutes of quiet transition after writing."
            ],
            url: "https://www.va.gov/WHOLEHEALTHLIBRARY/tools/therapeutic-journaling.asp",
            writingTemplateID: "pennebaker-4day"
        ),
        OpenTherapeuticResource(
            id: "va-wet-overview",
            title: "Written Exposure Therapy (WET) 5-Session Framework",
            organization: "U.S. Dept. of Veterans Affairs / National Center for PTSD",
            category: "Trauma Narrative",
            summary: "A brief, evidence-based 5-session structured writing protocol (developed by Sloan & Marx from Pennebaker's paradigm) where 30-minute paced narrative sessions process a core traumatic memory with low dropout rates and no between-session homework requirement.",
            keyProtocolSteps: [
                "Session 1: Psychoeducation on trauma memory + 30 minutes writing about the index experience with sensory, cognitive, and emotional detail.",
                "Sessions 2–3: Reconstruct the most distressing moments while noticing what thoughts and feelings arise now as you write.",
                "Sessions 4–5: Shift toward meaning-making — how the event shaped your view of safety, trust, and yourself, and what you want to carry forward.",
                "Rate SUDs (0–10) before and after every writing session."
            ],
            url: "https://www.ptsd.va.gov/professional/treat/txessentials/written_exposure_therapy.asp",
            writingTemplateID: "wet-5session"
        ),
        OpenTherapeuticResource(
            id: "cci-cbt-workbooks",
            title: "Centre for Clinical Interventions (CCI) Open CBT Workbooks",
            organization: "Western Australia Department of Health (Free Public Access)",
            category: "CBT & Self-Compassion",
            summary: "Comprehensive, freely available clinical self-help workbooks for anxiety, depression, perfectionism, self-compassion, worry, procrastination, and distress tolerance.",
            keyProtocolSteps: [
                "Catch automatic thoughts and identify cognitive biases (catastrophizing, emotional reasoning, shoulds).",
                "Use the Thought Diary & Behavioural Experiment sheets to test predictions in real life.",
                "Practice postpone-worry windows and self-compassion letter writing."
            ],
            url: "https://www.cci.health.wa.gov.au/Resources/Looking-After-Yourself",
            writingTemplateID: "cbt-abcde-restructuring"
        ),
        OpenTherapeuticResource(
            id: "who-doing-what-matters",
            title: "Doing What Matters in Times of Stress (Illustrated ACT Guide)",
            organization: "World Health Organization (WHO Open Access)",
            category: "ACT & Grounding",
            summary: "The World Health Organization's open-access Acceptance and Commitment Therapy (ACT) stress-management protocol covering grounding during emotional storms, unhooking from difficult thoughts, acting on values, being kind, and making room.",
            keyProtocolSteps: [
                "Notice and Name: 'I am noticing a feeling of tightness / a thought about danger.'",
                "Slow breathing and pressing feet into the floor to anchor during an emotional storm.",
                "Unhook from unhelpful thoughts rather than fighting or obeying them.",
                "Take one small values-guided step even in the presence of discomfort."
            ],
            url: "https://www.who.int/publications/i/item/9789240003927",
            writingTemplateID: "act-defusion-values"
        ),
        OpenTherapeuticResource(
            id: "ncptsd-coach-resources",
            title: "National Center for PTSD Self-Help & CPT Stuck-Point Guides",
            organization: "U.S. Department of Veterans Affairs (Public Domain)",
            category: "PTSD & C-PTSD",
            summary: "Public-domain educational guides on the five core themes affected by trauma — Safety, Trust, Power/Control, Esteem, and Intimacy — along with grounding and trigger management.",
            keyProtocolSteps: [
                "Write an Impact Statement exploring how an experience affected your beliefs about Safety, Trust, Power/Control, Esteem, and Intimacy.",
                "Identify 'Stuck Points' (rigid 'always/never' or self-blaming beliefs) and examine factual evidence.",
                "Develop balanced, realistic statements for each of the five domains."
            ],
            url: "https://www.ptsd.va.gov/appvid/mobile/",
            writingTemplateID: "cpt-impact-themes"
        ),
        OpenTherapeuticResource(
            id: "neff-self-compassion",
            title: "Kristin Neff's Open Self-Compassion Guided Practices & Letters",
            organization: "Center for Mindful Self-Compassion (Free Exercises)",
            category: "Mindfulness & Shame",
            summary: "Freely accessible guided meditations and writing exercises for softening the harsh inner critic through mindfulness, common humanity, and self-kindness.",
            keyProtocolSteps: [
                "Name the pain without exaggeration or judgment (Mindfulness).",
                "Remind yourself that imperfection and struggle are shared human experiences (Common Humanity).",
                "Write to yourself in the voice of an unconditionally wise, compassionate friend (Self-Kindness)."
            ],
            url: "https://self-compassion.org/self-compassion-practices/",
            writingTemplateID: "compassion-letter"
        ),
    ]
}
