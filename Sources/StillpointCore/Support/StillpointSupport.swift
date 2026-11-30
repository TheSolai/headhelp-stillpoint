import Foundation

/// Single source of truth for every way to reach the Stillpoint maintainers.
///
/// The app is deliberately offline-first: it never phones home. These constants are the
/// *only* outbound links in the product, and each one is opened explicitly by the user
/// pressing a button.
public enum StillpointSupport {
    /// Marketing version of the app.
    public static let appVersion = "1.0.0"

    /// Where users send feedback, bug reports and questions.
    public static let contactEmail = "amrree@icloud.com"

    /// The public source repository.
    public static let repositoryURL = URL(string: "https://github.com/TheSolAI/headhelp-stillpoint")!

    /// Issue tracker for bug reports.
    public static let issuesURL = URL(string: "https://github.com/TheSolAI/headhelp-stillpoint/issues")!

    /// New-issue deep link with the template pre-selected.
    public static let newIssueURL = URL(string: "https://github.com/TheSolAI/headhelp-stillpoint/issues/new")!

    /// The showcase site.
    public static let showcaseURL = URL(string: "https://thesolai.github.io/headhelp-stillpoint/")!

    /// The maintainer's profile, for people who want to follow along.
    public static let authorURL = URL(string: "https://github.com/TheSolAI")!

    /// Where to send a donation. Stillpoint is MIT licensed and free forever; this is only
    /// for people who want to chip in.
    public static let donationsURL = URL(string: "https://monzo.me/annemarielee")!

    /// The maintainer's email, used as the subject-line-friendly address.
    public static var donationsLabel: String { "monzo.me/annemarielee" }

    /// Builds a `mailto:` URL with a pre-filled subject and body.
    ///
    /// - Parameters:
    ///   - subject: Subject line for the message.
    ///   - body: Message body. Keep it short — it is a first contact, not a form.
    ///   - appVersion: Version string appended to the body so reports are easy to triage.
    public static func mailtoURL(subject: String, body: String, appVersion: String? = nil) -> URL {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = contactEmail

        var fields = [
            "subject": subject,
            "body": body
        ]
        if let appVersion, !appVersion.isEmpty {
            fields["body"] = "\(body)\n\n—\nStillpoint \(appVersion) · macOS"
        }
        components.queryItems = fields
            .sorted { $0.key < $1.key }
            .map { URLQueryItem(name: $0.key, value: $0.value) }

        // URLComponents percent-encodes for us; guard against the impossible case of a nil URL.
        return components.url ?? URL(string: "mailto:\(contactEmail)")!
    }

    /// Ready-made messages for the situations the app actually raises.
    public enum Topic: String, CaseIterable, Sendable {
        case feedback = "Feedback"
        case bugReport = "Bug Report"
        case question = "Question"
        case crisisResource = "Crisis Resource Correction"
        case partnership = "Partnership"

        public var subjectPrefix: String {
            switch self {
            case .feedback: return "Stillpoint — Feedback"
            case .bugReport: return "Stillpoint — Bug Report"
            case .question: return "Stillpoint — Question"
            case .crisisResource: return "Stillpoint — Crisis Resource Correction"
            case .partnership: return "Stillpoint — Partnership"
            }
        }

        public var bodyTemplate: String {
            switch self {
            case .feedback:
                return "Hi Annemarie,\n\nI’ve been using Stillpoint and wanted to share some feedback.\n\nWhat I noticed:\n\nWhat would help:\n"
            case .bugReport:
                return "Hi Annemarie,\n\nI hit a problem in Stillpoint.\n\nWhat I did:\n\nWhat I expected:\n\nWhat happened instead:\n"
            case .question:
                return "Hi Annemarie,\n\nA quick question about Stillpoint:\n\n"
            case .crisisResource:
                return "Hi Annemarie,\n\nA crisis contact detail in Stillpoint needs updating.\n\nRegion:\n\nCurrent listing:\n\nCorrect listing:\n"
            case .partnership:
                return "Hi Annemarie,\n\nI'd like to talk about working together.\n\nWhat I'm building:\n\nWhat I'm thinking:\n"
            }
        }

        public func mailtoURL(appVersion: String? = nil) -> URL {
            StillpointSupport.mailtoURL(subject: subjectPrefix, body: bodyTemplate, appVersion: appVersion)
        }
    }
}
