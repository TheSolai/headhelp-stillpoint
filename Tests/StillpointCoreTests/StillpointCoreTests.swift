import XCTest
@testable import StillpointCore

final class StillpointCoreTests: XCTestCase {

    // MARK: - 1. Encryption & Integrity Tests

    func testVaultCryptoSealOpenAndTamperDetection() throws {
        let key = VaultCrypto.generateKey()
        let crypto = VaultCrypto(masterKey: key)
        let message = Data("Private somatic journal entry with sensitive reflections.".utf8)

        let sealed = try crypto.seal(message, purpose: "journals")
        XCTAssertNotEqual(sealed, message)
        XCTAssertEqual(sealed.prefix(4), VaultCrypto.magic)

        let opened = try crypto.open(sealed, purpose: "journals")
        XCTAssertEqual(opened, message)

        // Wrong purpose AAD must fail
        XCTAssertThrowsError(try crypto.open(sealed, purpose: "conversations"))

        // Bit-flip tampering must fail authentication
        var tampered = sealed
        tampered[tampered.count - 3] ^= 0xFF
        XCTAssertThrowsError(try crypto.open(tampered, purpose: "journals"))
    }

    func testEncryptedFileStoreBackupRecoveryOnCorruption() throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("stillpoint-test-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tmp) }

        let crypto = VaultCrypto(masterKey: VaultCrypto.generateKey())
        let store = try EncryptedFileStore(directory: tmp, crypto: crypto)

        let entry1 = [JournalEntry(title: "First entry", plainText: "Grounding worked well today.", mood: 7)]
        try store.save(entry1, name: "journals")

        let entry2 = [
            JournalEntry(title: "First entry", plainText: "Grounding worked well today.", mood: 7),
            JournalEntry(title: "Second entry", plainText: "Practised coherent breathing.", mood: 8)
        ]
        try store.save(entry2, name: "journals")

        // Corrupt the primary file; verify automatic restoration from last-known-good .bak
        let primaryURL = tmp.appendingPathComponent("journals.spv")
        try Data("corrupted-bytes".utf8).write(to: primaryURL)

        let recovered = try store.load([JournalEntry].self, name: "journals")
        XCTAssertEqual(recovered?.count, 1)
        XCTAssertEqual(recovered?.first?.title, "First entry")
    }

    func testPassphraseEncryptedBackupRoundTrip() throws {
        let payload = Data("Full vault backup payload".utf8)
        let encrypted = try PassphraseCrypto.encrypt(payload, passphrase: "correct-horse-battery-staple")
        let decrypted = try PassphraseCrypto.decrypt(encrypted, passphrase: "correct-horse-battery-staple")
        XCTAssertEqual(decrypted, payload)
        XCTAssertThrowsError(try PassphraseCrypto.decrypt(encrypted, passphrase: "wrong-passphrase"))
    }

    func testBackgroundSnapshotCreateAndRestore() throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("stillpoint-bak-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tmp) }

        let crypto = VaultCrypto(masterKey: VaultCrypto.generateKey())
        let store = try EncryptedFileStore(directory: tmp.appendingPathComponent("Vault"), crypto: crypto)
        let bakMgr = try VaultBackupManager(directory: tmp.appendingPathComponent("Backups"), crypto: crypto)

        try store.save([JournalEntry(title: "Original Entry", plainText: "Important reflection")], name: "journals")
        let snap = try bakMgr.createSnapshot(from: store, maxKeep: 5)
        XCTAssertNotNil(snap)
        XCTAssertEqual(bakMgr.listSnapshots().count, 1)

        // Overwrite journals, then restore from snapshot
        try store.save([JournalEntry(title: "Overwritten", plainText: "Oops")], name: "journals")
        let restoredCount = try bakMgr.restoreSnapshot(at: snap!.url, into: store)
        XCTAssertEqual(restoredCount, 1)
        let loaded = try store.load([JournalEntry].self, name: "journals")
        XCTAssertEqual(loaded?.first?.title, "Original Entry")
    }

