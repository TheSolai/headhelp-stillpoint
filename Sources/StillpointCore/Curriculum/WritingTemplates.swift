import Foundation

public struct WritingPrompt: Hashable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let prompt: String
    public let guidance: String
    public let suggestedWords: Int
    public let suggestedMinutes: Int

    public init(_ id: String, _ title: String, _ prompt: String, _ guidance: String = "", words: Int = 150, minutes: Int = 15) {
        self.id = id
        self.title = title
        self.prompt = prompt
        self.guidance = guidance
        self.suggestedWords = words
        self.suggestedMinutes = minutes
    }
}

public struct WritingMilestone: Hashable, Sendable, Identifiable {
    public var id: String { title }
    public let afterPrompt: Int
    public let title: String
    public let message: String
}

public struct WritingTemplate: Hashable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let framework: TherapeuticFramework
    public let symbol: String
    public let introduction: String
    public let safetyNote: String?
    public let prompts: [WritingPrompt]
    public let milestones: [WritingMilestone]
    public let closingReflections: [String]
    public let checkInDistress: Bool
    public let recommendedSessionMinutes: Int
    public let protocolSource: String

    public init(
        id: String,
        title: String,
        subtitle: String,
        framework: TherapeuticFramework,
        symbol: String,
        introduction: String,
        safetyNote: String?,
        prompts: [WritingPrompt],
        milestones: [WritingMilestone],
        closingReflections: [String],
        checkInDistress: Bool,
        recommendedSessionMinutes: Int = 20,
        protocolSource: String = "Evidence-Based Clinical Protocol"
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.framework = framework
        self.symbol = symbol
        self.introduction = introduction
        self.safetyNote = safetyNote
        self.prompts = prompts
        self.milestones = milestones
        self.closingReflections = closingReflections
        self.checkInDistress = checkInDistress
        self.recommendedSessionMinutes = recommendedSessionMinutes
        self.protocolSource = protocolSource
    }
}

public enum WritingTemplates {
    public static func template(_ id: String) -> WritingTemplate? { all.first { $0.id == id } }

