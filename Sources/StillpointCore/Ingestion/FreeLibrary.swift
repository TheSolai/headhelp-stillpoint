import Foundation

/// A resource in Stillpoint's free library.
///
/// Every entry here is either **public domain** (bundled with the app) or **explicitly licensed
/// for free redistribution** (fetched from the publisher's own site). Nothing in this catalogue
/// is copyrighted material offered without permission, and nothing is behind a paywall.
public struct FreeLibraryResource: Identifiable, Hashable, Sendable {
    public enum Focus: String, CaseIterable, Sendable {
        case stress = "Stress & Regulation"
        case mind = "Mind & Attention"
        case stoic = "Stoicism"
        case psychology = "Psychology"
        case recovery = "Depression & Recovery"

        public var symbol: String {
            switch self {
            case .stress: return "leaf.fill"
            case .mind: return "brain.head.profile.fill"
            case .stoic: return "laurel.leading"
            case .psychology: return "books.vertical.fill"
            case .recovery: return "heart.text.square.fill"
            }
        }
    }

    public let id: String
    public let title: String
    public let author: String
    public let summary: String
    public let focus: Focus
    public let licence: String
    public let licenceURL: URL?
    public let sourceName: String
    public let sourceURL: URL

    /// Set when the text ships inside the app bundle.
    public let bundledFileName: String?

    /// Set when the file can be fetched directly, so the app can install it in one tap.
    public let downloadURL: URL?

    /// The file name the downloaded copy is saved under, so it indexes with a sensible title.
    public var installFileName: String {
        bundledFileName ?? "\(title) (\(author)).pdf"
    }

    public var isBundled: Bool { bundledFileName != nil }
    public var canInstallDirectly: Bool { bundledFileName != nil || downloadURL != nil }
}

/// The free library catalogue.
///
/// The bundled texts are public domain (Standard Ebooks, CC0 1.0), so they can ship with the
/// app and be redistributed freely. The World Health Organization guides are released under
/// CC BY-NC-SA 3.0 IGO; they are not bundled — the app fetches them straight from WHO's own
/// repository, so the licence terms are honoured exactly as WHO intended.
public enum FreeLibrary {
    /// The folder inside the app bundle that holds the bundled texts.
    public static let bundleFolderName = "FreeLibrary"

    public static let cc0 = "CC0 1.0 Universal Public Domain Dedication"
    public static let cc0URL = URL(string: "https://creativecommons.org/publicdomain/zero/1.0/")!
    public static let ccByNcSa = "CC BY-NC-SA 3.0 IGO"
    public static let ccByNcSaURL = URL(string: "https://creativecommons.org/licenses/by-nc-sa/3.0/igo/")!

    public static let all: [FreeLibraryResource] = bundled + downloadable + linked

    /// Public-domain texts that ship with the app.
    public static let bundled: [FreeLibraryResource] = [
        FreeLibraryResource(
            id: "james-pragmatism",
            title: "Pragmatism",
            author: "William James",
            summary: "How ideas get judged by what they do rather than what they are. James works through habit, attention and the self in plain, unhurried English — the best of his books for anyone who wants philosophy of mind to be usable.",
            focus: .mind,
            licence: cc0,
            licenceURL: cc0URL,
            sourceName: "Standard Ebooks",
            sourceURL: URL(string: "https://standardebooks.org/ebooks/william-james/pragmatism")!,
            bundledFileName: "Pragmatism (William James).md",
            downloadURL: nil
        ),
        FreeLibraryResource(
            id: "james-varieties",
            title: "The Varieties of Religious Experience",
            author: "William James",
            summary: "A study of what people actually experience when it matters most — and an unusually humane argument that the odd cases are the informative ones. Long, and worth it.",
            focus: .psychology,
            licence: cc0,
            licenceURL: cc0URL,
            sourceName: "Standard Ebooks",
            sourceURL: URL(string: "https://standardebooks.org/ebooks/william-james/the-varieties-of-religious-experience")!,
            bundledFileName: "The Varieties of Religious Experience (William James).md",
            downloadURL: nil
        ),
        FreeLibraryResource(
            id: "james-pluralistic-universe",
            title: "A Pluralistic Universe",
            author: "William James",
            summary: "James argues that reality is more various than any single system allows, and that our experience of it is made of things rather than stuff. Dense, and it changes how you read everything else.",
            focus: .mind,
            licence: cc0,
            licenceURL: cc0URL,
            sourceName: "Standard Ebooks",
            sourceURL: URL(string: "https://standardebooks.org/ebooks/william-james/a-pluralistic-universe")!,
            bundledFileName: "A Pluralistic Universe (William James).md",
            downloadURL: nil
        ),
        FreeLibraryResource(
            id: "marcus-aurelius-meditations",
            title: "Meditations",
            author: "Marcus Aurelius",
            summary: "Twelve books of private notes written to himself, probably by a Roman emperor with an army. Two thousand years old and still the sharpest thing ever written about reacting badly to your own day.",
            focus: .stoic,
            licence: cc0,
            licenceURL: cc0URL,
            sourceName: "Standard Ebooks",
            sourceURL: URL(string: "https://standardebooks.org/ebooks/marcus-aurelius/meditations/george-long")!,
            bundledFileName: "Meditations (Marcus Aurelius).md",
            downloadURL: nil
        )
    ]

