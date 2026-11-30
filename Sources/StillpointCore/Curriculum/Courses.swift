import Foundation

// Original course content for Stillpoint. Concepts are grounded in the foundational library
// (cited by title in `groundedIn`); each module also pulls live, cited passages from the user's
// knowledge base through `.library` steps.

private func learn(_ id: String, _ title: String, _ text: String) -> SessionStep { SessionStep(id, title, .learn(text)) }
private func reflect(_ id: String, _ title: String, _ prompt: String, _ placeholder: String = "Write as much or as little as feels right…") -> SessionStep {
    SessionStep(id, title, .reflection(prompt: prompt, placeholder: placeholder))
}
private func practice(_ id: String, _ title: String, seconds: Int, _ cues: [String]) -> SessionStep { SessionStep(id, title, .exercise(cues: cues, seconds: seconds)) }
private func breathe(_ id: String, _ title: String, _ p: BreathPattern) -> SessionStep { SessionStep(id, title, .breathing(p)) }
private func library(_ id: String, _ query: String, _ intro: String) -> SessionStep { SessionStep(id, "From your library", .library(query: query, intro: intro)) }
private func worksheet(_ id: String, _ title: String, _ intro: String, _ fields: [WorksheetField]) -> SessionStep { SessionStep(id, title, .worksheet(intro: intro, fields: fields)) }
private func art(_ id: String, _ title: String, _ prompt: String, _ tips: [String]) -> SessionStep { SessionStep(id, title, .art(prompt: prompt, tips: tips)) }
private func checklist(_ id: String, _ title: String, _ intro: String, _ items: [String]) -> SessionStep { SessionStep(id, title, .checklist(intro: intro, items: items)) }

private let bodyKeeps = "The Body Keeps the Score — Bessel van der Kolk"
private let feelToHeal = "Feel to Heal — Giten Tonkov"
private let somaticWB = "Somatic Therapy Workbook — Yevhenii Lozovyi"
private let mindBody = "Mind-Body Workbook for PTSD — Stanley H. Block & Carolyn Bryant Block"
private let artEx = "Essential Art Therapy Exercises — Leah Guzman"
private let cptsdCoping = "The Complex PTSD Coping Skills Workbook — Tamara McClintock Greenberg"
private let ptsdWB = "The PTSD Workbook — Mary Beth Williams & Soili Poijula"
private let cptsdRecovery = "Complex PTSD Recovery Workbook — Kimberly Callis"

enum CourseLibrary {
    static let all: [Course] = [stabilization, somatic, cbt, mindfulness, complexPTSD, artCourse, dbtDistressTolerance, actFlexibility, sleepAndNightmares, creativeWritingCourse]

    // MARK: 1. Stabilization
    static let stabilization = Course(
        id: "stabilization", title: "Foundations of Safety", subtitle: "Trauma-informed stabilization",
        framework: .traumaInformed,
        overview: "Healing starts with safety. This course helps you understand how trauma affects the brain and body, widen your window of tolerance, and build a dependable set of grounding and coping skills before any deeper work.",
        groundedIn: [bodyKeeps, ptsdWB, cptsdCoping],
        modules: [
            CourseModule(id: "stab-1", title: "How trauma lives in the body", summary: "Understand the alarm system, the window of tolerance, and why you are not \"broken\".", minutes: 20, steps: [
                learn("s1-a", "Your alarm system", """
                After overwhelming experiences, the brain's alarm system can stay switched on. Areas that detect threat become more reactive, while the parts that help us reason, keep track of time and feel our bodies may go quieter. This is a **survival adaptation, not a character flaw**.

                Common signs include being easily startled, feeling on edge, sudden waves of emotion, feeling numb or far away, trouble sleeping, and a body that seems to react before your mind catches up.

                **The window of tolerance** is the zone where you can feel emotions and still think clearly. Above it is *hyperarousal* (panic, rage, racing thoughts); below it is *hypoarousal* (numbness, shutdown, collapse). Much of early healing is about noticing where you are and gently returning to the window.
                """),
                library("s1-lib", "trauma brain alarm system body window of tolerance hyperarousal", "Here is how your foundational books describe this:"),
                breathe("s1-b", "Settle with your breath", .extendedExhale),
                worksheet("s1-w", "Map your window", "Notice your own signals. There are no wrong answers.", [
                    WorksheetField("above", "When I'm above my window I notice…", hint: "e.g. racing heart, snapping at people"),
                    WorksheetField("inside", "When I'm inside my window I notice…", hint: "e.g. steady breath, can think clearly"),
                    WorksheetField("below", "When I'm below my window I notice…", hint: "e.g. numb, foggy, heavy"),
                ]),
                reflect("s1-r", "Reflection", "What is one thing that helps you come back into your window, even a little?"),
            ], homework: HomeworkTemplate("Window of tolerance check-ins", "Three times a day, pause and ask: am I above, inside, or below my window? Log a mood check-in and note one thing that helped.", dueInDays: 7, frequency: .daily, target: 5)),
            CourseModule(id: "stab-2", title: "Grounding in the present", summary: "Learn sensory grounding to anchor yourself in the here-and-now.", minutes: 15, steps: [
                learn("s2-a", "Why grounding works", """
                Traumatic memory can feel like it is happening *now*. Grounding uses the senses — which only ever operate in the present — to send a clear message: **it is today, and I am here**.

                Grounding is a skill. The more you practise it while calm, the more available it becomes when you need it.
                """),
                practice("s2-e", "5-4-3-2-1 grounding", seconds: 240, ExerciseLibrary.all[0].steps),
                library("s2-lib", "grounding techniques present moment senses flashback", "Grounding ideas from your library:"),
                checklist("s2-c", "Build your grounding kit", "Tick the grounding tools you'd like to try this week:", [
                    "Hold something cold (ice cube, cold water on wrists)", "Name objects of one colour in the room", "Press feet firmly into the floor",
                    "Smell something strong and pleasant", "Describe your surroundings out loud", "Hold a textured object in your pocket", "Count backwards from 100 by 7s",
                ]),
                reflect("s2-r", "Reflection", "Which grounding tool felt most natural, and when might you use it?"),
            ], homework: HomeworkTemplate("Daily grounding practice", "Practise 5-4-3-2-1 grounding once a day while calm, and once whenever you notice distress rising. Note your distress (0–10) before and after.", dueInDays: 7, target: 6)),
            CourseModule(id: "stab-3", title: "A calm place within", summary: "Create an inner refuge using imagery and the senses.", minutes: 15, steps: [
                learn("s3-a", "An inner resource", "Imagery can be a powerful resource. A **calm or safe place** is a scene you build on purpose — real or imagined — that your body can learn to associate with steadiness. If no place feels safe, start with \"a little calmer\" — that is enough. You can include protective figures, animals, or objects."),
                practice("s3-e", "Build your calm place", seconds: 360, ExerciseLibrary.all.first { $0.id == "safe-place" }!.steps),
                art("s3-art", "Sketch your calm place", "Draw your calm place — shapes and colours are fine. You don't need artistic skill.", ["Use colours that feel soothing", "Add a boundary or wall if it helps you feel protected", "Include your cue word somewhere"]),
                reflect("s3-r", "Reflection", "Describe your calm place and its cue word. What did you notice in your body?"),
            ], homework: HomeworkTemplate("Visit your calm place", "Spend 3 minutes each day visiting your calm place and using your cue word. Practise when calm first.", dueInDays: 7, target: 5)),
            CourseModule(id: "stab-4", title: "Containment & pacing", summary: "Learn to set distressing material aside and pace your healing.", minutes: 15, steps: [
                learn("s4-a", "Titration and pacing", "Healing does not require reliving everything at once. **Pacing** means approaching difficult material in small, manageable doses and stopping before you are overwhelmed. **Containment** skills let you put things aside on purpose — not avoidance, but choosing *when*."),
                practice("s4-e", "The container", seconds: 300, ExerciseLibrary.all.first { $0.id == "container" }!.steps),
                library("s4-lib", "pacing titration overwhelm safety trauma processing slowly", "Your library on pacing:"),
                reflect("s4-r", "Reflection", "What would you like to place in the container for now? (You can describe it in a word or two.)"),
            ], homework: HomeworkTemplate("Use the container", "When intrusive memories or worries show up this week, practise the container exercise. Note what happened afterward.", dueInDays: 7, frequency: .once, target: 1)),
            CourseModule(id: "stab-5", title: "Your personal coping plan", summary: "Bring it together into a written plan for hard moments.", minutes: 20, steps: [
                learn("s5-a", "Planning ahead", "A coping plan is written while you're calm, for the moments you're not. It lists early warning signs, things you can do alone, people and places that help, and professional and crisis contacts."),
                worksheet("s5-w", "My coping plan", "Fill in what you can. You can revisit this any time in your session history.", [
                    WorksheetField("signs", "My early warning signs", hint: "thoughts, feelings, body signals"),
                    WorksheetField("self", "Things I can do on my own", hint: "grounding, breathing, music, walking"),
                    WorksheetField("people", "People and places that help", hint: "names, places"),
                    WorksheetField("pro", "Professionals I can contact", hint: "therapist, GP, crisis lines"),
                    WorksheetField("reasons", "Reasons and values that keep me going"),
                ]),
                breathe("s5-b", "Closing breath", .coherent),
            ], homework: HomeworkTemplate("Share or store your plan", "Keep your coping plan somewhere easy to reach. Consider sharing it with someone you trust or your therapist.", dueInDays: 5, frequency: .once, target: 1)),
        ])

