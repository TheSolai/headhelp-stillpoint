import Foundation
import NaturalLanguage

public struct BookChunk: Codable, Hashable, Sendable {
    public var index: Int
    public var section: String
    public var page: Int?
    public var pageLabel: String?
    public var text: String
    public var wordCount: Int

    public init(index: Int, section: String, page: Int?, pageLabel: String?, text: String) {
        self.index = index; self.section = section; self.page = page; self.pageLabel = pageLabel; self.text = text
        self.wordCount = text.split(whereSeparator: { $0.isWhitespace }).count
    }

    public var location: String {
        var parts: [String] = []
        let s = section.trimmingCharacters(in: .whitespaces)
        if !s.isEmpty && !s.hasPrefix("Part ") && s != "Front matter" { parts.append(s) }
        if let l = pageLabel { parts.append("p. \(l)") }
        return parts.joined(separator: ", ")
    }
}

/// Sentence-aware sliding-window chunker. Chunks never cross section boundaries, target ~`targetWords`
/// words (sized to fit the 256-token on-device embedding window) with `overlapWords` of trailing context.
public struct Chunker: Sendable {
    public var targetWords: Int
    public var overlapWords: Int
    public var minWords: Int

    public init(targetWords: Int = 170, overlapWords: Int = 35, minWords: Int = 40) {
        self.targetWords = targetWords; self.overlapWords = overlapWords; self.minWords = minWords
    }

    struct Sentence { let text: String; let words: Int; let page: Int?; let label: String? }

    public func chunk(_ doc: ExtractedDocument) -> [BookChunk] {
        var out: [BookChunk] = []
        let tokenizer = NLTokenizer(unit: .sentence)
        for section in doc.sections {
            var sentences: [Sentence] = []
            for block in section.blocks {
                tokenizer.string = block.text
                var any = false
                tokenizer.enumerateTokens(in: block.text.startIndex..<block.text.endIndex) { range, _ in
                    let s = block.text[range].trimmingCharacters(in: .whitespacesAndNewlines)
                    if !s.isEmpty {
                        any = true
                        // Split pathological run-on "sentences" (tables, lists) into word windows.
                        let words = s.split(whereSeparator: { $0.isWhitespace })
                        if words.count > targetWords {
                            var i = 0
                            while i < words.count {
                                let slice = words[i..<min(words.count, i + targetWords / 2)]
                                sentences.append(Sentence(text: slice.joined(separator: " "), words: slice.count, page: block.page, label: block.pageLabel))
                                i += targetWords / 2
                            }
                        } else {
                            sentences.append(Sentence(text: s, words: words.count, page: block.page, label: block.pageLabel))
                        }
                    }
                    return true
                }
                if !any, !block.text.isEmpty {
                    sentences.append(Sentence(text: block.text, words: block.text.split(whereSeparator: { $0.isWhitespace }).count, page: block.page, label: block.pageLabel))
                }
            }
            guard !sentences.isEmpty else { continue }

            var start = 0
            while start < sentences.count {
                var end = start
                var words = 0
                while end < sentences.count && (words < targetWords || end == start) {
                    words += sentences[end].words
                    end += 1
                }
                let window = sentences[start..<end]
                let text = window.map(\.text).joined(separator: " ")
                if words >= minWords || out.isEmpty || end == sentences.count {
                    // Merge a tiny tail into the previous chunk of the same section.
                    if words < minWords, let last = out.last, last.section == section.title, start > 0 {
                        out[out.count - 1] = BookChunk(index: last.index, section: last.section, page: last.page,
                                                       pageLabel: last.pageLabel, text: last.text + " " + text)
                    } else {
                        let first = window.first!
                        out.append(BookChunk(index: out.count, section: section.title, page: first.page, pageLabel: first.label, text: text))
                    }
                }
                if end >= sentences.count { break }
                // Step back to create overlap.
                var back = end
                var overlap = 0
                while back > start + 1 && overlap < overlapWords {
                    back -= 1
                    overlap += sentences[back].words
                }
                start = max(start + 1, back)
            }
        }
        return out
    }
}