    /// WHO guides the app can fetch and install directly from WHO's repository.
    public static let downloadable: [FreeLibraryResource] = [
        FreeLibraryResource(
            id: "who-doing-what-matters",
            title: "Doing What Matters in Times of Stress",
            author: "World Health Organization",
            summary: "An illustrated guide to grounding, unhooking from unhelpful thoughts, acting on your values and making room — drawn and written for ordinary people in difficult circumstances. The single most useful free document in this list.",
            focus: .stress,
            licence: ccByNcSa,
            licenceURL: ccByNcSaURL,
            sourceName: "WHO IRIS",
            sourceURL: URL(string: "https://iris.who.int/handle/10665/331901")!,
            bundledFileName: nil,
            downloadURL: URL(string: "https://iris.who.int/server/api/core/bitstreams/65bb7c04-5180-4773-a0d8-0d5be2cc35a0/content")!
        ),
        FreeLibraryResource(
            id: "who-problem-management-plus",
            title: "Problem Management Plus (PM+)",
            author: "World Health Organization",
            summary: "An eight-session course built on problem-solving therapy and behavioural activation, written so that trained-and-supervised helpers can run it. Grounded in the same CBT tradition Stillpoint's courses draw on.",
            focus: .recovery,
            licence: ccByNcSa,
            licenceURL: ccByNcSaURL,
            sourceName: "WHO IRIS",
            sourceURL: URL(string: "https://iris.who.int/handle/10665/375604")!,
            bundledFileName: nil,
            downloadURL: URL(string: "https://iris.who.int/server/api/core/bitstreams/0d493975-285d-4d0b-86b1-2365cfe45748/content")!
        ),
        FreeLibraryResource(
            id: "who-self-help-plus",
            title: "Self-Help Plus (SH+)",
            author: "World Health Organization",
            summary: "A group stress-management course for adults living through adversity. Gentle, practical and non-clinical — a good companion to Stillpoint's own stress regulation material.",
            focus: .stress,
            licence: ccByNcSa,
            licenceURL: ccByNcSaURL,
            sourceName: "WHO IRIS",
            sourceURL: URL(string: "https://iris.who.int/handle/10665/345349")!,
            bundledFileName: nil,
            downloadURL: URL(string: "https://iris.who.int/server/api/core/bitstreams/7e4e41e5-993b-468d-8eb5-f668d594fe14/content")!
        ),
        FreeLibraryResource(
            id: "who-group-ipt-depression",
            title: "Group Interpersonal Therapy for Depression",
            author: "World Health Organization",
            summary: "IPT for depression, written for groups. Its central idea — that depression is tangled up with current relationships, and untangling those relationships is the treatment — is one of the most useful things in this whole list.",
            focus: .recovery,
            licence: ccByNcSa,
            licenceURL: ccByNcSaURL,
            sourceName: "WHO IRIS",
            sourceURL: URL(string: "https://iris.who.int/handle/10665/250219")!,
            bundledFileName: nil,
            downloadURL: URL(string: "https://iris.who.int/server/api/core/bitstreams/c6f77a7c-950e-46f0-9e14-9010cf62b39c/content")!
        ),
        FreeLibraryResource(
            id: "who-group-problem-management-plus",
            title: "Group Problem Management Plus (Group PM+)",
            author: "World Health Organization",
            summary: "The group version of PM+, for adults affected by distress in communities exposed to adversity. Five sessions of problem management for people who do not have access to a therapist.",
            focus: .recovery,
            licence: ccByNcSa,
            licenceURL: ccByNcSaURL,
            sourceName: "WHO IRIS",
            sourceURL: URL(string: "https://iris.who.int/handle/10665/334055")!,
            bundledFileName: nil,
            downloadURL: URL(string: "https://iris.who.int/server/api/core/bitstreams/fc9d0e0c-e50e-4720-a902-3f4d77e6a909/content")!
        )
    ]