    // MARK: 2. Somatic
    static let somatic = Course(
        id: "somatic", title: "Body Wisdom", subtitle: "Somatic healing & breathwork",
        framework: .somatic,
        overview: "Trauma is held not only in memory but in the body. Through interoception, breath, gentle movement, pendulation and boundaries, this course helps you befriend your body and let stuck survival energy complete.",
        groundedIn: [feelToHeal, somaticWB, bodyKeeps, mindBody],
        modules: [
            CourseModule(id: "som-1", title: "Befriending sensation", summary: "Develop interoception — sensing your inner body with curiosity.", minutes: 18, steps: [
                learn("so1-a", "Interoception", "Interoception is the ability to sense what is happening inside the body — heartbeat, breath, tension, warmth, hunger. Trauma often teaches us to tune the body out. Rebuilding this awareness, **slowly and with choice**, is central to somatic healing. A useful language: describe sensations (tight, buzzing, heavy, warm) rather than judgments (bad, wrong)."),
                library("so1-lib", "interoception body awareness sensations self-awareness", "What your books say about body awareness:"),
                practice("so1-e", "Short body scan", seconds: 300, ExerciseLibrary.all.first { $0.id == "body-scan-short" }!.steps),
                worksheet("so1-w", "Sensation vocabulary", "Describe what you noticed using sensation words.", [
                    WorksheetField("where", "Where did you notice the most sensation?", multiline: false),
                    WorksheetField("words", "Which words describe it?", hint: "tight, fluttery, warm, dense, tingly…", multiline: false),
                    WorksheetField("pleasant", "Was there any neutral or pleasant spot?"),
                ]),
            ], homework: HomeworkTemplate("Daily sensation check", "Twice daily, pause for 60 seconds and name three body sensations without judging them.", target: 6)),
            CourseModule(id: "som-2", title: "Breath as an anchor", summary: "Use breathwork to regulate your nervous system.", minutes: 15, steps: [
                learn("so2-a", "Breath and the nervous system", "Breathing is the one autonomic function we can easily influence. Slow breathing with a longer exhale engages calming pathways; around five to six breaths per minute is often called *coherent breathing*. Breathwork can also bring up emotion — that is information, and you can always return to normal breathing."),
                breathe("so2-b", "Coherent breathing", .coherent),
                library("so2-lib", "breathwork breathing practice release trauma body", "Breathwork in your library:"),
                reflect("so2-r", "What did you notice?", "How did your body feel before and after the breathing practice?"),
            ], homework: HomeworkTemplate("Coherent breathing", "Practise 2–5 minutes of coherent breathing each day, ideally at the same time.", target: 6)),
            CourseModule(id: "som-3", title: "Pendulation", summary: "Move gently between discomfort and resource to build capacity.", minutes: 18, steps: [
                learn("so3-a", "Swinging between", "Pendulation means letting attention move **between a place of ease and a place of mild discomfort** in the body, then back again. This rhythm teaches your nervous system that it can touch difficulty and return to safety — expanding your window of tolerance."),
                practice("so3-e", "Pendulation practice", seconds: 360, [
                    "Find a place in your body that feels neutral or pleasant — perhaps hands, feet or the breath in the belly.",
                    "Rest attention there for a few breaths. Let it become familiar.",
                    "Now notice a mild area of discomfort (choose something small — 2 or 3 out of 10).",
                    "Stay with it for just a few breaths, describing it in sensation words.",
                    "Return to the resource spot. Let it be big and steady.",
                    "Move back and forth a few times, always ending on the resource.",
                ]),
                reflect("so3-r", "Reflection", "What happened to the uncomfortable sensation as you moved back and forth?"),
            ], homework: HomeworkTemplate("Daily pendulation", "Once a day, practise pendulation for 5 minutes, starting and ending with your resource.", target: 5)),
            CourseModule(id: "som-4", title: "Releasing held tension", summary: "Discharge stress through progressive relaxation and shaking.", minutes: 18, steps: [
                learn("so4-a", "Completing the stress response", "Animals in the wild often shake after a threat passes, discharging the energy mobilised for fight or flight. Humans tend to override this. Gentle shaking, stretching, and tense-and-release practices can help the body complete these cycles."),
                practice("so4-e", "Progressive muscle relaxation", seconds: 420, ExerciseLibrary.all.first { $0.id == "pmr" }!.steps),
                practice("so4-s", "Gentle shaking", seconds: 120, ["Stand with knees soft.", "Begin to bounce gently through your knees.", "Let your arms and shoulders loosen and shake.", "Let the movement be as small or large as feels okay.", "Slow down and come to stillness. Notice tingling, warmth or breath changes."]),
                library("so4-lib", "release tension shaking body discharge energy", "From your library:"),
            ], homework: HomeworkTemplate("Release ritual", "End each day with 3 minutes of shaking or tense-and-release. Note how you sleep.", target: 5)),
            CourseModule(id: "som-5", title: "Boundaries in the body", summary: "Feel your yes and no physically; reclaim your personal space.", minutes: 15, steps: [
                learn("so5-a", "Embodied boundaries", "Trauma can blur the felt sense of where *you* end and the world begins. Sensing and practising boundaries physically — pushing, setting space, saying \"no\" with your body — can restore a sense of agency."),
                practice("so5-e", "Pushing practice", seconds: 180, ["Stand facing a wall.", "Place palms on the wall and push slowly, feeling strength through arms, back and legs.", "Say quietly or in your mind: \"No\" or \"Stop\" or \"This is my space.\"", "Release and notice your body.", "Then, sitting, imagine a comfortable bubble of space around you. How big is it?"]),
                reflect("so5-r", "Reflection", "What did you feel when you pushed? Where in daily life do you want to hold a stronger boundary?"),
            ], homework: HomeworkTemplate("Notice your yes and no", "This week, notice moments where your body says yes or no before your words do. Write down one example.", frequency: .once, target: 1)),
        ])

