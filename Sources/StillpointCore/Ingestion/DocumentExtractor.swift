import Foundation

public enum BookFormat: String, Codable, CaseIterable, Sendable {
    case pdf, epub, text, markdown, html, rtf, docx, fb2, other

    public static func detect(_ url: URL) -> BookFormat {
        switch url.pathExtension.lowercased() {
        case "pdf": return .pdf
        case "epub": return .epub
        case "txt", "text": return .text
        case "md", "markdown": return .markdown
        case "html", "htm", "xhtml": return .html
        case "rtf", "rtfd": return .rtf
        case "docx", "doc", "odt": return .docx
        case "fb2": return .fb2
        default: return .other
        }
    }

    public static let supportedExtensions = ["pdf", "epub", "txt", "text", "md", "markdown", "html", "htm", "xhtml", "rtf", "rtfd", "docx", "doc", "odt", "fb2"]

    public var label: String {
        switch self {
        case .pdf: return "PDF"; case .epub: return "EPUB"; case .text: return "Plain text"; case .markdown: return "Markdown"
        case .html: return "HTML"; case .rtf: return "RTF"; case .docx: return "Word/ODT"; case .fb2: return "FictionBook"; case .other: return "Other"
        }
    }
}

public struct ExtractedBlock: Sendable, Hashable {
    public var text: String
    public var page: Int?
    public var pageLabel: String?
    public init(text: String, page: Int? = nil, pageLabel: String? = nil) { self.text = text; self.page = page; self.pageLabel = pageLabel }
}

public struct ExtractedSection: Sendable, Hashable {
    public var title: String
    public var blocks: [ExtractedBlock]
    public init(title: String, blocks: [ExtractedBlock]) { self.title = title; self.blocks = blocks }
    public var wordCount: Int { blocks.reduce(0) { $0 + $1.text.split(whereSeparator: { $0.isWhitespace }).count } }
}

public struct ExtractedDocument: Sendable {
    public var title: String
    public var author: String
    public var format: BookFormat
    public var language: String?
    public var pageCount: Int?
    public var sections: [ExtractedSection]
    public var skippedSections: [String] = []

    public var wordCount: Int { sections.reduce(0) { $0 + $1.wordCount } }
}

public enum ExtractionError: Error, LocalizedError {
    case unsupported(String), unreadable(String), empty
    public var errorDescription: String? {
        switch self {
        case .unsupported(let s): return "Unsupported format: \(s). Convert it to EPUB or PDF (e.g. with Calibre) and import again."
        case .unreadable(let s): return "Could not read the file: \(s)"
        case .empty: return "No extractable text was found. Scanned (image-only) PDFs need OCR before import."
        }
    }
}

/// Front-door for every supported format.
public enum DocumentExtractor {
    public static func extract(url: URL) throws -> ExtractedDocument {
        let format = BookFormat.detect(url)
        var doc: ExtractedDocument
        switch format {
        case .pdf: doc = try PDFExtractor.extract(url: url)
        case .epub: doc = try EPUBExtractor.extract(url: url)
        case .text, .markdown:
            let raw = try readText(url)
            doc = PlainTextExtractor.extract(text: raw, format: format, fallbackTitle: url.deletingPathExtension().lastPathComponent)
        case .html, .fb2:
            let raw = try readText(url)
            let text = HTMLText.toPlainText(raw)
            doc = PlainTextExtractor.extract(text: text, format: format, fallbackTitle: HTMLText.title(in: raw) ?? url.deletingPathExtension().lastPathComponent)
        case .rtf, .docx:
            let attr = try NSAttributedString(url: url, options: [:], documentAttributes: nil)
            doc = PlainTextExtractor.extract(text: attr.string, format: format, fallbackTitle: url.deletingPathExtension().lastPathComponent)
        case .other:
            throw ExtractionError.unsupported(url.pathExtension.isEmpty ? "unknown" : url.pathExtension)
        }
        // Filename metadata ("Title (Author) (site tags).ext") fills gaps or replaces poor PDF creator metadata.
        let parsed = FilenameMetadata.parse(url.lastPathComponent)
        if doc.title.trimmingCharacters(in: .whitespaces).isEmpty
            || doc.title.lowercased().hasPrefix("untitled")
            || looksLikeFileName(doc.title)
            || doc.title.contains("\\") {
            doc.title = parsed.title
        }
        if let a = parsed.author,
           (doc.author.trimmingCharacters(in: .whitespaces).isEmpty
            || doc.author.lowercased() == "unknown"
            || doc.author.lowercased() == "production"
            || doc.author.lowercased().contains("laxity")
            || doc.author.lowercased().contains("bart simpson")) {
            doc.author = a
        }
        doc.sections = doc.sections.filter { $0.wordCount > 0 }
        guard doc.wordCount > 50 else { throw ExtractionError.empty }
        return doc
    }

