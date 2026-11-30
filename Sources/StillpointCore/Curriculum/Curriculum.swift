import Foundation

public struct BreathPattern: Hashable, Sendable {
    public let name: String
    public let inhale: Double
    public let holdIn: Double
    public let exhale: Double
    public let holdOut: Double
    public let cycles: Int
    public var cycleSeconds: Double { inhale + holdIn + exhale + holdOut }
    public var totalSeconds: Int { Int(cycleSeconds * Double(cycles)) }

    public static let coherent = BreathPattern(name: "Coherent breathing (5.5 / 5.5)", inhale: 5.5, holdIn: 0, exhale: 5.5, holdOut: 0, cycles: 12)
    public static let extendedExhale = BreathPattern(name: "Extended exhale (4 / 6)", inhale: 4, holdIn: 0, exhale: 6, holdOut: 0, cycles: 10)
    public static let box = BreathPattern(name: "Box breathing (4-4-4-4)", inhale: 4, holdIn: 4, exhale: 4, holdOut: 4, cycles: 6)
    public static let physiologicalSigh = BreathPattern(name: "Physiological sigh", inhale: 3, holdIn: 1, exhale: 7, holdOut: 0, cycles: 5)
    public static let belly = BreathPattern(name: "Gentle belly breathing (4 / 5)", inhale: 4, holdIn: 0, exhale: 5, holdOut: 1, cycles: 10)
}

public struct WorksheetField: Hashable, Sendable, Identifiable {
    public let id: String
    public let label: String
    public let hint: String
    public let multiline: Bool
    public init(_ id: String, _ label: String, hint: String = "", multiline: Bool = true) {
        self.id = id; self.label = label; self.hint = hint; self.multiline = multiline
    }
}

public enum StepKind: Hashable, Sendable {
    /// Psychoeducation text (markdown).
    case learn(String)
    /// Timed guided practice with ordered cues.
    case exercise(cues: [String], seconds: Int)
    /// Paced breathing animation.
    case breathing(BreathPattern)
    /// Single free-text reflection.
    case reflection(prompt: String, placeholder: String)
    /// Structured worksheet (e.g. a thought record).
    case worksheet(intro: String, fields: [WorksheetField])
    /// Drawing canvas with an art-therapy prompt.
    case art(prompt: String, tips: [String])
    /// Live passages pulled from the user's knowledge base, with citations.
    case library(query: String, intro: String)
    /// Tick-box checklist.
    case checklist(intro: String, items: [String])
}

public struct SessionStep: Hashable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let kind: StepKind
    public init(_ id: String, _ title: String, _ kind: StepKind) { self.id = id; self.title = title; self.kind = kind }

    public var symbol: String {
        switch kind {
        case .learn: return "book"
        case .exercise: return "figure.mind.and.body"
        case .breathing: return "wind"
        case .reflection: return "square.and.pencil"
        case .worksheet: return "list.bullet.rectangle"
        case .art: return "paintbrush.pointed"
        case .library: return "books.vertical"
        case .checklist: return "checklist"
        }
    }
}

public struct HomeworkTemplate: Hashable, Sendable {
    public let title: String
    public let instructions: String
    public let dueInDays: Int
    public let frequency: HomeworkAssignment.Frequency
    public let target: Int
    public init(_ title: String, _ instructions: String, dueInDays: Int = 7, frequency: HomeworkAssignment.Frequency = .daily, target: Int = 5) {
        self.title = title; self.instructions = instructions; self.dueInDays = dueInDays; self.frequency = frequency; self.target = target
    }
}

public struct CourseModule: Hashable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let summary: String
    public let minutes: Int
    public let steps: [SessionStep]
    public let homework: HomeworkTemplate?
    public init(id: String, title: String, summary: String, minutes: Int, steps: [SessionStep], homework: HomeworkTemplate?) {
        self.id = id; self.title = title; self.summary = summary; self.minutes = minutes; self.steps = steps; self.homework = homework
    }
}