    // MARK: 3. CBT
    static let cbt = Course(
        id: "cbt", title: "Thinking Patterns", subtitle: "Cognitive Behavioral skills for trauma",
        framework: .cbt,
        overview: "Thoughts, feelings, body sensations and actions influence each other. This course teaches you to catch automatic thoughts, recognise thinking traps and trauma-related \"stuck points\", and build more balanced, compassionate beliefs — plus values-based action.",
        groundedIn: [ptsdWB, cptsdCoping, mindBody],
        modules: [
            CourseModule(id: "cbt-1", title: "The CBT triangle", summary: "See how thoughts, feelings and actions connect.", minutes: 15, steps: [
                learn("c1-a", "Thoughts, feelings, actions", "In CBT, a situation triggers **automatic thoughts**, which shape **feelings** and **body sensations**, which drive **actions** — which then feed back into thoughts. We can't always change situations, but we can examine the thoughts and choose new actions."),
                worksheet("c1-w", "Map a recent moment", "Choose a mildly upsetting moment from this week (not the hardest one).", [
                    WorksheetField("situation", "Situation", multiline: false),
                    WorksheetField("thoughts", "Thoughts"),
                    WorksheetField("feelings", "Feelings & body sensations"),
                    WorksheetField("actions", "What I did / urges"),
                ]),
                library("c1-lib", "thoughts feelings behavior cognitive beliefs", "Related passages:"),
            ], homework: HomeworkTemplate("Notice the triangle", "Once a day, notice a moment and identify the thought, feeling and action.", target: 5)),
            CourseModule(id: "cbt-2", title: "Thinking traps", summary: "Recognise common cognitive distortions.", minutes: 15, steps: [
                learn("c2-a", "Common thinking traps", """
                - **All-or-nothing**: \"If it isn't perfect, it's a failure.\"
                - **Catastrophising**: \"This will be a disaster.\"
                - **Mind-reading**: \"They think I'm pathetic.\"
                - **Overgeneralising**: \"Bad things always happen to me.\"
                - **Should statements**: \"I should be over this by now.\"
                - **Self-blame / personalising**: \"It was my fault.\"
                - **Emotional reasoning**: \"I feel unsafe, so I must be in danger.\"

                After trauma, these traps often protected us. Noticing them is not about blame — it's about choice.
                """),
                checklist("c2-c", "Which traps visit you?", "Tick those you recognise:", ["All-or-nothing", "Catastrophising", "Mind-reading", "Overgeneralising", "Should statements", "Self-blame", "Emotional reasoning"]),
                reflect("c2-r", "Reflection", "Pick your most frequent trap. What does it usually say to you?"),
            ], homework: HomeworkTemplate("Trap spotting", "Each day, catch one thinking trap in action and name it.", target: 5)),
            CourseModule(id: "cbt-3", title: "The thought record", summary: "Examine a hot thought and find a balanced alternative.", minutes: 20, steps: [
                learn("c3-a", "Weighing the evidence", "A thought record slows the mind down. You'll write the situation and the *hot thought*, rate your belief, look at evidence for and against, then write a balanced thought. The goal isn't positive thinking — it's **accurate, kind** thinking."),
                worksheet("c3-w", "Thought record", "Work through a moment that brought up distress around 4–6 out of 10.", [
                    WorksheetField("situation", "Situation"),
                    WorksheetField("hot", "Hot thought & belief (0–100%)"),
                    WorksheetField("emotion", "Emotions (0–100%)"),
                    WorksheetField("for", "Evidence that supports the thought"),
                    WorksheetField("against", "Evidence that doesn't fit"),
                    WorksheetField("balanced", "Balanced thought"),
                    WorksheetField("rerate", "Re-rate belief and emotions"),
                ]),
                breathe("c3-b", "Reset", .box),
            ], homework: HomeworkTemplate("Thought records", "Complete three thought records this week in your journal or here.", frequency: .weekly, target: 3)),
            CourseModule(id: "cbt-4", title: "Stuck points & beliefs", summary: "Work with trauma-related beliefs about safety, trust, power, esteem and intimacy.", minutes: 20, steps: [
                learn("c4-a", "Stuck points", "Trauma often leaves behind beliefs such as \"The world is completely dangerous,\" \"I can't trust anyone,\" or \"It was my fault.\" These **stuck points** keep the trauma feeling current. We look at them with curiosity: Is this 100% true? What would I tell a friend?"),
                library("c4-lib", "beliefs self-blame trust safety after trauma", "Your library on trauma-related beliefs:"),
                worksheet("c4-w", "Challenge a stuck point", "Choose one belief to explore.", [
                    WorksheetField("belief", "The stuck point", multiline: false),
                    WorksheetField("origin", "Where did this belief come from? How did it protect me?"),
                    WorksheetField("questions", "Is it always true? What's the evidence? What would I tell a friend?"),
                    WorksheetField("alt", "A more balanced belief"),
                ]),
            ], homework: HomeworkTemplate("Live the balanced belief", "Each day, act once as if your balanced belief were true. Notice what happens.", target: 4)),
            CourseModule(id: "cbt-5", title: "Values-based action", summary: "Use behavioural activation to rebuild a meaningful life.", minutes: 15, steps: [
                learn("c5-a", "Action before motivation", "Low mood and avoidance shrink life. **Behavioural activation** reverses this by scheduling small, values-linked activities — even before motivation arrives. Mood often follows action."),
                worksheet("c5-w", "Plan valued actions", "Identify values and small steps.", [
                    WorksheetField("values", "Three things that matter to me"),
                    WorksheetField("actions", "One small action for each (5–20 minutes)"),
                    WorksheetField("when", "When will I do them?"),
                ]),
                reflect("c5-r", "Reflection", "What might get in the way, and how could you make it easier?"),
            ], homework: HomeworkTemplate("Valued actions", "Complete your scheduled valued actions and rate mood before and after each.", target: 5)),
        ])

