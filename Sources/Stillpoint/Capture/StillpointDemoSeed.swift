import Foundation
import SwiftUI
import StillpointCore

/// Synthetic demonstration content for the showcase screenshots.
///
/// The screenshots in the README, the showcase site and the promo video are captured from the
/// real app — but never from anyone's real vault. This seed fills a *throwaway* data directory
/// with original, invented material so the UI can be shown populated rather than empty, and so
/// no real journal, mood history or book ever reaches a published image.
///
/// Everything written here is fictional. The names, reflections and figures are invented.
@MainActor
enum StillpointDemoSeed {

    static func seed(_ state: AppState) async {
        step("profile")
        seedProfile(state)
        step("mood history")
        seedMoodHistory(state)
        step("journal")
        seedJournal(state)
        step("course progress")
        seedCourseProgress(state)
        step("sessions")
        seedSessions(state)
        step("homework")
        seedHomework(state)
        step("writing")
        seedWriting(state)
        step("book")
        await seedBook(state)
        step("free library")
        await seedFreeLibrary(state)
        step("conversation")
        seedConversation(state)
        step("done")
    }

    /// Prints a seed step and flushes it, so a run that stops early leaves a trace.
    private static func step(_ name: String) {
        print("CAPTURE_SEED \(name)")
        fflush(stdout)
    }
    /// Installs the public-domain texts that ship with the app, plus one of the World Health
    /// Organization guides fetched from WHO's own repository — so the Library screenshots show
    /// a real, populated library rather than an empty one.
    private static func seedFreeLibrary(_ state: AppState) async {
        for resource in FreeLibrary.bundled {
            await state.installFreeLibraryResource(resource)
        }
        if let who = FreeLibrary.downloadable.first(where: { $0.id == "who-doing-what-matters" }) {
            await state.installFreeLibraryResource(who)
        }

        // Open a genuine public-domain text in the reader, so the Reader screenshot shows a
        // real classic rather than the invented demonstration document. Chapter 1 is the
        // title page; chapter 2 is the first lecture, which is the prose worth showing.
        if let pragmatism = state.books.first(where: {
            $0.status == .ready && $0.title.localizedCaseInsensitiveContains("Pragmatism")
        }) {
            await state.loadBookIntoReader(pragmatism.id, chapterIndex: 1)
        }
    }

    // MARK: - Profile

    private static func seedProfile(_ state: AppState) {
        state.profile.name = "Alex"
        state.profile.onboardingComplete = true
        state.profile.goals = [
            "Sleep through the night more often",
            "Notice the body before it flares",
            "Stop apologising for taking up space"
        ]
        state.profile.preferredFrameworks = [.somatic, .cbt]
        state.profile.aiMode = .onDevice
        state.profile.usageTrackingEnabled = true
        state.saveProfile()
    }

    // MARK: - Mood & distress history

    private static func seedMoodHistory(_ state: AppState) {
        var checkIns: [MoodCheckIn] = []
        let calendar = Calendar.current

        // Twenty-eight days of invented check-ins: a gentle upward drift in mood with a
        // dip in the middle, which gives the Progress charts something honest to draw.
        for dayOffset in stride(from: 27, through: 0, by: -1) {
            guard let day = calendar.date(byAdding: .day, value: -dayOffset, to: Date()) else { continue }

            let progress = Double(27 - dayOffset) / 27.0
            let dip = (dayOffset > 15 && dayOffset < 21) ? -1.6 : 0.0
            let mood = max(2, min(9, Int((3.4 + progress * 3.6 + dip).rounded())))
            let distress = max(0, min(9, Int((6.4 - progress * 3.8 - dip).rounded())))

            var checkIn = MoodCheckIn(mood: mood, distress: distress, energy: max(1, mood - 1))
            checkIn.date = calendar.date(bySettingHour: 8, minute: 15, second: 0, of: day) ?? day
            checkIn.context = .standalone
            checkIn.emotions = ["tired", "restless"].enumerated().map { index, label in
                index % 2 == 0 ? label : "grounded"
            }
            checkIn.bodySensations = ["tight chest", "warm hands"]
            checkIn.note = "Slept badly the night before. Managed the urge to push through it."
            checkIns.append(checkIn)
        }

        state.moodCheckIns = checkIns
        state.saveMoods()
    }

