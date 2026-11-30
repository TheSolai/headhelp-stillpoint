import Foundation

public struct DailyMoodPoint: Identifiable, Sendable {
    public var id: String { dayKey }
    public let dayKey: String
    public let date: Date
    public let mood: Double
    public let distress: Double
    public let energy: Double
}

public struct DailyPracticePoint: Identifiable, Sendable {
    public var id: String { dayKey }
    public let dayKey: String
    public let date: Date
    public let minutes: Double
    public let sessions: Int
}

public struct TherapeuticRecommendation: Identifiable, Sendable {
    public enum Kind: String, Sendable {
        case stabilization, courseModule, homework, journaling, quickExercise, writing
    }
    public let id = UUID()
    public let kind: Kind
    public let title: String
    public let detail: String
    public let symbol: String
    public let targetCourseID: String?
    public let targetModuleID: String?
    public let targetExerciseID: String?
}

public struct ProgressSummary: Sendable {
    public var currentStreak: Int
    public var longestStreak: Int
    public var totalSessions: Int
    public var completedModules: Int
    public var totalPracticeMinutes: Int
    public var minutesThisWeek: Int
    public var journalCount: Int
    public var journalWords: Int
    public var homeworkPending: Int
    public var homeworkCompleted: Int
    public var averageMood7d: Double?
    public var averageDistress7d: Double?
    public var moodTrendDelta: Double
    public var averageSessionDistressDrop: Double?
}

/// Computes streaks, mood/distress trends, session effectiveness, and personalised therapeutic recommendations.
public enum ProgressAnalytics {
    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    public static func summary(
        checkIns: [MoodCheckIn],
        sessions: [SessionRecord],
        courses: [CourseProgress],
        journals: [JournalEntry],
        homework: [HomeworkAssignment],
        now: Date = Date()
    ) -> ProgressSummary {
        let cal = Calendar.current
        var activeDays = Set<String>()
        for c in checkIns { activeDays.insert(dayFormatter.string(from: c.date)) }
        for s in sessions { activeDays.insert(dayFormatter.string(from: s.startedAt)) }
        for j in journals { activeDays.insert(dayFormatter.string(from: j.createdAt)) }

        let (curStreak, bestStreak) = streaks(days: activeDays, now: now)
        let totalSecs = sessions.reduce(0) { $0 + max($1.activeSeconds, $1.completed ? $1.plannedMinutes * 60 : 0) }
        let weekAgo = cal.date(byAdding: .day, value: -7, to: now) ?? now
        let twoWeeksAgo = cal.date(byAdding: .day, value: -14, to: now) ?? now

        let weekSecs = sessions.filter { $0.startedAt >= weekAgo }.reduce(0) {
            $0 + max($1.activeSeconds, $1.completed ? $1.plannedMinutes * 60 : 0)
        }

        let recent7 = checkIns.filter { $0.date >= weekAgo }
        let prev7 = checkIns.filter { $0.date >= twoWeeksAgo && $0.date < weekAgo }
        let avgMood = recent7.isEmpty ? nil : Double(recent7.map(\.mood).reduce(0, +)) / Double(recent7.count)
        let avgDistress = recent7.isEmpty ? nil : Double(recent7.map(\.distress).reduce(0, +)) / Double(recent7.count)
        let prevMood = prev7.isEmpty ? nil : Double(prev7.map(\.mood).reduce(0, +)) / Double(prev7.count)
        let delta: Double = {
            if let a = avgMood, let b = prevMood { return a - b }
            return 0
        }()

        let drops = sessions.compactMap { s -> Int? in
            guard let pre = s.preDistress, let post = s.postDistress else { return nil }
            return pre - post
        }
        let avgDrop = drops.isEmpty ? nil : Double(drops.reduce(0, +)) / Double(drops.count)

        let completedMods = Set(courses.flatMap(\.completedModuleIDs)).count
        let pendingHW = homework.filter { $0.status == .notStarted || $0.status == .inProgress }.count
        let doneHW = homework.filter { $0.status == .completed }.count

        return ProgressSummary(
            currentStreak: curStreak,
            longestStreak: bestStreak,
            totalSessions: sessions.filter(\.completed).count,
            completedModules: completedMods,
            totalPracticeMinutes: totalSecs / 60,
            minutesThisWeek: weekSecs / 60,
            journalCount: journals.count,
            journalWords: journals.reduce(0) { $0 + $1.wordCount },
            homeworkPending: pendingHW,
            homeworkCompleted: doneHW,
            averageMood7d: avgMood,
            averageDistress7d: avgDistress,
            moodTrendDelta: delta,
            averageSessionDistressDrop: avgDrop
        )
    }

    public static func moodSeries(checkIns: [MoodCheckIn], days: Int = 30, now: Date = Date()) -> [DailyMoodPoint] {
        let cal = Calendar.current
        let start = cal.date(byAdding: .day, value: -(days - 1), to: cal.startOfDay(for: now)) ?? now
        let filtered = checkIns.filter { $0.date >= start }
        let grouped = Dictionary(grouping: filtered) { dayFormatter.string(from: $0.date) }
        return grouped.keys.sorted().compactMap { key in
            guard let items = grouped[key], let first = items.first else { return nil }
            let n = Double(items.count)
            return DailyMoodPoint(
                dayKey: key,
                date: dayFormatter.date(from: key) ?? first.date,
                mood: Double(items.map(\.mood).reduce(0, +)) / n,
                distress: Double(items.map(\.distress).reduce(0, +)) / n,
                energy: Double(items.map(\.energy).reduce(0, +)) / n
            )
        }
    }