    // MARK: 4. Mindfulness
    static let mindfulness = Course(
        id: "mindfulness", title: "Mindful Presence", subtitle: "Mindfulness & self-compassion",
        framework: .mindfulness,
        overview: "Trauma-sensitive mindfulness offers ways to be present without being overwhelmed. You'll practise anchors, RAIN, self-compassion and loving-kindness — always with eyes-open options and the freedom to stop.",
        groundedIn: [somaticWB, bodyKeeps, cptsdCoping],
        modules: [
            CourseModule(id: "mind-1", title: "Trauma-sensitive anchors", summary: "Choose a safe anchor for attention.", minutes: 12, steps: [
                learn("m1-a", "Choice and anchors", "Classic mindfulness can sometimes intensify distress for trauma survivors. Trauma-sensitive practice offers **choice**: eyes open or closed, external anchors (sounds, an object) or internal ones (breath, hands), and permission to stop."),
                practice("m1-e", "Anchor practice", seconds: 240, ["Choose an anchor: sounds, the feeling of your hands, your feet, or the breath.", "Rest attention there.", "When the mind wanders, notice where it went, and kindly return.", "If distress rises, open your eyes or switch to an external anchor.", "End by noticing three things in the room."]),
                reflect("m1-r", "Reflection", "Which anchor felt safest for you?"),
            ], homework: HomeworkTemplate("Daily anchor", "Practise your anchor for 3 minutes each day.", target: 6)),
            CourseModule(id: "mind-2", title: "RAIN", summary: "A compassionate way to meet difficult emotions.", minutes: 15, steps: [
                learn("m2-a", "Recognise, Allow, Investigate, Nurture", "RAIN is a short practice for meeting difficult emotions with presence. It doesn't try to make feelings go away; it changes your relationship to them."),
                practice("m2-e", "RAIN practice", seconds: 360, ExerciseLibrary.all.first { $0.id == "rain" }!.steps),
                library("m2-lib", "mindfulness emotions acceptance present moment awareness", "From your library:"),
                reflect("m2-r", "Reflection", "What did the difficult feeling seem to need?"),
            ], homework: HomeworkTemplate("RAIN in daily life", "Use RAIN once a day with a small-to-moderate difficult feeling.", target: 5)),
            CourseModule(id: "mind-3", title: "Self-compassion", summary: "Soften the inner critic with kindness.", minutes: 15, steps: [
                learn("m3-a", "Three components", "Self-compassion has three parts: **mindfulness** (noticing pain without exaggerating or suppressing it), **common humanity** (suffering is shared), and **kindness** (responding as you would to a friend). Research links it with lower shame and greater resilience."),
                practice("m3-e", "Self-compassion break", seconds: 180, ExerciseLibrary.all.first { $0.id == "self-compassion-break" }!.steps),
                library("m3-lib", "self-compassion kindness inner critic shame", "Self-compassion in your library:"),
                reflect("m3-r", "Write to yourself", "Write a few lines to yourself the way a wise, kind friend would."),
            ], homework: HomeworkTemplate("Self-compassion breaks", "Take a self-compassion break whenever you notice self-criticism this week.", target: 5)),
            CourseModule(id: "mind-4", title: "Loving-kindness", summary: "Grow warmth toward yourself and others.", minutes: 12, steps: [
                learn("m4-a", "Loving-kindness", "Loving-kindness practice repeats warm wishes — for yourself, someone you love, a neutral person, and eventually all beings. If wishing yourself well feels hard, begin with a person or pet that makes it easy."),
                practice("m4-e", "Loving-kindness practice", seconds: 300, ["Bring to mind someone who makes you smile — a person or animal.", "Silently offer: May you be safe. May you be peaceful. May you be kind to yourself.", "Now include yourself: May I be safe. May I be peaceful. May I be kind to myself.", "Offer the wishes to a neutral person.", "Widen to everyone, everywhere.", "Rest in whatever you feel — even nothing is fine."]),
                reflect("m4-r", "Reflection", "Which phrase felt most meaningful or most difficult?"),
            ], homework: HomeworkTemplate("Kindness phrases", "Repeat your loving-kindness phrases for 2 minutes each morning.", target: 6)),
            CourseModule(id: "mind-5", title: "Mindful everyday life", summary: "Bring presence into ordinary moments.", minutes: 10, steps: [
                learn("m5-a", "Informal practice", "Mindfulness can happen while drinking tea, washing dishes, or walking. These informal practices weave presence into life without needing extra time."),
                checklist("m5-c", "Pick your daily moments", "Choose activities to do mindfully this week:", ["Morning drink", "Brushing teeth", "Showering", "Walking", "Eating one meal", "Washing dishes", "Listening to one song"]),
                breathe("m5-b", "Closing breath", .belly),
            ], homework: HomeworkTemplate("Mindful moments", "Do your chosen activities mindfully each day.", target: 6)),
        ])

    // MARK: 5. Complex PTSD
    static let complexPTSD = Course(
        id: "cptsd", title: "Living with Complex PTSD", subtitle: "Coping skills for long-term trauma",
        framework: .complexPTSD,
        overview: "Complex PTSD develops after prolonged or repeated trauma, often in relationships. Beyond classic PTSD symptoms, it affects emotional regulation, self-image and relationships. This course offers practical coping skills for emotional flashbacks, the inner critic, shame, dissociation and connection.",
        groundedIn: [cptsdCoping, cptsdRecovery, somaticWB, bodyKeeps],
        modules: [
            CourseModule(id: "cp-1", title: "Understanding C-PTSD", summary: "Recognise its patterns and validate your experience.", minutes: 15, steps: [
                learn("cp1-a", "What makes it complex", "Complex PTSD often involves difficulties with **emotional regulation**, a persistent sense of being **defective or ashamed**, and **relationship struggles** — in addition to re-experiencing, avoidance and hypervigilance. These were adaptations to environments you could not escape. Naming them can bring relief."),
                library("cp1-lib", "complex PTSD symptoms emotional regulation shame relationships", "Your library on complex PTSD:"),
                checklist("cp1-c", "What resonates?", "Tick what feels familiar (this is not a diagnosis):", ["Emotional flashbacks", "Harsh inner critic", "Feeling fundamentally different or flawed", "Trouble trusting others", "Swings between numbness and overwhelm", "People-pleasing", "Dissociation"]),
                reflect("cp1-r", "Reflection", "What would you like to understand better about yourself?"),
            ], homework: HomeworkTemplate("Pattern notebook", "Each day, notice one pattern from today's list in action, with kindness.", target: 5)),
            CourseModule(id: "cp-2", title: "Managing emotional flashbacks", summary: "Recognise and move through emotional flashbacks.", minutes: 18, steps: [
                learn("cp2-a", "Emotional flashbacks", "An emotional flashback brings back the *feelings* of the past — fear, shame, despair, smallness — often without a clear memory. Recognising \"this is a flashback\" is the most powerful first step."),
                practice("cp2-e", "Flashback first-aid", seconds: 300, ExerciseLibrary.all.first { $0.id == "emotional-flashback-steps" }!.steps),
                worksheet("cp2-w", "Know your flashbacks", "Reflect on a recent emotional flashback (gently).", [
                    WorksheetField("trigger", "What triggered it?"),
                    WorksheetField("felt", "How old did I feel? What emotions came?"),
                    WorksheetField("helped", "What helped, or could help next time?"),
                ]),
            ], homework: HomeworkTemplate("Flashback log", "Log emotional flashbacks this week: trigger, feelings, what helped.", frequency: .once, target: 1)),
            CourseModule(id: "cp-3", title: "Shrinking the inner critic", summary: "Separate from the critic and grow an inner ally.", minutes: 18, steps: [
                learn("cp3-a", "The critic as a protector", "The inner critic often formed to keep you safe — anticipating criticism before others could deliver it. Today it may cause more harm than help. We can thank it, set limits with it, and grow an **inner ally**."),
                worksheet("cp3-w", "Critic and ally", "Give both voices a turn.", [
                    WorksheetField("critic", "What the critic says"),
                    WorksheetField("protect", "What it might be trying to protect me from"),
                    WorksheetField("ally", "What a compassionate ally would say instead"),
                ]),
                practice("cp3-e", "Self-compassion break", seconds: 180, ExerciseLibrary.all.first { $0.id == "self-compassion-break" }!.steps),
            ], homework: HomeworkTemplate("Thought-stopping the critic", "When the critic shows up, say \"Not now\" and replace one critical thought with an ally statement.", target: 5)),
            CourseModule(id: "cp-4", title: "Dissociation & presence", summary: "Notice dissociation and gently return.", minutes: 15, steps: [
                learn("cp4-a", "Understanding dissociation", "Dissociation — feeling unreal, foggy, detached or \"not here\" — is the mind's way of escaping when escape isn't possible. It's not a failure. We gently build skills to notice it early and return to the present."),
                practice("cp4-e", "Orienting", seconds: 180, ExerciseLibrary.all.first { $0.id == "orienting" }!.steps),
                library("cp4-lib", "dissociation numbing detachment present grounding", "From your library:"),
                reflect("cp4-r", "Reflection", "What are your earliest signs of drifting away?"),
            ], homework: HomeworkTemplate("Early signs", "Notice early signs of dissociation and use orienting or grounding.", target: 4)),
            CourseModule(id: "cp-5", title: "Safe connection", summary: "Rebuild trust and healthy relationships at your pace.", minutes: 18, steps: [
                learn("cp5-a", "Relationships as healing", "Relational trauma is often healed in relationship. Safe connection grows slowly: noticing who feels safe, practising small disclosures, and holding boundaries."),
                worksheet("cp5-w", "Circles of safety", "Map the people in your life.", [
                    WorksheetField("inner", "People who feel safe and supportive"),
                    WorksheetField("middle", "People who are okay in small doses"),
                    WorksheetField("outer", "People I need firmer boundaries with"),
                    WorksheetField("step", "One small step toward safe connection this week"),
                ]),
                library("cp5-lib", "relationships trust connection social support healing", "Your library on connection:"),
            ], homework: HomeworkTemplate("One safe connection", "Take your small step toward safe connection and reflect on how it felt.", frequency: .once, target: 1)),
        ])