    // MARK: - 2. Crisis Safety Screen Tests

    func testCrisisDetectorLevels() {
        XCTAssertEqual(CrisisDetector.assess("I had a busy day at work and felt tired.").level, .none)
        XCTAssertEqual(CrisisDetector.assess("I had a panic attack and feel hopeless.").level, .elevated)
        XCTAssertEqual(CrisisDetector.assess("Sometimes I feel like I want to die.").level, .high)
        XCTAssertEqual(CrisisDetector.assess("I am going to kill myself tonight.").level, .imminent)
    }

    // MARK: - 3. Curriculum, Courses & Writing Templates Tests

    func testCurriculumCompleteness() {
        XCTAssertEqual(Curriculum.courses.count, 10)
        let totalModules = Curriculum.courses.reduce(0) { $0 + $1.modules.count }
        XCTAssertGreaterThanOrEqual(totalModules, 45)
        XCTAssertGreaterThanOrEqual(Curriculum.exercises.count, 13)
        XCTAssertEqual(WritingTemplates.all.count, 12)
        XCTAssertEqual(CompanionClinicalStance.allCases.count, 5)
        XCTAssertEqual(ChatToolKind.allCases.count, 10)
        XCTAssertEqual(CreativeWritingForm.allCases.count, 6)
        XCTAssertEqual(CreativeWritingAIAction.allCases.count, 6)
        XCTAssertEqual(SelfDiscoveryCatalog.all.count, 12)
        XCTAssertEqual(EnneagramTypeProfile.all.count, 9)
        XCTAssertGreaterThanOrEqual(OpenTherapeuticResourcesCatalog.all.count, 6)

        // Verify Enneagram & Fun Scenario (Kokology Cube) Scorer
        if let enneagramQuiz = SelfDiscoveryCatalog.assessment("enneagram-9") {
            let res = SelfDiscoveryCatalog.score(assessment: enneagramQuiz, answers: ["en4a": 5, "en4b": 5, "en5a": 4])
            XCTAssertEqual(res.enneagramTypeNumber, 4)
            XCTAssertFalse(res.dimensionScores.isEmpty)
        }
        if let cubeGame = SelfDiscoveryCatalog.assessment("kokology-cube") {
            let cubeRes = SelfDiscoveryCatalog.score(assessment: cubeGame, answers: ["cb1": 0, "cb2": 1, "cb3": 0, "cb4": 1, "cb5": 1])
            XCTAssertTrue(cubeRes.summaryMarkdown.contains("Your Cube"))
            let matchProfile = PersonalityTypeMatchmaker.buildMatchProfile(from: [cubeRes])
            XCTAssertFalse(matchProfile.kindredCharacters.isEmpty)
        }

        // Verify 5-Dimension Creative Writing Evaluator (LIWC-22 + Literary Rubric)
        let samplePoem = CreativeWritingPiece(
            title: "The Harbor After the Gale",
            form: .poetryAndVerse,
            seedPrompt: "Where I Come From / Where I Am Going",
            content: """
            She stood by the cold stone harbor where the storm had battered the old brass lantern.
            In her chest she noticed a quiet warmth returning with each slow breath.

            Because the gale had passed, she understood the sentinel wall had only tried to keep her safe.
            Now she chooses to open the heavy wooden door and walk toward the morning light.
            """
        )
        let evaluation = CreativeWritingEvaluator.evaluateDeterministically(piece: samplePoem)
        XCTAssertEqual(evaluation.dimensions.count, 5)
        XCTAssertGreaterThanOrEqual(evaluation.overallScore, 3.0)
        XCTAssertGreaterThan(evaluation.sensoryDensityPercent, 0)
        XCTAssertFalse(evaluation.qualitativeFeedbackMarkdown.isEmpty)

        // Verify all linked writing templates in OpenTherapeuticResourcesCatalog resolve
        for resource in OpenTherapeuticResourcesCatalog.all {
            if let tmplID = resource.writingTemplateID {
                XCTAssertNotNil(WritingTemplates.template(tmplID), "Missing writing template \(tmplID) for resource \(resource.id)")
            }
        }

        let suggested = Curriculum.suggestExercise(for: "I am having a flashback and panic")
        XCTAssertNotNil(suggested)
    }