    /// Further free classics the app links to rather than shipping.
    public static let linked: [FreeLibraryResource] = [
        FreeLibraryResource(
            id: "ramacharaka-breath",
            title: "The Hindu Yogi Science of Breath",
            author: "Yogi Ramacharaka",
            summary: "A 1904 manual on breathing as a practice of attention. Still the clearest public-domain introduction to pranayama there is.",
            focus: .stress,
            licence: "Public domain",
            licenceURL: URL(string: "https://www.gutenberg.org/ebooks/"),
            sourceName: "Project Gutenberg",
            sourceURL: URL(string: "https://www.gutenberg.org/ebooks/search/?query=%22Hindu+Yogi+Science+of+Breath%22")!,
            bundledFileName: nil,
            downloadURL: nil
        ),
        FreeLibraryResource(
            id: "oupensky-evolution",
            title: "The Psychology of Man's Possible Evolution",
            author: "P. D. Ouspensky",
            summary: "A 1905 exploration of the idea that humans might develop new faculties — a frame for thinking about change that sits oddly well next to Stillpoint's self-discovery work.",
            focus: .mind,
            licence: "Public domain",
            licenceURL: URL(string: "https://www.gutenberg.org/ebooks/"),
            sourceName: "Project Gutenberg",
            sourceURL: URL(string: "https://www.gutenberg.org/ebooks/search/?query=%22Psychology+of+Man%27s+Possible+Evolution%22")!,
            bundledFileName: nil,
            downloadURL: nil
        ),
        FreeLibraryResource(
            id: "vivekananda-raja-yoga",
            title: "Raja Yoga",
            author: "Swami Vivekananda",
            summary: "Vivekananda on concentration, discipline and the mind as a trainable instrument. A century old, and the chapters on mental discipline have lost nothing.",
            focus: .mind,
            licence: "Public domain",
            licenceURL: URL(string: "https://www.gutenberg.org/ebooks/"),
            sourceName: "Project Gutenberg",
            sourceURL: URL(string: "https://www.gutenberg.org/ebooks/search/?query=Vivekananda+%22Raja+Yoga%22")!,
            bundledFileName: nil,
            downloadURL: nil
        ),
        FreeLibraryResource(
            id: "besant-thought-forms",
            title: "Thought-Forms",
            author: "Annie Besant & Charles Leadbeater",
            summary: "A 1908 guide to visualisation — how the shape of a thought changes the feeling it carries. Long out of fashion, and genuinely practical when you are trying to change how something lands in your body.",
            focus: .psychology,
            licence: "Public domain",
            licenceURL: URL(string: "https://www.gutenberg.org/ebooks/"),
            sourceName: "Project Gutenberg",
            sourceURL: URL(string: "https://www.gutenberg.org/ebooks/search/?query=Besant+%22Thought-Forms%22")!,
            bundledFileName: nil,
            downloadURL: nil
        ),
        FreeLibraryResource(
            id: "jung-psychological-types",
            title: "The Psychological Types",
            author: "C. G. Jung",
            summary: "Jung's 1921 introduction of introvert and extrovert, thinking and feeling, judging and perceiving. The book every later personality typology is arguing with.",
            focus: .psychology,
            licence: "Public domain",
            licenceURL: URL(string: "https://www.gutenberg.org/ebooks/"),
            sourceName: "Project Gutenberg",
            sourceURL: URL(string: "https://www.gutenberg.org/ebooks/search/?query=Jung+%22Psychological+Types%22")!,
            bundledFileName: nil,
            downloadURL: nil
        ),
        FreeLibraryResource(
            id: "gandhi-experiments",
            title: "The Story of My Experiments with Truth",
            author: "Mahatma Gandhi",
            summary: "Gandhi's autobiography, in which the method of the book — trying a thing, watching what happens, changing course — is the argument. An unusual read for anyone working on self-change.",
            focus: .psychology,
            licence: "Public domain",
            licenceURL: URL(string: "https://www.gutenberg.org/ebooks/"),
            sourceName: "Project Gutenberg",
            sourceURL: URL(string: "https://www.gutenberg.org/ebooks/search/?query=Gandhi+%22Experiments+with+Truth%22")!,
            bundledFileName: nil,
            downloadURL: nil
        ),
        FreeLibraryResource(
            id: "keller-story-of-my-life",
            title: "The Story of My Life",
            author: "Helen Keller",
            summary: "Keller's own account of learning to perceive the world without sight or sound. One of the great first-person accounts of what attention and persistence actually feel like.",
            focus: .recovery,
            licence: "Public domain",
            licenceURL: URL(string: "https://www.gutenberg.org/ebooks/"),
            sourceName: "Project Gutenberg",
            sourceURL: URL(string: "https://www.gutenberg.org/ebooks/search/?query=Helen+Keller+%22Story+of+My+Life%22")!,
            bundledFileName: nil,
            downloadURL: nil
        ),
        FreeLibraryResource(
            id: "coue-autosuggestion",
            title: "The Practice of Autosuggestion",
            author: "Émile Coué",
            summary: "Coué's 1922 book on the technique he popularised — repeating a phrase designed to let the suggestion take hold. A curious historical artefact and a genuinely interesting argument about how belief and suggestion interact.",
            focus: .mind,
            licence: "Public domain",
            licenceURL: URL(string: "https://www.gutenberg.org/ebooks/"),
            sourceName: "Project Gutenberg",
            sourceURL: URL(string: "https://www.gutenberg.org/ebooks/search/?query=Coue+%22Practice+of+Autosuggestion%22")!,
            bundledFileName: nil,
            downloadURL: nil
        )
    ]