    // MARK: 6. Art therapy
    static let artCourse = Course(
        id: "art", title: "Creative Healing", subtitle: "Art therapy exercises",
        framework: .artTherapy,
        overview: "Art can express what words can't. These exercises use colour, line and image to explore feelings, build calm and strengthen identity. No artistic skill needed — the process matters more than the product.",
        groundedIn: [artEx, bodyKeeps],
        modules: [
            CourseModule(id: "art-1", title: "Feelings in colour", summary: "Map emotions onto the body with colour.", minutes: 15, steps: [
                learn("a1-a", "Why art helps", "Traumatic memories are often stored as images and sensations rather than words. Art lets you express and organise these experiences **at a distance**, which can feel safer. Focus on the process — what you notice while making."),
                art("a1-art", "Body feelings map", "Draw a simple body outline and colour where you feel each emotion today.", ["Assign a colour to each emotion", "Use shapes or texture for intensity", "Leave blank spaces if nothing is there"]),
                reflect("a1-r", "Reflection", "What do you notice when you look at your map?"),
            ], homework: HomeworkTemplate("Daily colour check-in", "Each day, draw a small square filled with the colours of your mood.", target: 5)),
            CourseModule(id: "art-2", title: "Scribble release", summary: "Release tension through free movement on the page.", minutes: 12, steps: [
                learn("a2-a", "Movement on paper", "Scribbling lets energy move through your arm and onto the page. Afterward you might find shapes or images in the scribble — a playful way to shift perspective."),
                art("a2-art", "Scribble and find", "Scribble freely for one minute with your eyes half closed. Then look for a shape and develop it.", ["Press hard or soft as you need", "Use a colour that matches your energy", "Turn the canvas around to find shapes"]),
                reflect("a2-r", "Reflection", "What shape or image appeared, and what does it mean to you?"),
            ], homework: HomeworkTemplate("Scribble when stressed", "When stress builds, scribble for one minute. Notice the after-effect.", target: 3)),
            CourseModule(id: "art-3", title: "Safe space drawing", summary: "Create a visual sanctuary.", minutes: 15, steps: [
                art("a3-art", "My sanctuary", "Draw a safe space with boundaries, comforting objects and protectors.", ["Add a clear border or wall", "Include something that brings comfort", "Add a protector — person, animal or symbol"]),
                library("a3-lib", "art therapy drawing safe place exercise", "Art therapy ideas from your library:"),
                reflect("a3-r", "Reflection", "What makes this space feel safe?"),
            ], homework: HomeworkTemplate("Revisit your sanctuary", "Look at your sanctuary drawing each evening and add one detail.", target: 4)),
            CourseModule(id: "art-4", title: "Strengths shield", summary: "Visualise your strengths and survival skills.", minutes: 15, steps: [
                learn("a4-a", "Strengths after trauma", "Survivors develop many strengths — resilience, empathy, resourcefulness. Making them visible supports a fuller identity than \"someone things happened to\"."),
                art("a4-art", "Draw a shield", "Draw a shield divided into four parts. In each, draw a symbol for one strength.", ["What has kept you going?", "What would your friends say you're good at?", "What value do you hold dear?", "What do you hope for?"]),
                reflect("a4-r", "Reflection", "Which strength surprised you?"),
            ], homework: HomeworkTemplate("Strength spotting", "Each day, note one moment you used a strength from your shield.", target: 5)),
        ])