    public static let all: [WritingTemplate] = [
        // 1. Paced Trauma Narrative
        WritingTemplate(
            id: "story-safely", title: "Your Story, Safely Told", subtitle: "A paced trauma narrative",
            framework: .traumaInformed, symbol: "book.closed",
            introduction: "Writing about difficult experiences in a structured, paced way can help the brain file memories as *past*. This project moves slowly: first your strengths and life before, then the experience in small doses, then meaning and the present.",
            safetyNote: "Only write what feels manageable. Check your distress before and after each prompt; if it goes above 7/10, pause and use a grounding exercise. Consider doing this alongside a therapist.",
            prompts: [
                WritingPrompt("ss1", "Before", "Describe who you were, and what your life was like, before the difficult experience. Include something you liked about yourself.", "Start with safety and context.", words: 200),
                WritingPrompt("ss2", "Resources", "Who or what helped you survive — people, places, inner qualities, pets, music?", "Name every resource, big or small."),
                WritingPrompt("ss3", "The outline", "Write a brief outline of what happened, as if writing headlines — just facts, no detail yet.", "Keep it short. You decide how much to share.", words: 120),
                WritingPrompt("ss4", "One part, gently", "Choose one part of the experience and write about it in a little more detail, including what you noticed in your body. Stop whenever you need to.", "Pendulate: pause and look around the room between paragraphs.", words: 250),
                WritingPrompt("ss5", "What I told myself", "What did you believe about yourself, others or the world because of what happened?", "These may be stuck points worth examining."),
                WritingPrompt("ss6", "A wiser view", "Looking back with the knowledge and compassion you have now, what would you say about those beliefs?", "What would you tell a friend?"),
                WritingPrompt("ss7", "Since then", "How have you changed, coped, or grown since? What are you proud of?", "Survival is an achievement.", words: 200),
                WritingPrompt("ss8", "Now and next", "Describe your life now and one hope for the future.", "End in the present, grounded."),
            ],
            milestones: [
                WritingMilestone(afterPrompt: 2, title: "Foundations laid", message: "You've written about who you are and what sustains you — the ground everything else rests on."),
                WritingMilestone(afterPrompt: 4, title: "Courage", message: "You approached the hardest material at your own pace. Take a moment to orient and breathe."),
                WritingMilestone(afterPrompt: 6, title: "New perspective", message: "You've begun to look at old beliefs with new eyes."),
                WritingMilestone(afterPrompt: 8, title: "Story complete", message: "You've told your story from beginning to now. It is part of you — not all of you."),
            ],
            closingReflections: ["How do you feel having written your story?", "What do you want to remember from this process?"],
            checkInDistress: true,
            recommendedSessionMinutes: 20,
            protocolSource: "Phase-Oriented Trauma Narrative"),

        // 2. Pennebaker 4-Day Expressive Writing
        WritingTemplate(
            id: "pennebaker-4day", title: "Pennebaker 4-Day Expressive Writing", subtitle: "20-minute continuous emotional disclosure protocol",
            framework: .mindfulness, symbol: "timer",
            introduction: "Developed by Dr. James Pennebaker, this classic 4-session, 20-minute expressive writing protocol helps translate raw, unorganized emotional experiences into language — reducing rumination and physiological stress load.",
            safetyNote: "Rule of thumb: if you feel you will become overwhelmed writing about a particular topic today, choose a more manageable topic or stop early and ground yourself.",
            prompts: [
                WritingPrompt("pw1", "Day 1: Deepest Thoughts & Feelings", "For the next 20 minutes, write continuously about your deepest thoughts and feelings surrounding an important emotional challenge or upheaval in your life. Don't worry about grammar or spelling — just keep your pen/fingers moving.", "Use the 20-minute Focus Mode timer. Explore how this experience relates to your life right now.", words: 350, minutes: 20),
                WritingPrompt("pw2", "Day 2: Unspoken Emotions & Connections", "Continue writing for 20 minutes about the experience or shift to a deeper layer. How has this connected to your relationships, your childhood, or the person you want to become?", "Notice where you hold back, and gently name both the emotion and the bodily sensation.", words: 350, minutes: 20),
                WritingPrompt("pw3", "Day 3: Shifting Perspective", "As you write today for 20 minutes, explore how your understanding of this event is shifting. What parts still hurt, and what parts are beginning to make sense in context?", "Try looking at the experience both from inside your own shoes and from a compassionate observer's vantage point.", words: 350, minutes: 20),
                WritingPrompt("pw4", "Day 4: Wrapping Up & Meaning Ahead", "In your final 20-minute session, tie everything together. What is the story of how you got through this, what have you learned about yourself, and what do you want to carry forward from here?", "Acknowledge the work you have done over these four sessions.", words: 350, minutes: 20),
                WritingPrompt("pw5", "Post-Protocol Reflection", "Looking back across your four days of writing, how have your thoughts, body tension, or perspective shifted since Day 1?", "A brief 5-minute synthesis to close the container.", words: 140, minutes: 10),
            ],
            milestones: [
                WritingMilestone(afterPrompt: 1, title: "Container opened", message: "You completed Day 1 of continuous expressive disclosure."),
                WritingMilestone(afterPrompt: 3, title: "Perspective shifting", message: "Three sessions complete — research shows narrative coherence typically emerges around Day 3."),
                WritingMilestone(afterPrompt: 5, title: "4-Day Protocol Complete", message: "You've completed the full Pennebaker Expressive Writing cycle."),
            ],
            closingReflections: ["What shifted between Day 1 and Day 4?", "What is one kind thing you can do for your body after completing this cycle?"],
            checkInDistress: true,
            recommendedSessionMinutes: 20,
            protocolSource: "Pennebaker & Beall Expressive Writing Paradigm (VA Whole Health)"),

        // 3. Written Exposure Therapy (WET) 5-Session Framework
        WritingTemplate(
            id: "wet-5session", title: "Written Exposure Therapy (WET) 5-Session Framework", subtitle: "Structured 30-minute narrative & meaning integration",
            framework: .traumaInformed, symbol: "doc.text.magnifyingglass",
            introduction: "Adapted from the VA / National Center for PTSD Written Exposure Therapy (Sloan & Marx) framework, these five structured 30-minute sessions guide you from sensory reconstruction of a single target event toward cognitive and emotional integration.",
            safetyNote: "Rate your SUDs (0–10) before and after each 30-minute session. Do not rush; allow 10 minutes of calm grounding after each session.",
            prompts: [
                WritingPrompt("wet1", "Session 1: Entering the Memory", "Write about the single target experience in detail for 30 minutes. Include what happened, what you saw, heard, and felt in your body, and the thoughts running through your mind at the time.", "Focus on one specific event rather than many events at once. Pause to orient if SUDs reach 8/10.", words: 400, minutes: 30),
                WritingPrompt("wet2", "Session 2: The Most Distressing Moment", "Continue writing about the experience, focusing especially on the moments that still carry the strongest emotional charge. What are you feeling right now as you write this?", "Allow yourself to notice emotions without judging them or pushing them away.", words: 400, minutes: 30),
                WritingPrompt("wet3", "Session 3: Unfinished Details & Meaning", "Revisit the narrative. Are there moments you previously glossed over or avoided? Write about them and begin exploring what the event made you believe about yourself or your safety.", "Notice any difference in how your body responds today compared to Session 1.", words: 400, minutes: 30),
                WritingPrompt("wet4", "Session 4: How It Shaped My Life", "Focus today on the impact: how has this event affected the way you view your life, your relationships, and your sense of control? Which beliefs from that day still serve you, and which hold you back?", "Bridge from the memory in the past to the meanings you carry in the present.", words: 350, minutes: 30),
                WritingPrompt("wet5", "Session 5: Looking Forward & Closure", "In this final 30-minute session, reflect on how the memory fits into the larger arc of your life now. What do you want to take with you into the future, and what are you ready to leave in the past?", "End by naming three anchors in your present life.", words: 350, minutes: 30),
            ],
            milestones: [
                WritingMilestone(afterPrompt: 1, title: "Session 1 Complete", message: "You faced the narrative directly for the first time."),
                WritingMilestone(afterPrompt: 3, title: "Midpoint Integration", message: "Three sessions complete — habituation and emotional processing are underway."),
                WritingMilestone(afterPrompt: 5, title: "5-Session WET Complete", message: "You completed all five Written Exposure sessions."),
            ],
            closingReflections: ["How did your SUDs distress ratings change from Session 1 to Session 5?", "What does your present-day self know now that you didn't know then?"],
            checkInDistress: true,
            recommendedSessionMinutes: 30,
            protocolSource: "VA / National Center for PTSD — Written Exposure Therapy (Sloan & Marx)"),

        // 4. CPT Impact Statement & Five Themes
        WritingTemplate(
            id: "cpt-impact-themes", title: "CPT Impact Statement & Five Themes", subtitle: "Safety, Trust, Power/Control, Esteem & Intimacy",
            framework: .cbt, symbol: "scalemass",
            introduction: "Inspired by Cognitive Processing Therapy (CPT), this structured workbook helps you write an initial Impact Statement, identify 'Stuck Points' across the five core trauma themes (Safety, Trust, Power/Control, Esteem, Intimacy), and craft a revised, balanced Impact Statement.",
            safetyNote: "Remember the anti-sycophancy rule: feelings are always valid, while thoughts and stuck points can be gently examined against factual evidence.",
            prompts: [
                WritingPrompt("cpt1", "Initial Impact Statement", "Write why you believe this difficult event happened and how it has affected your beliefs about yourself, other people, and the world.", "Write honestly without censoring — this will help surface stuck points.", words: 250, minutes: 20),
                WritingPrompt("cpt2", "Theme 1: Safety", "How did your experience affect your beliefs about your physical or emotional safety (or the safety of people you care about)? What is a more balanced, evidence-based view today?", "Look for 'never safe' or 'always in danger' stuck points.", words: 180, minutes: 15),
                WritingPrompt("cpt3", "Theme 2: Trust", "How has this affected your trust in your own judgment and your trust in other people? Is trust all-or-nothing, or can it exist on a spectrum?", "Consider degrees of trust for different people and situations.", words: 180, minutes: 15),
                WritingPrompt("cpt4", "Theme 3: Power & Control", "Where do you feel powerless or feel you must control everything to stay safe? What aspects of your life are genuinely within your influence today?", "Distinguish between total control and realistic influence.", words: 180, minutes: 15),
                WritingPrompt("cpt5", "Theme 4: Esteem", "What harsh judgments or blame have you carried about your own worth or others' worth? What factual evidence contradicts self-blame or shame?", "Evaluate the difference between hindsight bias and what you actually knew or could do at the time.", words: 180, minutes: 15),
                WritingPrompt("cpt6", "Theme 5: Intimacy & Connection", "How has this affected your closeness with others and your ability to comfort yourself when alone? What is one safe step toward connection?", "Include both emotional closeness with others and self-intimacy.", words: 180, minutes: 15),
                WritingPrompt("cpt7", "Revised Impact Statement", "Now rewrite your Impact Statement from where you stand today. What do you believe now about why it happened, and what do you believe about your Safety, Trust, Power, Esteem, and Intimacy?", "Compare this with Prompt 1 to see how your thinking has evolved.", words: 250, minutes: 20),
            ],
            milestones: [
                WritingMilestone(afterPrompt: 1, title: "Impact Baseline", message: "You articulated your starting Impact Statement and surfaced key beliefs."),
                WritingMilestone(afterPrompt: 4, title: "Core Themes Examined", message: "You've worked through Safety, Trust, and Power/Control."),
                WritingMilestone(afterPrompt: 7, title: "Revised Impact Complete", message: "You have authored a balanced, evidence-grounded Revised Impact Statement."),
            ],
            closingReflections: ["Which stuck point shifted the most between your first and final Impact Statement?"],
            checkInDistress: true,
            recommendedSessionMinutes: 20,
            protocolSource: "NCPTSD Cognitive Processing Therapy (Resick, Monson & Chard)"),

        // 5. CBT ABCDE Cognitive Restructuring & Behavioral Experiment
        WritingTemplate(
            id: "cbt-abcde-restructuring", title: "CBT ABCDE Restructuring & Experiment", subtitle: "Dispute cognitive distortions & design a real-world test",
            framework: .cbt, symbol: "brain.head.profile",
            introduction: "Based on the Centre for Clinical Interventions (CCI) and Beckian CBT thought-diary protocols, this template walks you through the A-B-C-D-E loop and helps you design a concrete behavioral experiment.",
            safetyNote: nil,
            prompts: [
                WritingPrompt("abc1", "A — Activating Event", "Describe the trigger situation objectively — as a camera would record it (who, what, when, where), separating facts from interpretations.", "Just the observable facts.", words: 120, minutes: 10),
                WritingPrompt("abc2", "B — Beliefs & Hot Thought", "What went through your mind? Underline the single 'Hot Thought' that carries the strongest emotional charge, and rate how strongly you believe it (0–100%).", "Name any thinking traps (catastrophizing, mind-reading, all-or-nothing, emotional reasoning).", words: 150, minutes: 10),
                WritingPrompt("abc3", "C — Consequences (Emotion, Body, Action)", "What emotions did you feel (0–100%), what happened in your body, and what did you do (or avoid doing) as a result?", "Link the thought directly to the emotional and behavioral consequence.", words: 140, minutes: 10),
                WritingPrompt("abc4", "D — Disputation & Collaborative Empiricism", "List the factual evidence that supports the Hot Thought, and then list all factual evidence that contradicts or complicates it. What alternative explanation exists?", "Ask: Would this hold up in a court of law? What would I tell a close friend?", words: 220, minutes: 15),
                WritingPrompt("abc5", "E — Effective New Belief & Behavioral Experiment", "Write a balanced, realistic alternative thought (and re-rate your belief 0–100%). Then design one small real-world experiment you can try this week to test the new belief.", "Make the behavioral experiment small, safe, and observable.", words: 180, minutes: 15),
            ],
            milestones: [
                WritingMilestone(afterPrompt: 2, title: "Hot Thought Caught", message: "You separated the activating event from the automatic belief."),
                WritingMilestone(afterPrompt: 5, title: "Restructured & Testable", message: "You disputed the distortion and designed a real-world experiment."),
            ],
            closingReflections: ["How much did your original emotional intensity drop after writing the balanced thought?"],
            checkInDistress: false,
            recommendedSessionMinutes: 15,
            protocolSource: "CCI Open CBT Workbooks & Beck Cognitive Therapy"),

        // 6. ACT Cognitive Defusion & Values Action (WHO Doing What Matters)
        WritingTemplate(
            id: "act-defusion-values", title: "ACT Unhooking & Committed Action", subtitle: "WHO 'Doing What Matters' stress-resilience protocol",
            framework: .mindfulness, symbol: "anchor",
            introduction: "Grounded in Acceptance & Commitment Therapy (ACT) and the World Health Organization's open-access guide *Doing What Matters in Times of Stress*, this project teaches you to 'unhook' from difficult thoughts, make room for feelings, and take values-guided steps.",
            safetyNote: nil,
            prompts: [
                WritingPrompt("act1", "The Hook", "What difficult thoughts, worries, or painful memories have been 'hooking' your attention lately? When you are hooked by them, how does your behavior change?", "When hooked, we often pull away from people or do things that make life smaller.", words: 160, minutes: 15),
                WritingPrompt("act2", "Notice and Name (Defusion)", "Rewrite your top two hooking thoughts three times: first as raw statement ('I am failing'), second as 'I am having the thought that…', and third as 'I am noticing my mind telling me the familiar story that…'. What shifts?", "This creates psychological distance between YOU and the thought.", words: 180, minutes: 15),
                WritingPrompt("act3", "Grounding & Making Room", "Notice where the emotional storm sits in your body right now. Describe its temperature, shape, and movement as if you were a curious scientist breathing space around it.", "Instead of fighting the feeling, practice expansion and grounding.", words: 150, minutes: 15),
                WritingPrompt("act4", "The Values Anchor", "In the middle of this difficulty, what kind of person do you want to be? Which two personal qualities (e.g., caring, steady, honest, curious) matter most to you here?", "Values are how you want to treat yourself, others, and the world right now.", words: 150, minutes: 15),
                WritingPrompt("act5", "One Small Committed Action", "What is one concrete, doable action you can take in the next 48 hours that embodies those values — even if the hooking thoughts try to tag along?", "Focus on action you can control, regardless of whether the anxious thought disappears.", words: 140, minutes: 10),
            ],
            milestones: [
                WritingMilestone(afterPrompt: 2, title: "Unhooked", message: "You practiced cognitive defusion with your most persistent thoughts."),
                WritingMilestone(afterPrompt: 5, title: "Anchored in Action", message: "You connected defusion to a values-aligned committed step."),
            ],
            closingReflections: ["What phrase helps you remember you are noticing a thought rather than inside it?"],
            checkInDistress: false,
            recommendedSessionMinutes: 15,
            protocolSource: "World Health Organization (WHO) 'Doing What Matters in Times of Stress' & ACT"),

        // 7. IFS / Parts & Inner-Critic Dialogue
        WritingTemplate(
            id: "ifs-parts-dialogue", title: "Parts & Inner-Critic Dialogue", subtitle: "Befriend protective parts from a calm, curious Self",
            framework: .complexPTSD, symbol: "person.2.wave.2",
            introduction: "Drawing from Internal Family Systems (IFS) and C-PTSD inner-critic work, this template helps you unblend from a harsh inner critic, over-working manager, or numbing protector, understand its protective job, and respond from compassionate Self-leadership.",
            safetyNote: "Approach every part with curiosity rather than trying to banish it — even harsh inner critics usually started as protectors trying to prevent rejection or danger.",
            prompts: [
                WritingPrompt("ifs1", "Meeting the Part", "Identify a part of you that has been loud lately (e.g., an inner critic, perfectionist, people-pleaser, or numb avoider). Where do you feel it in or around your body, and what does it say?", "Describe its tone, posture, or image without judging it.", words: 180, minutes: 15),
                WritingPrompt("ifs2", "Unblending & Checking Feeling Toward It", "Ask yourself: 'How do I feel toward this part right now?' If you feel annoyed or afraid of it, gently ask those reacting parts to step back a few inches until you feel even a drop of curiosity or calm.", "Describe what changes when you look AT the part rather than FROM it.", words: 150, minutes: 15),
                WritingPrompt("ifs3", "Interviewing Its Protective Job", "From curiosity, ask the part on the page: 'What is your job for me? What are you afraid would happen to me if you stopped doing this job?' Write down its honest answer.", "Protectors often guard a younger, vulnerable part from shame or abandonment.", words: 220, minutes: 15),
                WritingPrompt("ifs4", "How Old It Thinks You Are", "Ask the part: 'How old do you think I am?' Then gently let it see your current adult age, strengths, and resources. How does the part react?", "Many protective parts are frozen in an earlier chapter of life.", words: 160, minutes: 15),
                WritingPrompt("ifs5", "A New Partnership Agreement", "Thank the part for how hard it has worked to protect you. Ask what role it would prefer to play if it didn't have to carry so much pressure, and write a compassionate agreement together.", "End by checking how your body feels toward this part now.", words: 180, minutes: 15),
            ],
            milestones: [
                WritingMilestone(afterPrompt: 2, title: "Unblended", message: "You created space between your core Self and the protective part."),
                WritingMilestone(afterPrompt: 5, title: "Part Befriended", message: "You uncovered the part's protective intent and formed a kinder partnership."),
            ],
            closingReflections: ["What did this protective part most want you to understand about its job?"],
            checkInDistress: true,
            recommendedSessionMinutes: 15,
            protocolSource: "IFS-Informed Parts Work & Pete Walker C-PTSD Inner Critic Shrinking"),

        // 8. Letter to Your Younger Self
        WritingTemplate(
            id: "younger-self", title: "Letter to Your Younger Self", subtitle: "Reparenting through writing",
            framework: .complexPTSD, symbol: "envelope.open",
            introduction: "Many of us carry a younger self who didn't get what they needed. This project helps you write to that younger you with understanding, protection and warmth.",
            safetyNote: "This can bring up grief. Go gently, and take breaks.",
            prompts: [
                WritingPrompt("ys1", "Picture them", "Choose an age. Describe your younger self — what they looked like, what they loved, what they feared."),
                WritingPrompt("ys2", "What they needed", "What did your younger self need to hear, but didn't?"),
                WritingPrompt("ys3", "The letter", "Write a letter to your younger self. Tell them what you know now.", "Use the warmth you'd use with a child you love.", words: 300),
                WritingPrompt("ys4", "Their reply", "Imagine your younger self writing back. What do they say? What do they want you to know?"),
                WritingPrompt("ys5", "A promise", "What promise can your adult self make to your younger self today?", words: 100),
            ],
            milestones: [
                WritingMilestone(afterPrompt: 2, title: "Seeing them clearly", message: "You've made room for your younger self."),
                WritingMilestone(afterPrompt: 5, title: "Reconnected", message: "You've built a bridge between who you were and who you are."),
            ],
            closingReflections: ["How can you care for your younger self this week?"],
            checkInDistress: true,
            recommendedSessionMinutes: 20,
            protocolSource: "Attachment & Inner-Child Reparenting Protocol"),

        // 9. Values Compass
        WritingTemplate(
            id: "values-compass", title: "Values Compass", subtitle: "Clarify what matters most",
            framework: .cbt, symbol: "safari",
            introduction: "Values are chosen directions — like a compass, not a destination. Clarifying them helps you choose actions that feel meaningful even when life is hard.",
            safetyNote: nil,
            prompts: [
                WritingPrompt("vc1", "Admired people", "Think of two people you admire. What qualities do they embody?"),
                WritingPrompt("vc2", "Life domains", "What matters to you in relationships, work/learning, health, leisure and community?", words: 200),
                WritingPrompt("vc3", "Top three", "Choose your top three values and describe why each matters."),
                WritingPrompt("vc4", "The gap", "Where is your life currently aligned with these values, and where is there a gap?"),
                WritingPrompt("vc5", "Next steps", "Write three small actions that move you toward your values this month.", words: 100),
            ],
            milestones: [
                WritingMilestone(afterPrompt: 3, title: "Compass set", message: "You've named the values that guide you."),
                WritingMilestone(afterPrompt: 5, title: "Path chosen", message: "You've turned values into action."),
            ],
            closingReflections: ["How will you remind yourself of your values?"],
            checkInDistress: false,
            recommendedSessionMinutes: 15,
            protocolSource: "ACT Values Clarification Matrix"),

        // 10. Compassionate Letter
        WritingTemplate(
            id: "compassion-letter", title: "Compassionate Letter", subtitle: "Write from your kindest self",
            framework: .mindfulness, symbol: "heart",
            introduction: "This project invites you to write about something you struggle with — from the perspective of an unconditionally loving friend.",
            safetyNote: nil,
            prompts: [
                WritingPrompt("cl1", "The struggle", "Describe something about yourself you feel ashamed or critical of."),
                WritingPrompt("cl2", "The friend", "Imagine a friend who is wise, kind and accepting. Describe them."),
                WritingPrompt("cl3", "Their letter", "Write a letter to yourself from this friend's perspective about your struggle.", words: 300),
                WritingPrompt("cl4", "Receiving it", "Read the letter slowly. What do you notice in your body as you take it in?"),
            ],
            milestones: [
                WritingMilestone(afterPrompt: 2, title: "Ally found", message: "You've imagined a source of compassion."),
                WritingMilestone(afterPrompt: 4, title: "Compassion received", message: "You've let kindness in — that takes courage."),
            ],
            closingReflections: ["Which line from your letter do you want to keep close?"],
            checkInDistress: false,
            recommendedSessionMinutes: 20,
            protocolSource: "Kristin Neff & Paul Gilbert Mindful Self-Compassion"),

        // 11. Strengths & Survival Inventory
        WritingTemplate(
            id: "strengths-inventory", title: "Strengths & Survival Inventory", subtitle: "Recognise your resilience",
            framework: .traumaInformed, symbol: "star",
            introduction: "Trauma narratives often focus on damage. This project focuses on the skills and strengths that helped you survive and that you carry forward.",
            safetyNote: nil,
            prompts: [
                WritingPrompt("si1", "Survival skills", "List the ways you coped and survived difficult times — even ones that cost you something."),
                WritingPrompt("si2", "Hidden strengths", "Which of those coping strategies reveal a strength (e.g., vigilance → attentiveness)?"),
                WritingPrompt("si3", "Proud moments", "Describe three moments you're proud of."),
                WritingPrompt("si4", "Others see", "What strengths do others see in you?"),
                WritingPrompt("si5", "Carry forward", "Which strengths do you want to use more intentionally?"),
            ],
            milestones: [
                WritingMilestone(afterPrompt: 3, title: "Strengths uncovered", message: "Look how much you've carried."),
                WritingMilestone(afterPrompt: 5, title: "Inventory complete", message: "These strengths are yours to keep."),
            ],
            closingReflections: ["How does it feel to see your strengths written down?"],
            checkInDistress: false,
            recommendedSessionMinutes: 15,
            protocolSource: "Strengths-Based Trauma Stabilization"),

        // 12. Post-Traumatic Growth
        WritingTemplate(
            id: "growth", title: "Post-Traumatic Growth", subtitle: "Meaning, change and possibility",
            framework: .cbt, symbol: "leaf.arrow.triangle.circlepath",
            introduction: "Alongside pain, many people notice positive changes after hardship — in relationships, personal strength, appreciation of life, spirituality or new possibilities. This doesn't mean trauma was good; it means you are more than it.",
            safetyNote: "Growth isn't required. If these prompts feel invalidating, skip them.",
            prompts: [
                WritingPrompt("pg1", "Relationships", "Have any relationships deepened or changed for the better?"),
                WritingPrompt("pg2", "Personal strength", "In what ways have you discovered you're stronger than you thought?"),
                WritingPrompt("pg3", "Appreciation", "What do you appreciate more now?"),
                WritingPrompt("pg4", "New possibilities", "What new paths or interests have opened?"),
                WritingPrompt("pg5", "Meaning", "What meaning, if any, do you make of your journey?", words: 200),
            ],
            milestones: [
                WritingMilestone(afterPrompt: 3, title: "Seeing change", message: "You're noticing the ways you've grown."),
                WritingMilestone(afterPrompt: 5, title: "Meaning made", message: "You've woven your experience into a larger story."),
            ],
            closingReflections: ["What would you like your future self to know?"],
            checkInDistress: false,
            recommendedSessionMinutes: 15,
            protocolSource: "Tedeschi & Calhoun Post-Traumatic Growth Inventory"),
    ]
}

public enum JournalPrompts {
    public static let all: [String] = [
        "What is one thing my body needs today?",
        "What emotion has been visiting me most this week, and what might it be telling me?",
        "Describe a moment today when I felt even slightly safe or calm.",
        "What would I say to a friend going through what I'm going through?",
        "Which thought kept returning today? Is it completely true?",
        "Three small things I'm grateful for, and why.",
        "Where in my body do I hold stress, and what helps it soften?",
        "A boundary I held (or wish I had held) recently.",
        "What did I do today that took courage?",
        "If my inner critic took a day off, what would I do differently?",
        "What does healing look like for me — in small, concrete terms?",
        "A memory of being cared for. What did it feel like?",
    ]
    public static func prompt(for date: Date = Date()) -> String {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
        return all[day % all.count]
    }
}