    // MARK: - Journal

    private static func seedJournal(_ state: AppState) {
        let entries: [(String, String, Int, [String])] = [
            (
                "Three minutes of longer exhale",
                """
                I did the coherent breathing before opening my laptop, which is the opposite of what I usually do.

                The first two minutes were uncomfortable. My chest felt tight and I kept wanting to check something on my phone. I stayed with the exhale anyway and around the third minute something in my shoulders let go. I did not feel "calm" — I felt less braced.

                I am writing this down because I want evidence that the practice works, not because I feel transformed.
                """,
                6,
                ["practice", "breathwork"]
            ),
            (
                "What the body was doing",
                """
                Walked to the corner and back and noticed my jaw was clenched the whole way. I did not know it was doing that.

                The interesting part was not the noticing, it was that nothing changed once I noticed. I expected to feel better the second I saw it. I did not. But I did stop adding to it.
                """,
                5,
                ["somatic", "awareness"]
            ),
            (
                "A smaller version of the thing I want",
                """
                Someone asked what I want from the year and I said "to be less anxious", which is the same as saying nothing.

                A smaller version: I want to be able to sit in a room with people and not be planning my escape the entire time.
                """,
                7,
                ["values", "reflection"]
            ),
            (
                "Recovery is not linear",
                """
                Bad week. I skipped two days and felt like I had failed the streak.

                The streak was never the point. The point is that I came back today. I am writing this at the kitchen table with tea and I am going to do ten minutes of the body scan and then stop.
                """,
                4,
                ["recovery", "self-compassion"]
            )
        ]

        state.journalEntries = entries.enumerated().map { index, entry in
            var item = JournalEntry(title: entry.0, plainText: entry.1, mood: entry.2)
            item.emotions = ["tired", "tender", "hopeful"].filter { _ in true }
            item.tags = entry.3
            item.createdAt = Calendar.current.date(byAdding: .day, value: -(index * 5 + 1), to: Date()) ?? Date()
            item.updatedAt = item.createdAt
            return item
        }
        state.saveJournals()
    }

    // MARK: - Course progress & sessions

    private static func seedCourseProgress(_ state: AppState) {
        var progress: [CourseProgress] = []

        // Foundations of Safety (trauma-informed stabilisation) fully completed.
        for course in Curriculum.courses {
            let completed: [String]
            switch course.id {
            case "stabilization": completed = course.modules.map(\.id)
            case "somatic": completed = Array(course.modules.prefix(3).map(\.id))
            case "cbt": completed = Array(course.modules.prefix(2).map(\.id))
            case "mindfulness": completed = Array(course.modules.prefix(1).map(\.id))
            default: completed = []
            }
            guard !completed.isEmpty else { continue }
            var item = CourseProgress(courseID: course.id)
            item.completedModuleIDs = completed
            item.startedAt = Calendar.current.date(byAdding: .day, value: -34, to: Date()) ?? Date()
            item.lastActivity = Calendar.current.date(byAdding: .day, value: -2, to: Date()) ?? Date()
            progress.append(item)
        }
        state.courseProgress = progress
        state.saveCourseProgress()
    }

    private static func seedSessions(_ state: AppState) {
        var records: [SessionRecord] = []
        let calendar = Calendar.current

        let modules = Curriculum.courses.flatMap { course in
            course.modules.map { (course.id, $0) }
        }

        for (index, entry) in modules.prefix(9).enumerated() {
            var record = SessionRecord(
                courseID: entry.0,
                moduleID: entry.1.id,
                moduleTitle: entry.1.title,
                plannedMinutes: entry.1.minutes
            )
            let started = calendar.date(byAdding: .day, value: -(index * 3 + 1), to: Date()) ?? Date()
            record.startedAt = started
            record.endedAt = started.addingTimeInterval(Double(entry.1.minutes * 60))
            record.activeSeconds = entry.1.minutes * 60
            record.completed = true
            record.preMood = 4 + (index % 3)
            record.postMood = 6 + (index % 4)
            record.preDistress = 7 - (index % 3)
            record.postDistress = 4 - (index % 3)
            record.summary = "Worked through the steps. The pacing exercise landed better than expected."
            records.append(record)
        }

        state.sessionRecords = records
        state.saveSessions()
    }