    // MARK: 7. DBT Distress Tolerance & Crisis Survival
    static let dbtDistressTolerance = Course(
        id: "dbt-distress", title: "Distress Tolerance & Crisis Skills", subtitle: "DBT TIPP, STOP & Radical Acceptance",
        framework: .traumaInformed,
        overview: "When emotional intensity spikes above 7/10, top-down cognitive reasoning goes offline. Grounded in Dialectical Behavior Therapy (DBT) and open CCI distress-tolerance workbooks, this course gives you fast physiological and behavioral skills to survive emotional storms without making things worse.",
        groundedIn: [cptsdCoping, ptsdWB, somaticWB],
        modules: [
            CourseModule(id: "dbt-1", title: "TIPP: Fast physiological reset", summary: "Use Temperature, Intense movement, Paced breathing, and Paired muscle relaxation to lower acute arousal.", minutes: 15, steps: [
                learn("dbt1-a", "Why TIPP works in 60 seconds", """
                When you are in acute distress (SUDs 7–10), your sympathetic nervous system is flooded. **TIPP** works directly on mammalian physiology:
                - **T — Temperature**: Cool water on your face or holding an ice cube triggers the *mammalian dive reflex*, slowing heart rate via the vagus nerve within 30 seconds.
                - **I — Intense Exercise**: 60 seconds of brisk movement or wall push-ups burns off circulating adrenaline.
                - **P — Paced Breathing**: Breathing out longer than you breathe in (4s in, 6s out).
                - **P — Paired Muscle Relaxation**: Tensing muscle groups for 5 seconds and releasing while saying *\"relax\"*.
                """),
                breathe("dbt1-b", "Paced extended-exhale breathing", .extendedExhale),
                checklist("dbt1-c", "Choose your emergency TIPP anchors", "Which two TIPP actions can you keep ready at home or work?", [
                    "Cold gel pack or ice cube in the freezer",
                    "Splash cold water over eyes and cheekbones for 30s",
                    "60 seconds of wall push-ups or brisk stair climbing",
                    "4-second inhale / 6-second exhale paced breathing",
                    "Tense-and-release shoulders, hands, and jaw"
                ]),
                reflect("dbt1-r", "Reflection", "At what SUDs level (0–10) do you want to switch from cognitive problem-solving to TIPP?"),
            ], homework: HomeworkTemplate("Practice TIPP once while calm", "Test cold water or paced breathing once while calm so your body knows the pathway.", dueInDays: 7, target: 4)),

            CourseModule(id: "dbt-2", title: "The STOP skill & Wise Mind", summary: "Create a 10-second gap between an emotional trigger and an impulsive reaction.", minutes: 15, steps: [
                learn("dbt2-a", "STOP before reacting", """
                - **S — Stop**: Freeze for a moment. Do not move or speak while the alarm is loudest.
                - **T — Take a step back**: Physically or mentally step back and take one slow breath.
                - **O — Observe**: Notice what is happening inside your body and what the actual facts of the situation are.
                - **P — Proceed mindfully**: Ask your **Wise Mind** (the overlap of Emotion Mind and Reasonable Mind): *What action will make this situation better rather than worse five minutes from now?*
                """),
                library("dbt2-lib", "emotional regulation pause impulse mindfulness wise response", "From your library on pausing before reacting:"),
                worksheet("dbt2-w", "Rehearse STOP on a recent trigger", "Walk through a recent moment where an urge felt strong.", [
                    WorksheetField("trigger", "The trigger moment", multiline: false),
                    WorksheetField("emotionMind", "What Emotion Mind wanted to do immediately"),
                    WorksheetField("observe", "What I noticed in my body & the objective facts"),
                    WorksheetField("wiseMind", "What Wise Mind would choose instead"),
                ]),
            ], homework: HomeworkTemplate("Daily STOP pause", "Use the 10-second STOP pause once a day when you feel irritated, rushed, or triggered.", dueInDays: 7, target: 5)),

            CourseModule(id: "dbt-3", title: "ACCEPTS & Self-Soothing", summary: "Use healthy distraction and five-sense soothing when a problem cannot be solved immediately.", minutes: 15, steps: [
                learn("dbt3-a", "Temporary, intentional distraction", "Temporary distraction is not avoidance when you use it consciously to let your nervous system cool down before returning to a problem. **Five-sense self-soothing** pairs each sense (vision, hearing, smell, taste, touch) with a cue of safety."),
                worksheet("dbt3-w", "Design your 5-Senses Soothing Kit", "Name one concrete comfort for each sense:", [
                    WorksheetField("sight", "Sight (e.g. candle flame, tree outside, favourite photo)", multiline: false),
                    WorksheetField("sound", "Sound (e.g. rain track, specific calming song)", multiline: false),
                    WorksheetField("smell", "Smell (e.g. cedar, lavender, coffee, fresh air)", multiline: false),
                    WorksheetField("taste", "Taste (e.g. warm herbal tea, dark chocolate)", multiline: false),
                    WorksheetField("touch", "Touch (e.g. weighted blanket, warm shower, soft fabric)", multiline: false),
                ]),
                reflect("dbt3-r", "Reflection", "Which of your five senses brings your body down from high alert fastest?"),
            ], homework: HomeworkTemplate("Use your 5-senses kit", "Practice one sensory self-soothing step each evening.", dueInDays: 7, target: 5)),

            CourseModule(id: "dbt-4", title: "Radical Acceptance", summary: "Stop fighting unchangeable reality so pain does not turn into prolonged suffering.", minutes: 18, steps: [
                learn("dbt4-a", "Pain vs. Suffering", """
                In DBT, **Pain + Non-Acceptance = Suffering**.
                **Radical Acceptance** does *not* mean approving of what happened, saying it was okay, or giving up on positive change. It means acknowledging reality as it is in this moment — without fighting the fact that it happened — so your energy is freed for what you *can* do next.
                """),
                practice("dbt4-e", "Half-Smile & Willing Hands", seconds: 180, [
                    "Sit comfortably and let your hands rest open on your lap, palms turned slightly upward (Willing Hands).",
                    "Unclench your jaw and allow the corners of your mouth to soften into the faintest relaxed expression.",
                    "Notice how an open posture sends a bottom-up signal of non-combat to your brainstem.",
                    "Silently repeat: 'This is the moment I am in right now. I don't have to like it to stop fighting the fact that it is here.'"
                ]),
                worksheet("dbt4-w", "Practising acceptance on a small reality", "Start with a moderate frustration before tackling major life events.", [
                    WorksheetField("fighting", "A reality I have been mentally fighting or saying 'it shouldn't be this way'"),
                    WorksheetField("cost", "How fighting this fact affects my body and mood"),
                    WorksheetField("accept", "If I accepted that this fact is here today, what wise step would become possible?"),
                ]),
            ], homework: HomeworkTemplate("Willing Hands practice", "When you notice yourself clenching against a situation, open your palms for 60 seconds.", dueInDays: 7, target: 5)),
        ])