    static func looksLikeFileName(_ s: String) -> Bool {
        let lower = s.lowercased()
        return lower.contains(".indd")
            || lower.contains(".doc")
            || lower.contains(".pdf")
            || lower.hasPrefix("word pro")
            || s.range(of: #"^[\w-]+\.\w{2,4}$"#, options: .regularExpression) != nil
    }

    static func readText(_ url: URL) throws -> String {
        let data = try Data(contentsOf: url)
        if let s = String(data: data, encoding: .utf8) { return s }
        if let s = String(data: data, encoding: .windowsCP1252) { return s }
        return String(decoding: data, as: UTF8.self)
    }
}

/// Parses library-style filenames such as `Title Subtitle (Author Name) (z-library.sk, 1lib.sk).pdf`.
public enum FilenameMetadata {
    public static func parse(_ fileName: String) -> (title: String, author: String?) {
        let knownBooks: [String: (String, String)] = [
            "witchsbookofself-care.epub": ("The Witch's Book of Self-Care", "Arin Murphy-Hiscock"),
            "witchsguidetowellness.epub": ("The Witch's Guide to Wellness", "Krystleisch & Wellness"),
        ]
        if let mapped = knownBooks[fileName.lowercased()] {
            return (mapped.0, mapped.1)
        }
        var name = (fileName as NSString).deletingPathExtension
        // Drop trailing site / source tags.
        let tagPatterns = [#"\s*\((z-library|z-lib|1lib|libgen)[^)]*\)\s*$"#, #"\s*\[[^\]]*(z-lib|libgen)[^\]]*\]\s*$"#]
        for p in tagPatterns { name = name.replacingOccurrences(of: p, with: "", options: [.regularExpression, .caseInsensitive]) }
        name = name.trimmingCharacters(in: .whitespaces)
        var author: String?
        if let r = name.range(of: #"\(([^()]+)\)\s*$"#, options: .regularExpression) {
            let inner = name[r].dropFirst().dropLast().trimmingCharacters(in: CharacterSet(charactersIn: " )"))
            author = inner
            name = String(name[..<r.lowerBound]).trimmingCharacters(in: .whitespaces)
        } else if let emDash = name.range(of: " — ") {
            author = String(name[emDash.upperBound...]).replacingOccurrences(of: "by ", with: "", options: .caseInsensitive).trimmingCharacters(in: .whitespaces)
            name = String(name[..<emDash.lowerBound]).trimmingCharacters(in: .whitespaces)
        } else if let dash = name.range(of: " - ") {
            let left = String(name[..<dash.lowerBound]).trimmingCharacters(in: .whitespaces)
            let right = String(name[dash.upperBound...]).trimmingCharacters(in: .whitespaces)
            // If left looks like "Lastname, Firstname" or a short author name (<=3 words) and right is longer, swap so title is right
            if left.contains(",") || (left.split(separator: " ").count <= 3 && right.split(separator: " ").count > 3) {
                author = left
                name = right
            } else {
                name = left
                author = right
            }
        } else if name.contains(".-.") {
            let parts = name.components(separatedBy: ".-.")
            if parts.count >= 2 {
                author = parts[0].replacingOccurrences(of: ".", with: " ").trimmingCharacters(in: .whitespaces)
                name = parts.dropFirst().joined(separator: " - ").replacingOccurrences(of: ".", with: " ").trimmingCharacters(in: .whitespaces)
            }
        }
        name = name.replacingOccurrences(of: "_", with: " ")
        return (name.isEmpty ? fileName : name, author)
    }
}

/// Plain text / markdown splitter: headings (markdown `#`, ALL-CAPS lines, "Chapter N") start sections.
public enum PlainTextExtractor {
    public static func extract(text: String, format: BookFormat, fallbackTitle: String) -> ExtractedDocument {
        let normalized = TextNormalizer.normalize(text)
        var sections: [ExtractedSection] = []
        var current = ExtractedSection(title: "Introduction", blocks: [])
        for para in normalized.components(separatedBy: "\n\n") {
            let p = para.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !p.isEmpty else { continue }
            if isHeading(p) {
                if !current.blocks.isEmpty { sections.append(current) }
                current = ExtractedSection(title: p.trimmingCharacters(in: CharacterSet(charactersIn: "# ")), blocks: [])
            } else {
                current.blocks.append(ExtractedBlock(text: p))
            }
        }
        if !current.blocks.isEmpty { sections.append(current) }
        return ExtractedDocument(title: fallbackTitle, author: "", format: format, language: nil, pageCount: nil, sections: sections)
    }

    static func isHeading(_ p: String) -> Bool {
        if p.contains("\n") || p.count > 90 { return false }
        if p.hasPrefix("#") { return true }
        if p.range(of: #"^(chapter|part|week|session|step)\s+[\divxlc]+\b"#, options: [.regularExpression, .caseInsensitive]) != nil { return true }
        let letters = p.filter { $0.isLetter }
        return letters.count >= 4 && letters == letters.uppercased() && !p.hasSuffix(".")
    }
}
