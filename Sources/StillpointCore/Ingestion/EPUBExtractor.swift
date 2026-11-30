import Foundation

/// EPUB 2/3 extractor: container.xml → OPF (metadata, manifest, spine) → XHTML chapters in reading order.
/// Chapter titles come from the NCX / nav table of contents, falling back to the first heading.
public enum EPUBExtractor {
    public static func extract(url: URL) throws -> ExtractedDocument {
        let zip: ZipArchive
        do { zip = try ZipArchive(url: url) } catch { throw ExtractionError.unreadable(error.localizedDescription) }
        return try extract(zip: zip)
    }

    public static func extract(zip: ZipArchive) throws -> ExtractedDocument {
        // 1. Locate OPF
        var opfPath = zip.paths.first { $0.lowercased().hasSuffix(".opf") } ?? ""
        if let container = try? zip.read("META-INF/container.xml"), let xml = String(data: container, encoding: .utf8),
           let r = xml.range(of: #"full-path\s*=\s*"([^"]+)""#, options: .regularExpression) {
            let attr = String(xml[r])
            if let q1 = attr.firstIndex(of: "\""), let q2 = attr.lastIndex(of: "\""), q1 < q2 {
                opfPath = String(attr[attr.index(after: q1)..<q2])
            }
        }
        guard !opfPath.isEmpty, let opfData = try? zip.read(opfPath) else { throw ExtractionError.unreadable("missing OPF package document") }
        let opf = OPFParser.parse(opfData)
        let baseDir = (opfPath as NSString).deletingLastPathComponent

        func resolve(_ href: String) -> String {
            let clean = (href.removingPercentEncoding ?? href).components(separatedBy: "#").first ?? href
            let joined = baseDir.isEmpty ? clean : baseDir + "/" + clean
            return normalizePath(joined)
        }

        // 2. Table of contents labels: href(path) → label
        var tocLabels: [String: String] = [:]
        if let ncxID = opf.spineTOC ?? opf.manifest.first(where: { $0.value.mediaType == "application/x-dtbncx+xml" })?.key,
           let ncxItem = opf.manifest[ncxID], let ncx = try? zip.read(resolve(ncxItem.href)) {
            let ncxDir = (resolve(ncxItem.href) as NSString).deletingLastPathComponent
            for (href, label) in TOCParser.parseNCX(ncx) {
                let p = normalizePath(ncxDir.isEmpty ? href : ncxDir + "/" + href)
                if tocLabels[p] == nil { tocLabels[p] = label }
            }
        }
        if let navItem = opf.manifest.values.first(where: { $0.properties.contains("nav") }), let nav = try? zip.read(resolve(navItem.href)) {
            let navDir = (resolve(navItem.href) as NSString).deletingLastPathComponent
            for (href, label) in TOCParser.parseNav(nav) {
                let p = normalizePath(navDir.isEmpty ? href : navDir + "/" + href)
                if tocLabels[p] == nil { tocLabels[p] = label }
            }
        }

        // 3. Walk the spine
        var sections: [ExtractedSection] = []
        var skipped: [String] = []
        var lastTitle = opf.title
        for idref in opf.spine {
            guard let item = opf.manifest[idref], item.mediaType.contains("html") else { continue }
            let path = resolve(item.href)
            guard let data = try? zip.read(path) else { continue }
            let html = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
            let heading = HTMLText.title(in: html)
            let title = tocLabels[path] ?? heading ?? lastTitle
            let text = TextNormalizer.normalize(HTMLText.toPlainText(html))
            guard !text.isEmpty else { continue }
            if TextNormalizer.isBoilerplateSection(title) || isLikelyFrontMatter(text: text, title: title) {
                skipped.append(title)
                continue
            }
            let blocks = text.components(separatedBy: "\n\n").map(TextNormalizer.cleanBlock).filter { !$0.isEmpty }.map { ExtractedBlock(text: $0) }
            guard !blocks.isEmpty else { continue }
            let blockWords = blocks.reduce(0) { $0 + $1.text.split(whereSeparator: { $0.isWhitespace }).count }
            // Merge consecutive spine items that share a TOC entry, or tiny sub-sections (<85 words) that belong with the preceding chapter.
            if let last = sections.last, (last.title == title || (blockWords < 85 && last.wordCount < 1_800)) {
                sections[sections.count - 1].blocks.append(contentsOf: blocks)
            } else {
                sections.append(ExtractedSection(title: title, blocks: blocks))
            }
            lastTitle = title
        }
        return ExtractedDocument(title: opf.title, author: opf.creator, format: .epub, language: opf.language,
                                 pageCount: nil, sections: sections, skippedSections: skipped)
    }