    // MARK: - Homework

    private static func seedHomework(_ state: AppState) {
        let calendar = Calendar.current
        let framework: TherapeuticFramework = .somatic

        var assignments: [HomeworkAssignment] = []

        var completed = HomeworkAssignment(
            title: "Three-minute coherent breathing, twice a day",
            instructions: "Before opening the laptop. Five breaths in, five out, six cycles.",
            framework: framework,
            dueDate: calendar.date(byAdding: .day, value: -1, to: Date()) ?? Date(),
            frequency: .daily,
            targetCount: 7
        )
        completed.status = .completed
        completed.completedAt = calendar.date(byAdding: .day, value: -2, to: Date())
        completed.completionCount = 7
        completed.helpfulness = 4
        completed.difficulty = 2
        completed.feedback = "Hardest bit was doing it before the day starts."
        assignments.append(completed)

        var inProgress = HomeworkAssignment(
            title: "Name the sensation, not the story",
            instructions: "When you notice a shift, write down the physical sensation first and the interpretation second.",
            framework: .cbt,
            dueDate: calendar.date(byAdding: .day, value: 2, to: Date()) ?? Date(),
            frequency: .daily,
            targetCount: 7
        )
        inProgress.status = .inProgress
        inProgress.completionCount = 3
        assignments.append(inProgress)

        let notStarted = HomeworkAssignment(
            title: "One sentence to your younger self",
            instructions: "Write it in the Writing Studio, then read it back tomorrow before deleting it.",
            framework: .complexPTSD,
            dueDate: calendar.date(byAdding: .day, value: 5, to: Date()) ?? Date(),
            frequency: .once
        )
        assignments.append(notStarted)

        var overdue = HomeworkAssignment(
            title: "Track your window of tolerance",
            instructions: "Log mood and distress each evening and notice where the edges are.",
            framework: .mindfulness,
            dueDate: calendar.date(byAdding: .day, value: -4, to: Date()) ?? Date(),
            frequency: .daily,
            targetCount: 7
        )
        overdue.completionCount = 2
        assignments.append(overdue)

        state.homeworkAssignments = assignments
        state.saveHomework()
    }

    // MARK: - Writing project

    private static func seedWriting(_ state: AppState) {
        var project = WritingProject(templateID: "values-compass", title: "Values Compass")
        project.responses = [
            "prompt-1": """
            The version of me that has made peace with something I still get angry about is someone who can hold the anger without it becoming the whole room. I do not have to forgive it to stop being consumed by it.
            """,
            "prompt-2": """
            Every Sunday evening, without fail, I sit with tea and write for twenty minutes about how the week actually went. Nobody checks. Nobody grades it. It has become the most reliable thing in my week.
            """,
            "prompt-3": """
            I would rather be unremarkable and honest than impressive and performing. The thing I keep reaching for — being seen, being impressive — I think is mostly about feeling safe enough to be seen.
            """
        ]
        project.scratchpadNotes = "The younger-self prompt is the hard one. Come back to it."
        project.totalFocusedSeconds = 4_200
        project.currentPromptIndex = 2
        project.reachedMilestones = ["milestone-1", "milestone-2"]
        project.updatedAt = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        project.createdAt = Calendar.current.date(byAdding: .day, value: -9, to: Date()) ?? Date()

        state.writingProjects = [project]
        state.saveWritingProjects()
    }

    // MARK: - Library book