    // MARK: - 4. Hybrid RAG Knowledge Base & Foundational Book Extraction Tests

    func testHybridSearchAndCitationAccuracy() async throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("stillpoint-kb-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tmp) }

        let crypto = VaultCrypto(masterKey: VaultCrypto.generateKey())
        let store = try EncryptedFileStore(directory: tmp, crypto: crypto)
        let kb = KnowledgeBase(store: store, embedder: HashingEmbedder())

        let sampleFile = tmp.appendingPathComponent("Somatic Window Guide (Dr. Example).txt")
        let text = """
        # Chapter 1: Window of Tolerance

        The window of tolerance describes the optimal zone of nervous system arousal where a person can feel emotions and think clearly. Above the window is hyperarousal with panic and racing thoughts; below the window is hypoarousal with numbness and collapse.

        # Chapter 2: Pendulation and Breathwork

        Pendulation gently shifts attention between an internal resource of safety and a mild sensation of discomfort. Coherent breathing at five point five breaths per minute stimulates vagal pathways and lowers distress.
        """
        try text.write(to: sampleFile, atomically: true, encoding: .utf8)

        let record = try await kb.ingest(url: sampleFile, foundational: true)
        XCTAssertEqual(record.status, .ready)
        XCTAssertGreaterThan(record.chunkCount, 0)

        let hits = try await kb.search("What is the window of tolerance and hyperarousal?", options: SearchOptions(limit: 3))
        XCTAssertFalse(hits.isEmpty)
        XCTAssertTrue(hits[0].chunk.text.lowercased().contains("window of tolerance"))
        let cit = hits[0].citation()
        XCTAssertFalse(cit.bookTitle.isEmpty)
    }

    func testFoundationalLibraryResolvesUserFoldersAndFindsDocuments() throws {
        // The library is entirely user-supplied: Stillpoint bundles no books of its own.
        // This test builds a throwaway folder of documents and proves the resolver finds them,
        // so it passes on any machine, with or without a personal library.

        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("stillpoint-home-\(UUID().uuidString)")
        let library = home.appendingPathComponent("Documents/Stillpoint Library")
        let nested = library.appendingPathComponent("Trauma")
        try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)

        let book = nested.appendingPathComponent("Somatic Notes (Test Author).txt")
        try "# Chapter 1\n\nA body-oriented note about breath and settling.\n".write(to: book, atomically: true, encoding: .utf8)
        try "junk".write(to: library.appendingPathComponent("cover.png"), atomically: true, encoding: .utf8)

        defer { try? FileManager.default.removeItem(at: home) }

        let folders = FoundationalLibrary.libraryFolders(registered: [], home: home)
        XCTAssertEqual(folders.count, FoundationalLibrary.defaultFolderNames.count)

        let urls = FoundationalLibrary.availableURLs(in: folders)
        XCTAssertTrue(urls.contains { $0.lastPathComponent == book.lastPathComponent },
                      "Resolver should find supported documents in nested folders")
        XCTAssertFalse(urls.contains { $0.lastPathComponent == "cover.png" },
                       "Unsupported file types must not be indexed")

        // A registered folder is resolved ahead of the conventional ones.
        let registered = FoundationalLibrary.libraryFolders(registered: [library.path], home: home)
        XCTAssertEqual(registered.first?.standardizedFileURL.path, library.standardizedFileURL.path)