public struct Course: Hashable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let framework: TherapeuticFramework
    public let overview: String
    public let groundedIn: [String]
    public let modules: [CourseModule]
    public var totalMinutes: Int { modules.reduce(0) { $0 + $1.minutes } }
}

public struct Exercise: Hashable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let framework: TherapeuticFramework
    public let minutes: Int
    public let summary: String
    public let steps: [String]
    public let tags: [String]
    public let breath: BreathPattern?
    public init(id: String, title: String, framework: TherapeuticFramework, minutes: Int, summary: String, steps: [String], tags: [String], breath: BreathPattern? = nil) {
        self.id = id; self.title = title; self.framework = framework; self.minutes = minutes; self.summary = summary
        self.steps = steps; self.tags = tags; self.breath = breath
    }
}

public enum Curriculum {
    public static var courses: [Course] { CourseLibrary.all }
    public static func course(_ id: String) -> Course? { courses.first { $0.id == id } }
    public static func module(_ courseID: String, _ moduleID: String) -> CourseModule? { course(courseID)?.modules.first { $0.id == moduleID } }

    public static var exercises: [Exercise] { ExerciseLibrary.all }
    public static func exercise(_ id: String) -> Exercise? { exercises.first { $0.id == id } }

    /// Picks the most relevant quick exercise for a message (keyword/tag overlap), used by the chat and recommender.
    public static func suggestExercise(for text: String, preferred: [TherapeuticFramework] = []) -> Exercise? {
        let terms = Set(TextTokenizer.terms(text))
        var best: (Exercise, Double)?
        for ex in exercises {
            let tagTerms = Set(ex.tags.flatMap { TextTokenizer.terms($0) })
            var score = Double(terms.intersection(tagTerms).count)
            if preferred.contains(ex.framework) { score += 0.5 }
            if score > (best?.1 ?? 0.4) { best = (ex, score) }
        }
        return best?.0
    }
}

// MARK: - Quick-access exercise toolkit