    /// Writes an original, public-domain sample document and indexes it, so the Reader tab has
    /// real chapters, real search and real citations to show.
    private static func seedBook(_ state: AppState) async {
        let demoFolder = FileManager.default.temporaryDirectory
            .appendingPathComponent("stillpoint-demo-library", isDirectory: true)
        try? FileManager.default.createDirectory(at: demoFolder, withIntermediateDirectories: true)

        let url = demoFolder.appendingPathComponent("Settling the Nervous System (Stillpoint Demo).txt")
        if !FileManager.default.fileExists(atPath: url.path) {
            try? demoText.write(to: url, atomically: true, encoding: .utf8)
        }

        let existing = Set(state.books.filter { $0.status == .ready }.map(\.sourceFileName))
        guard !existing.contains(url.lastPathComponent) else { return }

        await state.importBooks(urls: [url], foundational: false)
    }

    // MARK: - Companion conversation

    private static func seedConversation(_ state: AppState) {
        var conversation = ChatConversation(title: "Why my chest tightens before meetings")
        conversation.memorySummary = "Working on noticing physical tension before it escalates. Prefers body-first approaches."
        conversation.messages = [
            ChatMessage(role: .user, text: """
                My chest tightens every time I have to speak in a meeting. I know it is anticipatory, but knowing has never stopped it. What am I missing?
                """),
            ChatMessage(role: .assistant, text: """
                It is worth noticing that knowing has never been the missing ingredient — you have already tried the cognitive route, and it is not that you are doing it wrong.

                Two things are worth separating. The first is the *sensation* itself: the tightness, where it sits, whether it is heat or pressure, whether your breath changes. Tracking that gives you something you can work with directly, without needing to argue yourself out of it.

                The second is the *anticipatory story* — the prediction about how the meeting will go. Often the body has already responded to that prediction several minutes before you consciously register it.

                For the next week, try this: when you notice the tightening, write down the sensation first and the prediction second. Sensation, then story. Not the other way around.

                Would it help to look at how this fits with the breathing practice you have been doing?
                """)
        ]
        conversation.messages[1].citations = []

        state.conversations = [conversation]
        state.activeConversationID = conversation.id
        state.saveConversations()
    }

    // MARK: - Sample text

    /// Original demonstration text, written for this project. It is not a quotation from any
    /// published work and carries no third-party copyright.
    private static let demoText = """
    # Chapter 1: The Body Keeps the Score

    Every system you have — the heart that races before you open the email, the shoulders that climb towards your ears on a crowded train, the stomach that drops before a hard conversation — is a record of something that happened. The body is not a bystander to experience. It is where experience is kept.

    This chapter introduces the central idea: that a nervous system which has been flooded repeatedly does not simply reset once the danger has passed. It stays tuned. It stays tuned because being tuned that way was once the correct response.

    ## The difference between a current emergency and an old one

    A current emergency is useful. A car pulls out in front of you and your body becomes very organised in a fraction of a second: blood moves to the large muscles, attention narrows, the digestive system pauses. This is not a malfunction. This is a system doing precisely what it was designed to do.

    An old emergency is the problem. The same organisation, when nothing is actually happening, keeps the body braced. The cost of staying braced is that the ordinary present — a conversation, a piece of work, a quiet evening — is experienced from inside a state designed for a crisis that has already ended.

    ## What "activated" actually looks like

    Activation is not only panic. It is much quieter than that, and much more common. It is the jaw you cannot unclench. It is the breath that is shallow but steady. It is the scanning quality of attention that finds the exit in a room before you have decided to look for it. It is doing perfectly well while also being on guard.

    Recognising the quiet forms matters, because the loud ones get treated and the quiet ones get ignored. You can be working, socialising, even relaxed, and still be running a protective system that never got the message that the danger ended.

    ## The window of tolerance

    The nervous system operates within a range of arousal that it can handle comfortably. Above that range is too much — the system takes over and takes the steering. Below it is too little — the system loses the capacity to act.

    Therapy, in most of its forms, is an attempt to widen this range. Not to move you permanently to a calm place, but to make the range wider, so that a difficult day lands somewhere you can stay present inside rather than somewhere you are pushed out of.

    ## What follows

    The next chapter looks at what actually changes the range, and why the body has to be included in the work. Understanding what happened is necessary. It is not, on its own, sufficient.
    """
}
