import Foundation
import PDFKit

/// PDF extractor using PDFKit. Keeps page numbers (printed page labels where available) for citations,
/// maps pages to chapters via the PDF outline, and removes running headers/footers.
public enum PDFExtractor {
    public static func extract(url: URL) throws -> ExtractedDocument {
        guard let doc = PDFDocument(url: url) else { throw ExtractionError.unreadable("PDFKit could not open the document") }
        if doc.isLocked { throw ExtractionError.unreadable("the PDF is password protected") }
        let attrs = doc.documentAttributes ?? [:]
        let title = (attrs[PDFDocumentAttribute.titleAttribute] as? String) ?? ""
        let author = (attrs[PDFDocumentAttribute.authorAttribute] as? String) ?? ""

        let pageCount = doc.pageCount
        var pageTexts: [String] = []
        var pageLabels: [String?] = []
        pageTexts.reserveCapacity(pageCount)
        for i in 0..<pageCount {
            let page = doc.page(at: i)
            pageTexts.append(page?.string ?? "")
            pageLabels.append(page?.label)
        }

        // Running header/footer detection: short lines repeated on many pages.
        let repeated = repeatedLines(pageTexts)

        // Chapter boundaries from outline.
        var boundaries: [(page: Int, title: String)] = []
        if let root = doc.outlineRoot {
            collectOutline(root, doc: doc, depth: 0, into: &boundaries)
        }
        boundaries.sort { $0.page < $1.page }
        // Keep a single (top-most listed) title per start page.
        var dedup: [(page: Int, title: String)] = []
        for b in boundaries where dedup.last?.page != b.page { dedup.append(b) }
        boundaries = dedup

        func chapterTitle(for page: Int) -> String {
            var t = "Front matter"
            for b in boundaries { if b.page <= page { t = b.title } else { break } }
            return t
        }

        var sections: [ExtractedSection] = []
        var skipped: [String] = []
        var currentHeuristicHeading: String? = nil
        for i in 0..<pageCount {
            let raw = pageTexts[i]
            let lines = raw.components(separatedBy: .newlines).filter { line in
                let t = line.trimmingCharacters(in: .whitespaces)
                if t.isEmpty { return true }
                if repeated.contains(normalizeForRepeat(t)) { return false }
                if t.range(of: #"^\d{1,4}$"#, options: .regularExpression) != nil { return false } // bare page numbers
                if t.range(of: #"^(?i)(page|poge|pg)\.?\s*\d{1,4}$"#, options: .regularExpression) != nil { return false }
                return true
            }
            let text = TextNormalizer.normalize(lines.joined(separator: "\n"))
            guard !text.isEmpty else { continue }

            // If no PDF outline exists, detect a top-of-page heading line so chapters have real titles.
            if boundaries.isEmpty,
               let firstLine = lines.map({ $0.trimmingCharacters(in: .whitespaces) }).first(where: { !$0.isEmpty }),
               looksLikePageHeading(firstLine) {
                currentHeuristicHeading = TextNormalizer.cleanBlock(firstLine)
            }

            let title = boundaries.isEmpty
                ? (currentHeuristicHeading ?? "Section \(i / 10 + 1)")
                : chapterTitle(for: i)
            if TextNormalizer.isBoilerplateSection(title) || EPUBExtractor.isLikelyFrontMatter(text: text, title: title) && i < 12 {
                if skipped.last != title { skipped.append(title) }
                continue
            }
            let label = pageLabels[i].flatMap { $0.isEmpty ? nil : $0 } ?? String(i + 1)
            let blocks = text.components(separatedBy: "\n\n").map(TextNormalizer.cleanBlock).filter { !$0.isEmpty }
                .map { ExtractedBlock(text: $0, page: i + 1, pageLabel: label) }
            guard !blocks.isEmpty else { continue }
            let sectionTitle = title
            if let last = sections.last, last.title == sectionTitle {
                sections[sections.count - 1].blocks.append(contentsOf: blocks)
            } else {
                sections.append(ExtractedSection(title: sectionTitle, blocks: blocks))
            }
        }
        return ExtractedDocument(title: title, author: author, format: .pdf, language: nil,
                                 pageCount: pageCount, sections: sections, skippedSections: skipped)
    }

    private static func looksLikePageHeading(_ line: String) -> Bool {
        let clean = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count >= 4 && clean.count <= 68 else { return false }
        if clean.hasSuffix(".") || clean.hasSuffix(",") || clean.hasSuffix(";") { return false }
        let words = clean.split(whereSeparator: { $0.isWhitespace })
        guard words.count >= 1 && words.count <= 9 else { return false }
        guard clean.first?.isUppercase == true else { return false }
        return true
    }

    private static func collectOutline(_ node: PDFOutline, doc: PDFDocument, depth: Int, into out: inout [(page: Int, title: String)]) {
        for i in 0..<node.numberOfChildren {
            guard let child = node.child(at: i) else { continue }
            if let label = child.label?.trimmingCharacters(in: .whitespacesAndNewlines), !label.isEmpty,
               let page = child.destination?.page {
                let idx = doc.index(for: page)
                if idx >= 0 && idx != NSNotFound && depth <= 1 { out.append((idx, label)) }
            }
            if depth < 1 { collectOutline(child, doc: doc, depth: depth + 1, into: &out) }
        }
    }

    private static func normalizeForRepeat(_ s: String) -> String {
        s.lowercased().replacingOccurrences(of: #"\d+"#, with: "#", options: .regularExpression)
    }

    static func repeatedLines(_ pages: [String]) -> Set<String> {
        guard pages.count >= 8 else { return [] }
        var counts: [String: Int] = [:]
        for p in pages {
            let lines = p.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            // Only consider first/last 2 lines of each page.
            let candidates = Set((lines.prefix(2) + lines.suffix(2)).filter { $0.count <= 70 }.map(normalizeForRepeat))
            for c in candidates { counts[c, default: 0] += 1 }
        }
        let threshold = max(4, pages.count / 8)
        return Set(counts.filter { $0.value >= threshold }.map(\.key))
    }
}