public enum ExerciseLibrary {
    public static let all: [Exercise] = [
        Exercise(id: "grounding-54321", title: "5-4-3-2-1 Grounding", framework: .traumaInformed, minutes: 4,
                 summary: "Use your senses to come back to the present when you feel flooded, anxious or far away.",
                 steps: ["Pause and let your feet rest on the floor.", "Name 5 things you can see — say them quietly or in your head.",
                         "Notice 4 things you can feel: the chair, your clothes, the air on your skin.", "Listen for 3 sounds, near and far.",
                         "Find 2 things you can smell (or two smells you like).", "Notice 1 thing you can taste, or take a sip of water.",
                         "Remind yourself: \"I am here, it is today, and I am safe enough right now.\""],
                 tags: ["anxious", "panic", "flashback", "dissociation", "overwhelmed", "spacey", "unreal", "trigger", "afraid", "scared"]),
        Exercise(id: "breath-extended-exhale", title: "Extended-Exhale Breathing", framework: .somatic, minutes: 3,
                 summary: "A longer out-breath signals safety to the nervous system and gently lowers arousal.",
                 steps: ["Sit comfortably and soften your shoulders.", "Breathe in through the nose for a count of 4.",
                         "Breathe out slowly through pursed lips for a count of 6.", "Repeat for about ten breaths, letting the exhale be unhurried.",
                         "Notice any change in your chest, belly or jaw."],
                 tags: ["anxious", "panic", "stress", "heart racing", "tense", "angry", "sleep", "breath", "breathe"], breath: .extendedExhale),
        Exercise(id: "body-scan-short", title: "Five-Minute Body Scan", framework: .somatic, minutes: 5,
                 summary: "Build interoception — the felt sense of your body — with curiosity rather than judgment.",
                 steps: ["Close your eyes or lower your gaze.", "Bring attention to your feet. What do you notice — warmth, pressure, tingling, nothing?",
                         "Move slowly up through legs, hips, belly, chest and back.", "Notice shoulders, arms, hands, then neck, jaw, face.",
                         "If you meet discomfort, name it gently (\"tightness\") and breathe around it.",
                         "If anything feels too intense, open your eyes and orient to the room. You are in charge."],
                 tags: ["numb", "disconnected", "body", "tension", "pain", "sleep", "restless", "sensation"]),
        Exercise(id: "butterfly-hug", title: "Butterfly Hug", framework: .somatic, minutes: 3,
                 summary: "Slow, alternating self-tapping that many people find soothing and organising.",
                 steps: ["Cross your arms over your chest so your fingertips rest below your collarbones.",
                         "Alternately tap left, right, left, right — slowly, like a heartbeat.", "Breathe naturally and notice what passes through.",
                         "Continue 1–2 minutes, then pause and notice how your body feels."],
                 tags: ["upset", "cry", "sad", "lonely", "comfort", "soothe", "self-soothe", "distress"]),
        Exercise(id: "thought-record-quick", title: "Quick Thought Check", framework: .cbt, minutes: 6,
                 summary: "Catch a painful automatic thought and look at it from a more balanced angle.",
                 steps: ["Write the situation in one sentence.", "What went through your mind? Write the hottest thought.",
                         "Rate how strongly you believe it (0–100%).", "What evidence supports it? What doesn't fit?",
                         "Is this a thinking trap — all-or-nothing, mind-reading, catastrophising, should statements?",
                         "Write a more balanced thought and re-rate your belief in the original one."],
                 tags: ["thought", "worry", "always", "never", "fault", "stupid", "failure", "should", "blame", "catastrophe", "think"]),
        Exercise(id: "self-compassion-break", title: "Self-Compassion Break", framework: .mindfulness, minutes: 3,
                 summary: "Meet a hard moment with mindfulness, common humanity and kindness.",
                 steps: ["Acknowledge: \"This is a moment of suffering.\" (or \"This hurts.\")",
                         "Remember common humanity: \"Struggle is part of being human. I'm not alone in this.\"",
                         "Place a hand on your heart or another comforting spot.", "Offer yourself kindness: \"May I be gentle with myself right now.\"",
                         "Find the words you'd offer a dear friend, and offer them to yourself."],
                 tags: ["shame", "ashamed", "guilt", "critic", "hate myself", "worthless", "failure", "self-criticism", "blame"]),
        Exercise(id: "safe-place", title: "Calm/Safe Place Imagery", framework: .traumaInformed, minutes: 6,
                 summary: "Create an inner refuge you can return to when you need steadiness.",
                 steps: ["Bring to mind a place — real or imagined — where you feel calm and safe enough.",
                         "Notice what you see: colours, light, shapes.", "Notice sounds, temperature, textures and smells.",
                         "Notice where in your body you feel the calm.", "Give the place a cue word.",
                         "Practise returning by saying the cue word and taking a slow breath."],
                 tags: ["unsafe", "fear", "afraid", "nightmare", "sleep", "calm", "safety", "anxious"]),
        Exercise(id: "container", title: "Container Exercise", framework: .traumaInformed, minutes: 5,
                 summary: "Set distressing material aside, on purpose, until a better time to work with it.",
                 steps: ["Imagine a strong container — a vault, a chest, a jar with a lid.", "Picture placing the distressing memories, images or worries inside.",
                         "Close it securely. Notice how it locks or seals.", "Decide where it is kept — somewhere you choose.",
                         "Remind yourself you can open it later, with support, when you're ready."],
                 tags: ["intrusive", "memories", "flashback", "rumination", "can't stop thinking", "overwhelmed", "nightmare"]),
        Exercise(id: "pmr", title: "Progressive Muscle Relaxation", framework: .somatic, minutes: 8,
                 summary: "Tense and release muscle groups to discharge stored tension and learn the difference.",
                 steps: ["Make fists and squeeze for 5 seconds… then release for 10 seconds.", "Shrug shoulders to your ears… hold… let them drop.",
                         "Scrunch your face… hold… soften.", "Tighten your stomach… hold… release.", "Press your feet into the floor… hold… let go.",
                         "Scan the body and notice the after-sensation of release."],
                 tags: ["tense", "tension", "sleep", "stress", "jaw", "shoulders", "headache", "pain"]),
        Exercise(id: "orienting", title: "Orienting to Safety", framework: .somatic, minutes: 3,
                 summary: "Let your eyes and head slowly explore the room, telling your nervous system it's safe now.",
                 steps: ["Let your head and eyes move slowly, looking around the room.", "Let your gaze land on things that are pleasant or neutral.",
                         "Notice the exits, the light, the edges of the space.", "Notice any spontaneous breath, sigh or yawn — signs of settling.",
                         "Return attention to your body and notice what has changed."],
                 tags: ["hypervigilant", "jumpy", "on edge", "startle", "unsafe", "trigger", "panic"]),
        Exercise(id: "feelings-color-map", title: "Feelings Colour Map", framework: .artTherapy, minutes: 10,
                 summary: "Draw an outline of a body and use colours and shapes to show where feelings live.",
                 steps: ["Open the sketch pad and draw a simple body outline (a gingerbread shape is perfect).",
                         "Choose a colour for each feeling you notice today.", "Colour or mark where you feel each one in your body.",
                         "There is no right way — scribbles, dots and lines all count.", "Afterward, write one sentence about what you notice."],
                 tags: ["confused", "mixed", "feelings", "creative", "express", "art", "draw", "numb"]),
        Exercise(id: "rain", title: "RAIN for Difficult Emotions", framework: .mindfulness, minutes: 6,
                 summary: "Recognise, Allow, Investigate with kindness, Nurture.",
                 steps: ["Recognise what is happening: \"Anxiety is here.\"", "Allow it to be here for a moment, without fixing it.",
                         "Investigate gently: Where is it in the body? What does it need?", "Nurture: offer a kind gesture or phrase to the part of you that hurts."],
                 tags: ["emotion", "angry", "sad", "anxious", "grief", "hurt", "overwhelmed", "lonely"]),
        Exercise(id: "behavioral-activation", title: "One Small Valued Action", framework: .cbt, minutes: 5,
                 summary: "When mood is low, action often comes before motivation. Pick one small, doable, meaningful step.",
                 steps: ["Name one value (connection, health, creativity, kindness…).", "Choose a 5–10 minute action linked to it.",
                         "Schedule a time today.", "Do it, then rate mood before/after (1–10).", "Notice what changed — even a little counts."],
                 tags: ["depressed", "low", "unmotivated", "stuck", "bed", "tired", "empty", "nothing", "sad", "lonely"]),
        Exercise(id: "emotional-flashback-steps", title: "Emotional Flashback First-Aid", framework: .complexPTSD, minutes: 5,
                 summary: "Recognise an emotional flashback and help your younger self feel the safety of now.",
                 steps: ["Say to yourself: \"I'm having a flashback. These are old feelings.\"", "Remind yourself: \"I feel afraid, but I am not in danger now.\"",
                         "Own your adult right to boundaries: \"I am an adult with choices and allies.\"", "Speak kindly to the frightened younger part of you.",
                         "Ground with your senses and slow breathing.", "Notice the inner critic and decline its exaggerations.", "Be patient — flashbacks pass."],
                 tags: ["flashback", "small", "young", "child", "shame", "abandoned", "rejection", "triggered", "panic", "critic"]),
        Exercise(id: "physiological-sigh", title: "Physiological Sigh", framework: .somatic, minutes: 2,
                 summary: "Two quick inhales through the nose followed by one long, slow exhale through the mouth to rapidly offload CO2 and slow heart rate.",
                 steps: ["Take a deep inhale through your nose until your lungs feel about 80% full.",
                         "Without exhaling, take one short second 'top-up' sip of air through your nose to fully inflate the alveoli.",
                         "Exhale slowly and completely through your mouth for 6–7 seconds.",
                         "Repeat 3 to 5 times, then let your breathing return to its natural rhythm."],
                 tags: ["panic", "sigh", "stress", "heart", "adrenaline", "nightmare", "acute"], breath: .physiologicalSigh),
    ]
}
