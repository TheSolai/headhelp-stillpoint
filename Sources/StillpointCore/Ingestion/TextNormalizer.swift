import Foundation

/// Text clean-up shared by all extractors.
public enum TextNormalizer {
    /// Normalises unicode (ligatures, compatibility forms), de-hyphenates line breaks, re-flows hard-wrapped
    /// lines into paragraphs and collapses whitespace. Paragraphs are separated by a blank line.
    public static func normalize(_ input: String) -> String {
        var s = input.precomposedStringWithCompatibilityMapping
        s = s.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        s = s.replacingOccurrences(of: "\u{00AD}", with: "")           // soft hyphen
        s = s.replacingOccurrences(of: "\u{00A0}", with: " ")
        s = s.replacingOccurrences(of: "\t", with: " ")
        // De-hyphenate words split across lines: "trau-\nma" -> "trauma"
        s = s.replacingOccurrences(of: #"([a-z])-\n([a-z])"#, with: "$1$2", options: .regularExpression)
        // Collapse runs of spaces.
        s = s.replacingOccurrences(of: #"[ ]{2,}"#, with: " ", options: .regularExpression)
        // Remove trailing spaces on lines.
        s = s.replacingOccurrences(of: #" +\n"#, with: "\n", options: .regularExpression)
        // Normalise 3+ newlines into a paragraph break.
        s = s.replacingOccurrences(of: #"\n{3,}"#, with: "\n\n", options: .regularExpression)
        return reflow(s).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Joins hard-wrapped lines inside a paragraph. A single newline followed by a line that continues the
    /// sentence becomes a space; short heading-like lines and list bullets keep their break.
    static func reflow(_ s: String) -> String {
        var out: [String] = []
        for para in s.components(separatedBy: "\n\n") {
            let lines = para.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            guard !lines.isEmpty else { continue }
            var merged: [String] = []
            var buffer = ""
            for line in lines {
                let isBullet = line.range(of: #"^([•\-\*▪●◦]|\d{1,2}[\.\)])\s"#, options: .regularExpression) != nil
                if buffer.isEmpty {
                    buffer = line
                } else if isBullet {
                    merged.append(buffer); buffer = line
                } else if let last = buffer.last, ".!?:”\"".contains(last), line.first?.isUppercase == true, buffer.count < 60 {
                    // short sentence-final line (e.g., heading) followed by capitalised line → keep break
                    merged.append(buffer); buffer = line
                } else {
                    buffer += " " + line
                }
            }
            if !buffer.isEmpty { merged.append(buffer) }
            out.append(merged.joined(separator: "\n"))
        }
        return out.joined(separator: "\n\n")
    }

    /// Section titles that carry no therapeutic content and only add retrieval noise.
    public static func isBoilerplateSection(_ title: String) -> Bool {
        let t = title.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let exact = ["contents", "table of contents", "index", "copyright", "copyright page", "notes", "endnotes",
                     "bibliography", "references", "acknowledgments", "acknowledgements", "about the author",
                     "about the authors", "also by", "title page", "cover", "dedication", "praise", "praise for",
                     "further reading", "permissions", "credits", "half title", "other books"]
        if exact.contains(t) { return true }
        let prefixes = ["also by", "praise for", "about the author", "copyright", "index", "bibliography", "notes to", "more praise"]
        return prefixes.contains { t.hasPrefix($0) }
    }

    /// Cheap heuristic: strip residual URLs, standalone OCR page markers, and obviously broken spaced letters.
    public static func cleanBlock(_ s: String) -> String {
        var t = s.replacingOccurrences(of: #"https?://\S+"#, with: "", options: .regularExpression)
        t = t.replacingOccurrences(of: #"(?i)\b(page|poge|pg)\s*\d{1,4}\b"#, with: "", options: .regularExpression)
        // Repair common OCR intra-word single-letter splits ("Flashbac k" -> "Flashback", "w ith" -> "with", "ma ny" -> "many")
        let ocrRepairs: [(String, String)] = [
            (#"\b([Ff]lashbac)\s+k\b"#, "$1k"),
            (#"\bw\s+ith\b"#, "with"),
            (#"\bw\s+here\b"#, "where"),
            (#"\bma\s+ny\b"#, "many"),
            (#"\b([Ee])xoer[li]ence\b"#, "$1xperience"),
            (#"\b([Dd])eveloDment\b"#, "$1evelopment"),
            (#"\bSkll\b"#, "Skill"),
        ]
        for (pat, rep) in ocrRepairs {
            t = t.replacingOccurrences(of: pat, with: rep, options: .regularExpression)
        }
        t = t.replacingOccurrences(of: #"\s+([,.;:!?])"#, with: "$1", options: .regularExpression)
        t = t.replacingOccurrences(of: #"[ ]{2,}"#, with: " ", options: .regularExpression)
        return t.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// HTML / XHTML to plain text with paragraph structure preserved.
public enum HTMLText {
    public static func toPlainText(_ html: String) -> String {
        var s = html
        // Remove non-content elements.
        for tag in ["head", "script", "style", "svg", "nav[^>]*epub:type=\"(toc|landmarks|page-list)\"", "noscript"] {
            s = s.replacingOccurrences(of: "<\(tag)[^>]*>[\\s\\S]*?</\(tag.split(separator: "[").first ?? "")>", with: " ",
                                       options: [.regularExpression, .caseInsensitive])
        }
        s = s.replacingOccurrences(of: #"<!--[\s\S]*?-->"#, with: " ", options: .regularExpression)
        // Block-level elements become paragraph breaks.
        s = s.replacingOccurrences(of: #"<br\s*/?>"#, with: "\n", options: [.regularExpression, .caseInsensitive])
        s = s.replacingOccurrences(of: #"<li[^>]*>"#, with: "\n\n• ", options: [.regularExpression, .caseInsensitive])
        s = s.replacingOccurrences(of: #"</?(p|div|h[1-6]|li|tr|blockquote|section|article|header|footer|table|ul|ol|figure|figcaption|dd|dt|aside)[^>]*>"#,
                                   with: "\n\n", options: [.regularExpression, .caseInsensitive])
        s = s.replacingOccurrences(of: #"<td[^>]*>"#, with: " ", options: [.regularExpression, .caseInsensitive])
        s = s.replacingOccurrences(of: #"<[^>]+>"#, with: "", options: .regularExpression)
        s = decodeEntities(s)
        // Inside paragraphs, newlines from source formatting are just spaces.
        let paras = s.components(separatedBy: "\n\n").map {
            $0.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        }.filter { !$0.isEmpty }
        return paras.joined(separator: "\n\n")
    }

    public static func title(in html: String) -> String? {
        for pattern in [#"<h1[^>]*>([\s\S]*?)</h1>"#, #"<h2[^>]*>([\s\S]*?)</h2>"#, #"<title[^>]*>([\s\S]*?)</title>"#] {
            if let r = html.range(of: pattern, options: [.regularExpression, .caseInsensitive]) {
                let inner = String(html[r]).replacingOccurrences(of: #"<[^>]+>"#, with: " ", options: .regularExpression)
                let t = decodeEntities(inner).replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
                    .trimmingCharacters(in: .whitespaces)
                if !t.isEmpty && t.count < 140 { return t }
            }
        }
        return nil
    }

    static let named: [String: String] = [
        "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": " ", "mdash": "—", "ndash": "–",
        "hellip": "…", "rsquo": "’", "lsquo": "‘", "rdquo": "”", "ldquo": "“", "bull": "•", "copy": "©",
        "reg": "®", "trade": "™", "eacute": "é", "egrave": "è", "aacute": "á", "agrave": "à", "ouml": "ö",
        "uuml": "ü", "auml": "ä", "ccedil": "ç", "ntilde": "ñ", "shy": "", "thinsp": " ", "ensp": " ", "emsp": " ",
        "middot": "·", "deg": "°", "frac12": "½", "times": "×", "rarr": "→", "larr": "←", "zwj": "", "zwnj": "",
    ]

    public static func decodeEntities(_ s: String) -> String {
        guard s.contains("&") else { return s }
        var out = ""
        out.reserveCapacity(s.count)
        var i = s.startIndex
        while i < s.endIndex {
            let c = s[i]
            if c == "&", let semi = s[i...].prefix(12).firstIndex(of: ";") {
                let entity = String(s[s.index(after: i)..<semi])
                var replacement: String?
                if entity.hasPrefix("#x") || entity.hasPrefix("#X") {
                    if let v = UInt32(entity.dropFirst(2), radix: 16), let u = Unicode.Scalar(v) { replacement = String(Character(u)) }
                } else if entity.hasPrefix("#") {
                    if let v = UInt32(entity.dropFirst()), let u = Unicode.Scalar(v) { replacement = String(Character(u)) }
                } else {
                    replacement = named[entity]
                }
                if let r = replacement {
                    out += r
                    i = s.index(after: semi)
                    continue
                }
            }
            out.append(c)
            i = s.index(after: i)
        }
        return out
    }
}