    // MARK: 8. ACT Psychological Flexibility & Values
    static let actFlexibility = Course(
        id: "act-flexibility", title: "Psychological Flexibility (ACT)", subtitle: "Unhook from thoughts & live by your values",
        framework: .mindfulness,
        overview: "Based on Acceptance and Commitment Therapy (ACT) and the World Health Organization's 'Doing What Matters in Times of Stress', this course teaches you to step back from sticky thoughts (cognitive defusion), make room for feelings without struggle, and take meaningful action.",
        groundedIn: [mindBody, somaticWB, ptsdWB],
        modules: [
            CourseModule(id: "act-1", title: "Cognitive Defusion: Unhooking", summary: "Learn to look AT your thoughts rather than FROM your thoughts.", minutes: 15, steps: [
                learn("act1-a", "Fusion vs. Defusion", """
                When we are **fused** with a thought, it feels like literal truth or an urgent command (*\"I'm broken\"*, *\"Something terrible will happen\"*).
                **Defusion** doesn't argue with the thought; it changes your relationship to it. By saying:
                1. *\"I am having the thought that…\"*
                2. *\"I notice my mind telling me the familiar story that…\"*
                you create immediate breathing room between **you** and the chatter of the mind.
                """),
                library("act1-lib", "thoughts mindfulness observe without judgment awareness", "Your library on observing thoughts without getting hooked:"),
                worksheet("act1-w", "Practice three levels of defusion", "Take one sticky thought that visited you this week.", [
                    WorksheetField("raw", "1. The raw hooking thought", multiline: false),
                    WorksheetField("step1", "2. Rewrite: 'I am having the thought that…'", multiline: false),
                    WorksheetField("step2", "3. Rewrite: 'I notice my mind telling me the old story that…'", multiline: false),
                    WorksheetField("shift", "What shifted in your body between #1 and #3?"),
                ]),
            ], homework: HomeworkTemplate("Name the story", "When a recurring worry or self-criticism appears, say: 'Aha, here is the [name] story again.'", dueInDays: 7, target: 5)),

            CourseModule(id: "act-2", title: "Expansion: Making room", summary: "Drop the tug-of-war rope with uncomfortable emotions.", minutes: 15, steps: [
                learn("act2-a", "Dropping the rope", "Imagine being in a tug-of-war with a monster called Anxiety or Grief over a bottomless pit. The harder you pull, the closer to the edge you get. **Dropping the rope** means letting the feeling be present in the room while you use your hands and feet to live your life."),
                practice("act2-e", "Breathe into the sensation", seconds: 240, [
                    "Notice where an uncomfortable feeling sits in your body right now.",
                    "Observe its outline, temperature, and weight as if you were a curious scientist.",
                    "Imagine your breath flowing into and around that sensation, making extra room in your chest or belly.",
                    "Remind yourself: 'I can feel this sensation and still choose my next action.'"
                ]),
                reflect("act2-r", "Reflection", "What happens when you stop trying to force the feeling to leave immediately?"),
            ], homework: HomeworkTemplate("Drop the rope check-in", "Once a day, notice an inner tug-of-war and practice breathing space around the sensation.", dueInDays: 7, target: 5)),

            CourseModule(id: "act-3", title: "The Observing Self (Self-as-Context)", summary: "Connect with the steady part of you that notices every changing weather pattern.", minutes: 15, steps: [
                learn("act3-a", "The sky and the weather", "Your thoughts, feelings, and bodily sensations are like the weather — sometimes sunny, sometimes a thunderstorm. **The Observing Self** is like the sky: the sky has room for every storm, and no storm has ever damaged the sky itself."),
                breathe("act3-b", "Coherent sky-mind breathing", .coherent),
                reflect("act3-r", "Reflection", "Think of a difficult storm you survived in the past. What does it feel like to notice that the 'you' observing today was also there then?"),
            ], homework: HomeworkTemplate("Sky and weather pause", "Pause for 60 seconds each afternoon and notice the 'weather' without losing touch with the 'sky'.", dueInDays: 7, target: 5)),

            CourseModule(id: "act-4", title: "Committed Action & The Choice Point", summary: "Recognise toward-moves vs. away-moves in daily life.", minutes: 15, steps: [
                learn("act4-a", "The ACT Choice Point", "Every moment offers a **Choice Point**: **Away Moves** pull us away from the life we want (driven by avoidance or fusion), while **Toward Moves** move us toward our values — even when difficult thoughts and feelings try to come along for the ride."),
                worksheet("act4-w", "Map your Choice Point", "Explore one situation you are facing this week.", [
                    WorksheetField("hook", "What thoughts or feelings try to hook me in this situation?"),
                    WorksheetField("away", "What do my usual 'Away Moves' look like?"),
                    WorksheetField("toward", "What is one small, realistic 'Toward Move' aligned with my values?"),
                ]),
            ], homework: HomeworkTemplate("One Toward Move a day", "Take one small Toward Move each day and log how it felt.", dueInDays: 7, target: 5)),
        ])

    // MARK: 9. Restorative Sleep & Nightmare Imagery Rehearsal (CBT-I & IRT)
    static let sleepAndNightmares = Course(
        id: "sleep-nightmares", title: "Restorative Sleep & Calm Nights", subtitle: "Trauma-informed CBT-I & Nightmare Imagery Rehearsal",
        framework: .somatic,
        overview: "Hypervigilance and recurring nightmares often make bedtime feel unsafe after trauma. Drawing from Cognitive Behavioral Therapy for Insomnia (CBT-I), somatic down-regulation, and Imagery Rehearsal Therapy (IRT), this course helps you signal safety at night and rescript recurring nightmares.",
        groundedIn: [ptsdWB, bodyKeeps, mindBody, somaticWB],
        modules: [
            CourseModule(id: "slp-1", title: "Why hypervigilance wakes us at night", summary: "Understand nighttime nervous-system scanning and build a 30-minute safety wind-down.", minutes: 15, steps: [
                learn("slp1-a", "Falling asleep requires feeling safe", "To fall asleep, the nervous system must relinquish active vigilance. If part of your brain still believes danger could return in the dark, it keeps cortisol and heart rate elevated. A predictable **evening safety ritual** sends repeated sensory cues that the watch is over for tonight."),
                library("slp1-lib", "sleep insomnia nightmares hypervigilance relax night breath", "Your library on sleep and nervous-system settling:"),
                checklist("slp1-c", "Design your 30-minute evening wind-down", "Choose 3–4 cues you can repeat in the same order before sleep:", [
                    "Dim overhead lights and switch to warm lamp light 45m before bed",
                    "Place today's unfinished worries into your written Container",
                    "Warm shower or warm compress on the back of the neck",
                    "3 minutes of 4s/6s extended-exhale breathing in bed",
                    "Orient to the bedroom: look at the door, window, and three comforting objects"
                ]),
                breathe("slp1-b", "Extended-exhale bedtime breath", .extendedExhale),
            ], homework: HomeworkTemplate("Evening safety wind-down", "Follow your 3 chosen wind-down cues for 5 nights this week.", dueInDays: 7, target: 5)),

            CourseModule(id: "slp-2", title: "Imagery Rehearsal Therapy (IRT) for Nightmares", summary: "Rescript a recurring nightmare with a new, empowered ending while awake.", minutes: 20, steps: [
                learn("slp2-a", "How Imagery Rehearsal Therapy works", """
                **Imagery Rehearsal Therapy (IRT)** is a first-line evidence-based treatment for trauma-related nightmares:
                1. During the daytime (never right before sleep), choose a recurring nightmare — starting with a moderately distressing one.
                2. Decide where to **change the storyline**: you can change the setting, summon allies, give yourself new capabilities, or transform the ending so you are safe and in control.
                3. Write down the **new script** in detail and rehearse the new version in your imagination for 5 minutes during the day.
                """),
                worksheet("slp2-w", "Rescript a dream", "You do not need to write the old nightmare in graphic detail — just enough to mark where the new script takes over.", [
                    WorksheetField("brief", "Brief summary of the old dream up to the turning point", multiline: false),
                    WorksheetField("change", "Where I am changing the script (the turning point)"),
                    WorksheetField("newEnding", "My new, safe, empowered dream script & ending (include sensory details)"),
                ]),
                reflect("slp2-r", "Reflection", "What image from your new dream ending feels most reassuring in your body?"),
            ], homework: HomeworkTemplate("Rehearse your new dream script", "Spend 3–5 minutes each afternoon visualising only the new, safe dream script.", dueInDays: 7, target: 5)),

            CourseModule(id: "slp-3", title: "Middle-of-the-night awakening protocol", summary: "What to do at 3 AM after a nightmare or sudden waking.", minutes: 15, steps: [
                learn("slp3-a", "Orient first, then soothe", "When you wake from a nightmare or surge of adrenaline, your brain is briefly caught between the dream world and the present room. Turn on a soft light, put your feet on the floor, name the current year and where you are, and change your body temperature or posture so the dream circuit breaks."),
                practice("slp3-e", "Nighttime orienting & physiological sigh", seconds: 180, ExerciseLibrary.all.first { $0.id == "physiological-sigh" }!.steps),
                worksheet("slp3-w", "My 3 AM bedside card", "Write a 3-step plan you can follow without having to think at 3 AM.", [
                    WorksheetField("step1", "Step 1: Orienting cue (e.g. touch bedside lamp, look at 3 objects)", multiline: false),
                    WorksheetField("step2", "Step 2: Grounding phrase ('It is [year], I am in my bedroom, the dream is over')", multiline: false),
                    WorksheetField("step3", "Step 3: Calming action if still awake after 20 minutes", multiline: false),
                ]),
            ], homework: HomeworkTemplate("Keep your 3 AM plan by the bed", "Review your 3 AM orienting steps before turning off the light.", dueInDays: 7, target: 4)),

            CourseModule(id: "slp-4", title: "Somatic progressive sleep release", summary: "Release residual muscle armouring from head to toe before sleep.", minutes: 15, steps: [
                learn("slp4-a", "Letting the mattress hold you", "Many trauma survivors hold subtle muscular bracing in the jaw, shoulders, and hip flexors even while lying down. Sensing gravity and letting the mattress support your weight signals to the brainstem that you do not need to stay on guard."),
                practice("slp4-e", "Bedtime progressive muscle release", seconds: 300, ExerciseLibrary.all.first { $0.id == "pmr" }!.steps),
                reflect("slp4-r", "Reflection", "Which part of your body was holding tension without you realizing it?"),
            ], homework: HomeworkTemplate("Bedtime body release", "Practice a 3-minute jaw, shoulder, and belly release when you lie down to sleep.", dueInDays: 7, target: 5)),
        ])