        // A folder that does not exist contributes nothing rather than throwing.
        XCTAssertTrue(FoundationalLibrary.availableURLs(in: [home.appendingPathComponent("nope")]).isEmpty)
    }

    func testRegisteredLibraryFolderIsIndexedAndExtractable() throws {
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("stillpoint-lib-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }

        let epub = tmp.appendingPathComponent("Sample Book (Test Author).txt")
        try """
        # Chapter 1: Settling the Body

        Interoception is the felt sense of internal bodily signals such as heartbeat, breath, temperature, tingling, and muscular tension inside the body. Developing gentle curiosity toward physical sensation reduces fear of autonomic arousal and widens the window of tolerance over time.

        # Chapter 2: Connected Breathwork

        Conscious connected breathing helps discharge stored survival energy and allows the autonomic nervous system to complete unfinished defensive responses safely in the present moment. Practising a slow exhale lengthens the parasympathetic response and makes it easier to stay present with discomfort that would otherwise push you into fight, flight, or freeze.
        """.write(to: epub, atomically: true, encoding: .utf8)

        let urls = FoundationalLibrary.availableURLs(in: [tmp])
        XCTAssertEqual(urls.count, 1)

        let doc = try DocumentExtractor.extract(url: urls[0])
        XCTAssertGreaterThan(doc.wordCount, 50)
        XCTAssertTrue(doc.title.contains("Sample Book"), "Title should be derived from the file name, got \(doc.title)")
        XCTAssertTrue(doc.sections.contains { $0.title.contains("Settling the Body") },
                      "Markdown headings should become sections")
    }

    func testSupportContactLinksAreWellFormed() throws {
        XCTAssertTrue(StillpointSupport.contactEmail.contains("@"))
        XCTAssertTrue(StillpointSupport.repositoryURL.host?.hasSuffix("github.com") ?? false)

        // Every support topic must produce a mailto: URL addressed to the maintainer,
        // carrying both a subject and a body so the user's mail client opens ready to send.
        for topic in StillpointSupport.Topic.allCases {
            let url = topic.mailtoURL(appVersion: StillpointSupport.appVersion)
            XCTAssertEqual(url.scheme, "mailto")
            XCTAssertEqual(url.path, StillpointSupport.contactEmail)

            let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
            let items = components?.queryItems ?? []
            let subject = items.first { $0.name == "subject" }?.value ?? ""
            let body = items.first { $0.name == "body" }?.value ?? ""

            XCTAssertFalse(subject.isEmpty, "\(topic.rawValue) needs a subject line")
            XCTAssertTrue(body.contains("Annemarie"), "\(topic.rawValue) body should greet the maintainer")
            XCTAssertTrue(body.contains(StillpointSupport.appVersion),
                          "\(topic.rawValue) body should carry the app version for triage")
        }

        // The body must survive percent-encoding round-trip intact.
        let url = StillpointSupport.mailtoURL(subject: "Bug Report", body: "Line one\nLine two — with an em dash")
        let body = URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?.first { $0.name == "body" }?.value ?? ""
        XCTAssertEqual(body, "Line one\nLine two — with an em dash")
    }

    // MARK: - 5. Book Reader, Chapters, Highlights, Annotations, AI Explanation & Scoped Book Chat Tests

    func testBookChaptersAnnotationsAndContextualAIExplanation() async throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("stillpoint-reader-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tmp) }

        let crypto = VaultCrypto(masterKey: VaultCrypto.generateKey())
        let store = try EncryptedFileStore(directory: tmp, crypto: crypto)
        let kb = KnowledgeBase(store: store, embedder: HashingEmbedder())

        let bookAURL = tmp.appendingPathComponent("Somatic Breath Guide (Giten Example).txt")
        try """
        # Chapter 1: Body Sensation Awareness

        Interoception is the felt sense of internal bodily signals such as heartbeat, breath, temperature, tingling, and muscular tension inside the body. Developing gentle curiosity toward physical sensation reduces fear of autonomic arousal and widens the window of tolerance over time.

        # Chapter 2: Connected Breathwork

        Conscious connected breathing helps discharge stored survival energy and allows the autonomic nervous system to complete unfinished defensive responses safely in the present moment.
        """.write(to: bookAURL, atomically: true, encoding: .utf8)

        let bookBURL = tmp.appendingPathComponent("Cognitive Restructuring Manual (Aaron Example).txt")
        try """
        # Chapter 1: Automatic Thoughts

        Cognitive distortions such as catastrophizing, mind-reading, overgeneralization, and all-or-nothing thinking amplify emotional distress after difficult experiences. Examining the objective evidence for and against a hot thought builds cognitive flexibility, reduces self-blame, and supports balanced alternative beliefs in daily life. When we record the situation, the automatic thought, the emotion intensity from zero to one hundred, and a realistic perspective, we gradually rewire habitual threat responses.
        """.write(to: bookBURL, atomically: true, encoding: .utf8)

        let bookA = try await kb.ingest(url: bookAURL, foundational: true)
        let bookB = try await kb.ingest(url: bookBURL, foundational: true)

        // Verify chapter segmentation for the interactive reader
        let chaptersA = try await kb.chapters(for: bookA.id)
        XCTAssertEqual(chaptersA.count, 2)
        XCTAssertEqual(chaptersA[0].title, "Chapter 1: Body Sensation Awareness")
        XCTAssertEqual(chaptersA[1].title, "Chapter 2: Connected Breathwork")

        // Verify persistent encrypted storage of BookAnnotations & customizable highlight colors
        let annotation = BookAnnotation(
            bookID: bookA.id,
            bookTitle: bookA.title,
            chapterTitle: chaptersA[0].title,
            chunkIndex: chaptersA[0].chunks[0].index,
            highlightedText: "Interoception is the felt sense of internal bodily signals",
            color: .emerald,
            note: "Practice noticing heartbeat and breath before bed."
        )
        try store.save([annotation], name: "bookAnnotations")
        let loadedAnns = try store.load([BookAnnotation].self, name: "bookAnnotations")
        XCTAssertEqual(loadedAnns?.count, 1)
        XCTAssertEqual(loadedAnns?.first?.color, .emerald)
        XCTAssertEqual(loadedAnns?.first?.note, "Practice noticing heartbeat and breath before bed.")

        // Verify AI explanation maintains surrounding chapter context
        let companion = TherapeuticCompanion(knowledgeBase: kb, keyStore: APIKeyStore(crypto: crypto))
        var profile = UserProfile()
        profile.aiMode = .offlineRetrieval // deterministic offline verification

        let explanation = await companion.explainBookContent(
            book: bookA,
            chapterTitle: chaptersA[0].title,
            targetChunkIndex: chaptersA[0].chunks[0].index,
            selectedText: "Interoception is the felt sense of internal bodily signals",
            scope: .selection,
            surroundingChunks: chaptersA[0].chunks,
            profile: profile
        )
        XCTAssertEqual(explanation.bookID, bookA.id)
        XCTAssertFalse(explanation.explanationMarkdown.isEmpty)
        XCTAssertFalse(explanation.keyTakeaways.isEmpty)

        // Verify book-scoped conversational chat only cites the target book
        var scopedChat = ChatConversation(title: "Chat with Somatic Breath Guide", scopedBookID: bookA.id)
        let (resp, _) = await companion.respond(
            userMessage: "What does this book say about interoception and connected breathing?",
            conversation: &scopedChat,
            profile: profile,
            recentMood: nil
        )
        XCTAssertFalse(resp.citations.isEmpty)
        XCTAssertTrue(resp.citations.allSatisfy { $0.bookID == bookA.id }, "Scoped book chat must only cite passages from the active book (\(bookA.title)), never \(bookB.title)")

        // Verify slash commands & agentic tool invocations (/breathe, /cbt, /homework)
        let (cbtResp, _) = await companion.respond(
            userMessage: "/cbt I always ruin everything and it is my fault",
            conversation: &scopedChat,
            profile: profile,
            recentMood: nil
        )
        XCTAssertTrue(cbtResp.toolInvocations.contains { $0.kind == .thoughtRecord })

        let (hwResp, _) = await companion.respond(
            userMessage: "/homework Assign a daily breathing practice",
            conversation: &scopedChat,
            profile: profile,
            recentMood: nil
        )
        XCTAssertTrue(hwResp.toolInvocations.contains { $0.kind == .assignHomework })
    }

    /// Audits the knowledge base of the machine running the tests.
    ///
    /// This is an *opt-in* local check, not a product assertion: the library holds whatever
    /// books the person running the suite has registered, so there is no fixed count to
    /// assert. It re-embeds anything built with an older embedding model, indexes any newly
    /// registered folders, and verifies every indexed book is readable.
    func testLiveIngestedFoundationalKnowledgeBaseAudit() async throws {
        let paths = DataPaths.default
        guard FileManager.default.fileExists(atPath: paths.knowledge.appendingPathComponent("library.spv").path) else {
            print("SKIP: no local knowledge base on this machine")
            return
        }
        let keyProvider = KeychainKeyProvider()
        let crypto = VaultCrypto(masterKey: try keyProvider.masterKey())
        let kbStore = try EncryptedFileStore(directory: paths.knowledge, crypto: crypto)
        let kb = KnowledgeBase(store: kbStore, embedder: EmbedderFactory.best())
        try await kb.load()

        let currentEmbedderID = await kb.embedderIdentifier
        for b in await kb.allBooks() where b.embeddingModelID != currentEmbedderID {
            try await kb.reembed(b.id)
        }

        let existingNames = Set((await kb.allBooks()).filter { $0.status == .ready }.map(\.sourceFileName))
        var ingestFailures = 0
        for url in FoundationalLibrary.availableURLs() where !existingNames.contains(url.lastPathComponent) {
            print("INGESTING NEW BOOK: \(url.lastPathComponent)")
            do {
                _ = try await kb.ingest(url: url, foundational: true)
            } catch {
                // A single unreadable document must not abort the whole local audit.
                ingestFailures += 1
                print("INGEST FAILED: \(url.lastPathComponent) — \(error.localizedDescription)")
            }
        }
        if ingestFailures > 0 {
            print("AUDIT: \(ingestFailures) document(s) could not be extracted and were skipped")
        }

        let books = await kb.allBooks()
        print("AUDIT: \(books.count) book(s) indexed in the local knowledge base")
        for b in books {
            guard b.status == .ready else {
                print("AUDIT SKIP: \(b.sourceFileName) — \(b.status.rawValue) (\(b.errorMessage ?? "no detail"))")
                continue
            }
            let parsed = FilenameMetadata.parse(b.sourceFileName)
            var title = b.title
            var author = b.author
            if title.lowercased().hasPrefix("word pro") || title.contains("\\") { title = parsed.title }
            if let pa = parsed.author,
               (author.lowercased() == "production" || author.lowercased().contains("bart simpson") || author.lowercased().contains("laxity") || b.sourceFileName.lowercased().contains("jung") || b.sourceFileName.lowercased().contains("donden")) {
                author = pa
            }
            if title != b.title || author != b.author {
                try await kb.rename(b.id, title: title, author: author)
            }
            let chaps = try await kb.chapters(for: b.id)
            XCTAssertGreaterThan(chaps.count, 0)
            print("AUDIT BOOK: \(title) — \(author) [\(b.format.rawValue)] | \(b.chunkCount) chunks | \(chaps.count) chapters | \(b.wordCount) words")
        }
    }

    func testWritingPersistenceSnapshotAndExportRoundTrip() throws {
        // 1. Verify all 12 clinical protocols & 6 creative forms are intact
        XCTAssertEqual(WritingTemplates.all.count, 12)
        XCTAssertEqual(CreativeWritingForm.allCases.count, 6)
        for tmpl in WritingTemplates.all {
            XCTAssertFalse(tmpl.prompts.isEmpty)
            XCTAssertFalse(tmpl.symbol.isEmpty)
        }
        for form in CreativeWritingForm.allCases {
            XCTAssertFalse(form.starterPrompts.isEmpty)
            XCTAssertFalse(form.clinicalMechanism.isEmpty)
        }

        // 2. Create clinical writing project + creative piece with snapshots & evaluation
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let vaultDir = tmpDir.appendingPathComponent("vault", isDirectory: true)
        let backupsDir = tmpDir.appendingPathComponent("backups", isDirectory: true)
        try FileManager.default.createDirectory(at: vaultDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let crypto = VaultCrypto(masterKey: VaultCrypto.generateKey())
        let store = try EncryptedFileStore(directory: vaultDir, crypto: crypto)

        let tmpl = try XCTUnwrap(WritingTemplates.template("pennebaker-4day"))
        var project = WritingProject(templateID: tmpl.id, title: "Day 1–4 Expressive Test")
        project.responses[tmpl.prompts[0].id] = "I noticed my shoulders drop as I wrote honestly about what happened."
        project.aiReflections[tmpl.prompts[0].id] = "Notice the somatic shift in your shoulders as you name the story."
        project.distressLog = [6, 4]
        project.scratchpadNotes = "Connect with breathing practice."
        try store.save([project], name: "writingProjects")

        var piece = CreativeWritingPiece(
            title: "Where I Come From",
            form: .poetryAndVerse,
            seedPrompt: CreativeWritingForm.poetryAndVerse.starterPrompts[0].prompt,
            content: "I come from winter rain on cedar bark,\nfrom quiet rooms and steady breath.\n\nI am walking toward an open harbor,\nwhere my hands rest warm and unafraid."
        )
        let eval = CreativeWritingEvaluator.evaluateDeterministically(piece: piece)
        piece.evaluations.insert(eval, at: 0)
        piece.snapshots.insert(CreativeWritingDraftSnapshot(label: "Draft 1", content: piece.content), at: 0)
        try store.save([piece], name: "creativeWritingPieces")

        // 3. Create automatic background snapshot, wipe live vault, and restore
        let bakMgr = try VaultBackupManager(directory: backupsDir, crypto: crypto)
        let snapshot = try XCTUnwrap(bakMgr.createSnapshot(from: store, maxKeep: 5))
        try FileManager.default.removeItem(at: vaultDir.appendingPathComponent("writingProjects.spv"))
        try FileManager.default.removeItem(at: vaultDir.appendingPathComponent("creativeWritingPieces.spv"))

        let restoredFiles = try bakMgr.restoreSnapshot(at: snapshot.url, into: store)
        XCTAssertGreaterThanOrEqual(restoredFiles, 2)

        let restoredProjects = try XCTUnwrap(try store.load([WritingProject].self, name: "writingProjects"))
        let restoredPieces = try XCTUnwrap(try store.load([CreativeWritingPiece].self, name: "creativeWritingPieces"))

        XCTAssertEqual(restoredProjects.count, 1)
        XCTAssertEqual(restoredProjects[0].responses[tmpl.prompts[0].id], project.responses[tmpl.prompts[0].id])
        XCTAssertEqual(restoredProjects[0].aiReflections[tmpl.prompts[0].id], project.aiReflections[tmpl.prompts[0].id])
        XCTAssertEqual(restoredProjects[0].distressLog, [6, 4])

        XCTAssertEqual(restoredPieces.count, 1)
        XCTAssertEqual(restoredPieces[0].content, piece.content)
        XCTAssertEqual(restoredPieces[0].snapshots.count, 1)
        XCTAssertEqual(restoredPieces[0].latestEvaluation?.overallScore, eval.overallScore)
    }
}