    // MARK: - Locating bundled files

    /// Directory holding the bundled texts inside the app bundle, if the app was built as a bundle.
    public static var bundledDirectory: URL? {
        Bundle.main.url(forResource: bundleFolderName, withExtension: nil)
    }

    /// Directory holding the bundled texts when running from a source checkout (`swift run`, tests).
    public static var sourceCheckoutDirectory: URL? {
        // Sources/StillpointCore/Ingestion/FreeLibrary.swift -> package root -> Resources/FreeLibrary
        let packageRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()   // Ingestion
            .deletingLastPathComponent()   // StillpointCore
            .deletingLastPathComponent()   // Sources
            .deletingLastPathComponent()   // package root
        let candidate = packageRoot.appendingPathComponent("Resources", isDirectory: true)
            .appendingPathComponent(bundleFolderName, isDirectory: true)
        return FileManager.default.fileExists(atPath: candidate.path) ? candidate : nil
    }

    /// Where a bundled resource can be read from.
    public static func fileURL(for resource: FreeLibraryResource) -> URL? {
        guard let fileName = resource.bundledFileName else { return nil }
        if let bundledDirectory {
            let candidate = bundledDirectory.appendingPathComponent(fileName)
            if FileManager.default.fileExists(atPath: candidate.path) { return candidate }
        }
        if let sourceCheckoutDirectory {
            let candidate = sourceCheckoutDirectory.appendingPathComponent(fileName)
            if FileManager.default.fileExists(atPath: candidate.path) { return candidate }
        }
        return nil
    }

    /// The bundled texts that are actually present on this machine.
    public static var availableBundled: [FreeLibraryResource] {
        bundled.filter { fileURL(for: $0) != nil }
    }
}