    // MARK: 10. Creative Writing & Poetry Therapy (Mazza RES & Narrative Fictionalization)
    static let creativeWritingCourse = Course(
        id: "creative-writing", title: "Creative Writing & Poetry Therapy", subtitle: "Metaphor, fictionalization & poetic healing",
        framework: .artTherapy,
        overview: "When direct autobiographical recounting feels too raw or constricting, creative writing — poetry, metaphor, third-person fictionalization, and mythic storytelling — provides safe 'aesthetic distance'. Grounded in Nicholas Mazza's RES Poetry Therapy model, Narrative Therapy re-authoring, and Jungian Active Imagination.",
        groundedIn: [artEx, bodyKeeps, feelToHeal, cptsdRecovery],
        modules: [
            CourseModule(id: "cw-1", title: "Metaphor as a Safe Container", summary: "Turn overwhelming internal states into workable physical landscapes and symbols.", minutes: 18, steps: [
                learn("cw1-a", "Why metaphor heals where literal prose gets stuck", """
                In clinical poetry and creative writing therapy, **metaphor** acts as a bridge between right-hemisphere sensory/emotional memory and left-hemisphere language.
                Instead of saying *\"I feel anxious and exhausted\"*, translating the state into a concrete image — *\"A lighthouse keeper tending a lamp in a three-day gale\"* — gives your mind an external object you can observe, adjust, and reshape without emotional flooding.
                """),
                library("cw1-lib", "metaphor symbol art creative expression trauma healing", "How your library describes symbolic and creative expression:"),
                worksheet("cw1-w", "Alchemize a feeling into a landscape", "Choose one emotion or nervous-system state present this week.", [
                    WorksheetField("feeling", "The raw feeling or state", multiline: false),
                    WorksheetField("weather", "If this state were a weather pattern or landscape, what would it look and sound like?"),
                    WorksheetField("shelter", "Where is there a shelter, fire, or vantage point inside that landscape?"),
                ]),
                reflect("cw1-r", "Write a 6-line symbolic scene", "Combine your landscape and shelter into a short poetic paragraph or stanza."),
            ], homework: HomeworkTemplate("Daily metaphor sketch", "Each day, translate one mood into a 2-sentence weather or landscape metaphor.", dueInDays: 7, target: 5)),

            CourseModule(id: "cw-2", title: "Aesthetic Distance & Fictionalization", summary: "Use a third-person protagonist to explore difficult truths safely.", minutes: 20, steps: [
                learn("cw2-a", "The clinical power of 'She / He / The Traveler'", """
                When we write in the first person (*\"I\"*), our amygdala can react as if we are re-entering the original threat.
                **Fictionalization** shifts the lens to a third-person character (*\"The archivist\"*, *\"Maya\"*, *\"The traveler\"*) who faces a parallel dilemma in a different setting. This **aesthetic distance** allows you to experiment with courage, boundaries, and new endings that later transfer back into real life.
                """),
                worksheet("cw2-w", "Cast your fictional protagonist", "Create a character who carries a disguised version of a real challenge.", [
                    WorksheetField("character", "Character name, role, and setting", multiline: false),
                    WorksheetField("burden", "What symbolic object or rule have they been forced to carry?"),
                    WorksheetField("turningPoint", "What unexpected ally or doorway appears in their path?"),
                    WorksheetField("choice", "What bold choice does your protagonist make that changes the story?"),
                ]),
                reflect("cw2-r", "Write the turning-point scene", "Write 150 words showing your protagonist making that choice."),
            ], homework: HomeworkTemplate("Continue your protagonist's story", "Add one new scene to your fictionalized story in the Creative Writing Studio.", dueInDays: 7, frequency: .once, target: 1)),

            CourseModule(id: "cw-3", title: "Mazza's RES Poetry Therapy", summary: "Move from a resonant line of literature into your own two-stanza poem.", minutes: 18, steps: [
                learn("cw3-a", "The RES Tripartite Model", """
                Dr. Nicholas Mazza's Poetry Therapy framework moves through three stages:
                1. **R — Receptive / Prescriptive**: Reading a resonant line or passage and noticing where it vibrates in your body.
                2. **E — Expressive / Creative**: Writing your own verse in response, using line breaks to pace your breath.
                3. **S — Symbolic / Ceremonial**: Naming a closing refrain or truth to carry forward.
                """),
                library("cw3-lib", "breath presence heart healing wholeness compassion", "Choose one phrase from these library passages as your starting springboard:"),
                reflect("cw3-r", "Compose a Two-Stanza Response Poem", "Stanza 1: What my body has carried. Stanza 2: What my breath is choosing today. Let each line break be a slow exhale."),
                breathe("cw3-b", "Settle with coherent breathing", .coherent),
            ], homework: HomeworkTemplate("Write a poem in the Creative Writing Studio", "Use the Creative Writing Studio to draft and evaluate a poem using the 5-dimension rubric.", dueInDays: 7, frequency: .once, target: 1)),

            CourseModule(id: "cw-4", title: "Mythic Re-Authoring & The Future Horizon", summary: "Author a vivid scene of your life beyond the trauma horizon.", minutes: 18, steps: [
                learn("cw4-a", "Reclaiming authorship", "Trauma tries to freeze time so the past feels like the entire book. **Narrative re-authoring** acknowledges the chapters you survived while claiming full authorship over the chapters ahead."),
                worksheet("cw4-w", "Design a future scene", "Picture an ordinary day two years from now when you feel grounded and whole.", [
                    WorksheetField("setting", "Where are you, and what light, sounds, and objects surround you?"),
                    WorksheetField("people", "How do you relate to yourself and the people in your life?"),
                    WorksheetField("letterBack", "What one sentence does that future self whisper back to you today?"),
                ]),
                reflect("cw4-r", "Reflection", "How does your chest or breathing feel after inhabiting that future scene?"),
            ], homework: HomeworkTemplate("Future-self worldbuilding", "Expand your future scene in the Creative Writing Studio and run the Agency & Coherence evaluation.", dueInDays: 7, frequency: .once, target: 1)),
        ])
}