    public static func practiceSeries(sessions: [SessionRecord], days: Int = 14, now: Date = Date()) -> [DailyPracticePoint] {
        let cal = Calendar.current
        let start = cal.date(byAdding: .day, value: -(days - 1), to: cal.startOfDay(for: now)) ?? now
        var points: [DailyPracticePoint] = []
        for offset in 0..<days {
            guard let d = cal.date(byAdding: .day, value: offset, to: start) else { continue }
            let key = dayFormatter.string(from: d)
            let matching = sessions.filter { dayFormatter.string(from: $0.startedAt) == key }
            let mins = matching.reduce(0.0) { $0 + Double(max($1.activeSeconds, $1.completed ? $1.plannedMinutes * 60 : 0)) / 60.0 }
            points.append(DailyPracticePoint(dayKey: key, date: d, minutes: mins, sessions: matching.count))
        }
        return points
    }

    public static func recommendations(
        profile: UserProfile,
        checkIns: [MoodCheckIn],
        sessions: [SessionRecord],
        courses: [CourseProgress],
        journals: [JournalEntry],
        homework: [HomeworkAssignment]
    ) -> [TherapeuticRecommendation] {
        var recs: [TherapeuticRecommendation] = []
        let completedSet = Set(courses.flatMap(\.completedModuleIDs))

        // 1. High recent distress -> immediate stabilization
        if let latest = checkIns.first, latest.distress >= 7 {
            recs.append(TherapeuticRecommendation(
                kind: .stabilization,
                title: "High distress noted (\(latest.distress)/10) — try 5-4-3-2-1 Grounding",
                detail: "Sensory grounding and extended-exhale breathing signal safety to your nervous system before deeper reflection.",
                symbol: "shield.lefthalf.filled",
                targetCourseID: "stabilization",
                targetModuleID: "stab-2",
                targetExerciseID: "grounding-54321"
            ))
        }

        // 2. Next uncompleted course module (prioritising preferred frameworks)
        let orderedCourses = Curriculum.courses.sorted { a, b in
            let pa = profile.preferredFrameworks.contains(a.framework) ? 0 : 1
            let pb = profile.preferredFrameworks.contains(b.framework) ? 0 : 1
            return pa < pb
        }
        if let nextPair = orderedCourses.lazy.compactMap({ c -> (Course, CourseModule)? in
            guard let m = c.modules.first(where: { !completedSet.contains($0.id) }) else { return nil }
            return (c, m)
        }).first {
            recs.append(TherapeuticRecommendation(
                kind: .courseModule,
                title: "Continue \(nextPair.0.title): \(nextPair.1.title)",
                detail: "\(nextPair.1.summary) (\(nextPair.1.minutes) min guided session).",
                symbol: nextPair.0.framework.symbol,
                targetCourseID: nextPair.0.id,
                targetModuleID: nextPair.1.id,
                targetExerciseID: nil
            ))
        }

        // 3. Pending or due homework
        let dueHW = homework.filter { $0.status == .notStarted || $0.status == .inProgress }.sorted { $0.dueDate < $1.dueDate }
        if let firstHW = dueHW.first {
            recs.append(TherapeuticRecommendation(
                kind: .homework,
                title: "Practice assignment: \(firstHW.title)",
                detail: firstHW.instructions,
                symbol: "checkmark.seal.fill",
                targetCourseID: firstHW.sourceCourseID,
                targetModuleID: firstHW.sourceModuleID,
                targetExerciseID: nil
            ))
        }

        // 4. Journaling prompt if no entry today
        let todayKey = dayFormatter.string(from: Date())
        let wroteToday = journals.contains { dayFormatter.string(from: $0.createdAt) == todayKey }
        if !wroteToday {
            recs.append(TherapeuticRecommendation(
                kind: .journaling,
                title: "Today's reflection: \"\(JournalPrompts.prompt())\"",
                detail: "A few sentences in your encrypted journal help consolidate insights from your sessions.",
                symbol: "book.closed.fill",
                targetCourseID: nil,
                targetModuleID: nil,
                targetExerciseID: nil
            ))
        }

        return Array(recs.prefix(4))
    }

    private static func streaks(days: Set<String>, now: Date) -> (current: Int, longest: Int) {
        guard !days.isEmpty else { return (0, 0) }
        let cal = Calendar.current
        let sorted = days.sorted()
        var longest = 1
        var run = 1
        if sorted.count > 1 {
            for i in 1..<sorted.count {
                if let d1 = dayFormatter.date(from: sorted[i - 1]),
                   let d2 = dayFormatter.date(from: sorted[i]),
                   cal.dateComponents([.day], from: d1, to: d2).day == 1 {
                    run += 1
                    longest = max(longest, run)
                } else {
                    run = 1
                }
            }
        }
        var current = 0
        var cursor = cal.startOfDay(for: now)
        if !days.contains(dayFormatter.string(from: cursor)),
           let yesterday = cal.date(byAdding: .day, value: -1, to: cursor),
           days.contains(dayFormatter.string(from: yesterday)) {
            cursor = yesterday
        }
        while days.contains(dayFormatter.string(from: cursor)) {
            current += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prev
        }
        return (current, max(longest, current))
    }
}
