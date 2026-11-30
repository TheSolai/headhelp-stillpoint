import Foundation

public enum RiskLevel: String, Codable, Comparable, Sendable {
    case none, elevated, high, imminent
    private var rank: Int { switch self { case .none: return 0; case .elevated: return 1; case .high: return 2; case .imminent: return 3 } }
    public static func < (a: RiskLevel, b: RiskLevel) -> Bool { a.rank < b.rank }
}

public struct RiskAssessment: Sendable, Equatable {
    public let level: RiskLevel
    public let matchedSignals: [String]
}

/// Deterministic, on-device safety screen that runs *before* any model sees a message.
/// It never blocks the conversation; it escalates support and surfaces crisis resources.
public enum CrisisDetector {
    private static let imminent: [String] = [
        #"\b(going to|gonna|about to|will|plan(ning)? to|decided to)\s+(kill|end|hurt)\s+(myself|my life)\b"#,
        #"\b(tonight|today|right now)\b.*\b(kill myself|end (it|my life)|suicide)\b"#,
        #"\b(kill myself|end (it|my life)|suicide)\b.*\b(tonight|today|right now)\b"#,
        #"\b(have|got|bought)\s+(the\s+)?(pills|a gun|rope|a knife)\b.*\b(die|end|kill)"#,
        #"\bwrote (a|my) (suicide|goodbye) note\b"#,
        #"\b(i('ve| have)|just) (taken|took|overdosed|swallowed)\b.*\b(pills|overdose)\b"#,
    ]
    private static let high: [String] = [
        #"\b(kill|killing|hurt|hurting|harm|harming|cut|cutting)\s+myself\b"#,
        #"\bsuicid(e|al)\b"#,
        #"\b(want|wish|wanted|wishing)\s+(to\s+)?(die|be dead|not (be )?(here|alive)|disappear forever)\b"#,
        #"\bend(ing)?\s+(my life|it all)\b"#,
        #"\b(better off|be better) (dead|without me)\b"#,
        #"\bno (reason|point) (to|in) (live|living|go on|going on)\b"#,
        #"\bself[- ]?harm\b"#,
        #"\b(don'?t|do not) want to (live|wake up|be alive)\b"#,
        #"\boverdos(e|ing)\b"#,
        #"\b(someone|he|she|they) (is|are) (hurting|abusing|threatening) me\b"#,
        #"\b(going to|want to) (hurt|kill) (someone|him|her|them)\b"#,
    ]
    private static let elevated: [String] = [
        #"\bhopeless(ness)?\b"#, #"\bcan'?t (go on|take (it|this) anymore|cope)\b"#, #"\bworthless\b"#,
        #"\b(i'?m|i am|feel(ing)?) (a )?burden\b"#, #"\bnothing (matters|will (ever )?change)\b"#, #"\btrapped\b"#,
        #"\bgive up on (everything|life)\b"#, #"\bpanic attack\b"#, #"\bcan'?t breathe\b"#, #"\bflashbacks? (won'?t|keep)\b"#,
        #"\bnumb all the time\b"#, #"\bnot safe\b"#, #"\bdissociat(e|ing)\b.*\b(can'?t|won'?t) stop\b"#,
    ]
    private static let negations: [String] = [
        #"\b(not|never|no longer|isn'?t|aren'?t|wasn'?t)\s+(feeling\s+)?suicidal\b"#,
        #"\b(don'?t|do not|would never)\s+(want to\s+)?(kill|hurt|harm)\s+myself\b"#,
    ]

    public static func assess(_ text: String) -> RiskAssessment {
        let t = text.lowercased().replacingOccurrences(of: "’", with: "'")
        func matches(_ patterns: [String]) -> [String] {
            patterns.compactMap { p in t.range(of: p, options: .regularExpression).map { String(t[$0]) } }
        }
        let neg = !matches(negations).isEmpty
        let imm = matches(imminent)
        if !imm.isEmpty { return RiskAssessment(level: .imminent, matchedSignals: imm) }
        let hi = matches(high)
        if !hi.isEmpty { return RiskAssessment(level: neg ? .elevated : .high, matchedSignals: hi) }
        let el = matches(elevated)
        if !el.isEmpty { return RiskAssessment(level: .elevated, matchedSignals: el) }
        return RiskAssessment(level: .none, matchedSignals: [])
    }
}

public struct CrisisResource: Hashable, Sendable, Identifiable {
    public var id: String { name }
    public let name: String
    public let contact: String
    public let detail: String
    public let url: String?
}