    static func isLikelyFrontMatter(text: String, title: String) -> Bool {
        let words = text.split(whereSeparator: { $0.isWhitespace }).count
        let lower = text.lowercased()
        if words < 400 && (lower.contains("all rights reserved") || lower.contains("isbn") || lower.contains("library of congress")) { return true }
        return false
    }

    static func normalizePath(_ p: String) -> String {
        var parts: [Substring] = []
        for comp in p.split(separator: "/") {
            if comp == ".." { if !parts.isEmpty { parts.removeLast() } }
            else if comp != "." && !comp.isEmpty { parts.append(comp) }
        }
        return parts.joined(separator: "/")
    }
}

// MARK: - OPF parsing

struct OPFPackage {
    struct Item { var href: String; var mediaType: String; var properties: String }
    var title = ""
    var creator = ""
    var language: String?
    var manifest: [String: Item] = [:]
    var spine: [String] = []
    var spineTOC: String?
}

final class OPFParser: NSObject, XMLParserDelegate {
    private var pkg = OPFPackage()
    private var text = ""
    private var inMetadata = false

    static func parse(_ data: Data) -> OPFPackage {
        let p = OPFParser()
        let parser = XMLParser(data: data)
        parser.shouldProcessNamespaces = false
        parser.delegate = p
        parser.parse()
        return p.pkg
    }

    private func local(_ name: String) -> String { name.components(separatedBy: ":").last ?? name }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes: [String: String] = [:]) {
        let name = local(elementName)
        text = ""
        switch name {
        case "metadata": inMetadata = true
        case "item":
            if let id = attributes["id"], let href = attributes["href"] {
                pkg.manifest[id] = .init(href: href, mediaType: attributes["media-type"] ?? "", properties: attributes["properties"] ?? "")
            }
        case "itemref":
            if let idref = attributes["idref"], attributes["linear"] != "no" { pkg.spine.append(idref) }
        case "spine":
            pkg.spineTOC = attributes["toc"]
        default: break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) { text += string }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let name = local(elementName)
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if inMetadata {
            switch name {
            case "title" where pkg.title.isEmpty: pkg.title = value
            case "creator":
                if pkg.creator.isEmpty { pkg.creator = value } else if !value.isEmpty, !pkg.creator.contains(value) { pkg.creator += ", " + value }
            case "language" where pkg.language == nil: pkg.language = value
            case "metadata": inMetadata = false
            default: break
            }
        }
        text = ""
    }
}

// MARK: - TOC parsing

enum TOCParser {
    /// Returns (href, label) pairs from an EPUB2 NCX document.
    static func parseNCX(_ data: Data) -> [(String, String)] {
        guard let xml = String(data: data, encoding: .utf8) else { return [] }
        var out: [(String, String)] = []
        let pattern = #"<navPoint[\s\S]*?<text>([\s\S]*?)</text>[\s\S]*?<content[^>]*src\s*=\s*"([^"]+)""#
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return [] }
        let ns = xml as NSString
        for m in re.matches(in: xml, range: NSRange(location: 0, length: ns.length)) {
            let label = HTMLText.decodeEntities(ns.substring(with: m.range(at: 1))).trimmingCharacters(in: .whitespacesAndNewlines)
            let href = ns.substring(with: m.range(at: 2)).components(separatedBy: "#").first ?? ""
            if !label.isEmpty, !href.isEmpty { out.append(((href.removingPercentEncoding ?? href), label)) }
        }
        return out
    }

    /// Returns (href, label) pairs from an EPUB3 navigation document.
    static func parseNav(_ data: Data) -> [(String, String)] {
        guard let html = String(data: data, encoding: .utf8) else { return [] }
        var tocPart = html
        if let r = html.range(of: #"<nav[^>]*epub:type\s*=\s*"toc"[\s\S]*?</nav>"#, options: [.regularExpression, .caseInsensitive]) {
            tocPart = String(html[r])
        }
        var out: [(String, String)] = []
        guard let re = try? NSRegularExpression(pattern: #"<a[^>]*href\s*=\s*"([^"]+)"[^>]*>([\s\S]*?)</a>"#, options: [.caseInsensitive]) else { return [] }
        let ns = tocPart as NSString
        for m in re.matches(in: tocPart, range: NSRange(location: 0, length: ns.length)) {
            let href = ns.substring(with: m.range(at: 1)).components(separatedBy: "#").first ?? ""
            let label = HTMLText.decodeEntities(ns.substring(with: m.range(at: 2)).replacingOccurrences(of: #"<[^>]+>"#, with: "", options: .regularExpression))
                .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
            if !label.isEmpty, !href.isEmpty { out.append(((href.removingPercentEncoding ?? href), label)) }
        }
        return out
    }
}