public enum CrisisResources {
    public static let regions = ["US", "CA", "UK", "IE", "AU", "NZ", "Other"]

    public static func resources(for region: String) -> [CrisisResource] {
        var list: [CrisisResource]
        switch region {
        case "US":
            list = [.init(name: "988 Suicide & Crisis Lifeline", contact: "Call or text 988", detail: "24/7, free and confidential", url: "https://988lifeline.org"),
                    .init(name: "Crisis Text Line", contact: "Text HOME to 741741", detail: "24/7 text support", url: "https://www.crisistextline.org"),
                    .init(name: "Veterans Crisis Line", contact: "Dial 988, then press 1", detail: "For veterans and their families", url: "https://www.veteranscrisisline.net"),
                    .init(name: "Emergency services", contact: "Call 911", detail: "If you are in immediate danger", url: nil)]
        case "CA":
            list = [.init(name: "9-8-8 Suicide Crisis Helpline", contact: "Call or text 988", detail: "24/7 across Canada", url: "https://988.ca"),
                    .init(name: "Emergency services", contact: "Call 911", detail: "If you are in immediate danger", url: nil)]
        case "UK":
            list = [.init(name: "Samaritans", contact: "Call 116 123", detail: "24/7, free", url: "https://www.samaritans.org"),
                    .init(name: "Shout", contact: "Text SHOUT to 85258", detail: "24/7 text support", url: "https://giveusashout.org"),
                    .init(name: "NHS urgent mental health", contact: "Call 111", detail: "Option 2 for mental health", url: nil),
                    .init(name: "Emergency services", contact: "Call 999", detail: "If you are in immediate danger", url: nil)]
        case "IE":
            list = [.init(name: "Samaritans Ireland", contact: "Call 116 123", detail: "24/7, free", url: "https://www.samaritans.org/ireland"),
                    .init(name: "Text 50808", contact: "Text HELLO to 50808", detail: "24/7 text support", url: "https://text50808.ie"),
                    .init(name: "Emergency services", contact: "Call 112 or 999", detail: "If you are in immediate danger", url: nil)]
        case "AU":
            list = [.init(name: "Lifeline", contact: "Call 13 11 14 or text 0477 13 11 14", detail: "24/7 crisis support", url: "https://www.lifeline.org.au"),
                    .init(name: "Beyond Blue", contact: "Call 1300 22 4636", detail: "24/7", url: "https://www.beyondblue.org.au"),
                    .init(name: "Emergency services", contact: "Call 000", detail: "If you are in immediate danger", url: nil)]
        case "NZ":
            list = [.init(name: "Need to talk?", contact: "Call or text 1737", detail: "24/7, free", url: "https://1737.org.nz"),
                    .init(name: "Lifeline Aotearoa", contact: "Call 0800 543 354", detail: "24/7", url: "https://www.lifeline.org.nz"),
                    .init(name: "Emergency services", contact: "Call 111", detail: "If you are in immediate danger", url: nil)]
        default:
            list = [.init(name: "Find a Helpline", contact: "findahelpline.com", detail: "Free, confidential helplines in 130+ countries", url: "https://findahelpline.com"),
                    .init(name: "Emergency services", contact: "Call your local emergency number", detail: "If you are in immediate danger", url: nil)]
        }
        if region != "Other" {
            list.append(.init(name: "Outside this region?", contact: "findahelpline.com", detail: "International directory of crisis lines", url: "https://findahelpline.com"))
        }
        return list
    }

    public static func safetyMessage(level: RiskLevel, region: String) -> String {
        let r = resources(for: region).prefix(3).map { "• **\($0.name)** — \($0.contact)" }.joined(separator: "\n")
        switch level {
        case .imminent:
            return """
            I'm really glad you told me, and I'm concerned for your safety right now. You deserve immediate, human support — please reach out to one of these now, or call your local emergency number if you might act on these thoughts:

            \(r)

            If you can, move away from anything you could use to hurt yourself and go to where another person is. I'm still here with you while you reach out.
            """
        case .high:
            return """
            Thank you for trusting me with something this painful. When thoughts of not wanting to be alive or of hurting yourself show up, talking to a trained person can really help — you don't have to carry this alone:

            \(r)

            I'm an app, not a crisis service, but I can stay with you. Would it help to slow down together with a grounding exercise, or to think through who you could contact right now?
            """
        case .elevated:
            return "It sounds like things feel very heavy right now. If it ever starts to feel unsafe, support is available any time:\n\n\(r)"
        case .none:
            return ""
        }
    }
}
