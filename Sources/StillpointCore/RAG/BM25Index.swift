import Foundation

/// Lightweight tokenizer + stemmer for keyword search.
public enum TextTokenizer {
    static let stopwords: Set<String> = [
        "a", "about", "above", "after", "again", "against", "all", "am", "an", "and", "any", "are", "as", "at", "be",
        "because", "been", "before", "being", "below", "between", "both", "but", "by", "can", "could", "did", "do",
        "does", "doing", "down", "during", "each", "few", "for", "from", "further", "had", "has", "have", "having",
        "he", "her", "here", "hers", "herself", "him", "himself", "his", "how", "i", "if", "in", "into", "is", "it",
        "its", "itself", "just", "me", "more", "most", "my", "myself", "no", "nor", "not", "now", "of", "off", "on",
        "once", "only", "or", "other", "our", "ours", "ourselves", "out", "over", "own", "same", "she", "should",
        "so", "some", "such", "than", "that", "the", "their", "theirs", "them", "themselves", "then", "there",
        "these", "they", "this", "those", "through", "to", "too", "under", "until", "up", "very", "was", "we",
        "were", "what", "when", "where", "which", "while", "who", "whom", "why", "will", "with", "would", "you",
        "your", "yours", "yourself", "yourselves", "also", "may", "might", "must", "us", "one", "get", "got",
        "really", "much", "many", "like", "im", "ive", "dont", "cant", "feel", "feeling", "know", "think", "want",
    ]

    /// Lower-cased, stop-word-filtered, lightly stemmed terms.
    public static func terms(_ text: String, keepStopwords: Bool = false) -> [String] {
        var out: [String] = []
        var cur = ""
        func flush() {
            if cur.count >= 2 {
                if keepStopwords || !stopwords.contains(cur) { out.append(stem(cur)) }
            }
            cur = ""
        }
        for ch in text.lowercased() {
            if ch.isLetter || ch.isNumber { cur.append(ch) }
            else if ch == "'" || ch == "’" { continue }
            else { flush() }
        }
        flush()
        return out
    }

    /// Conservative suffix-stripping stemmer (Porter-lite) — keeps related forms together
    /// (e.g. "breathing", "breathe", "breaths" → "breath"; "traumatic", "traumas" → "trauma").
    public static func stem(_ w: String) -> String {
        guard w.count > 4 else { return w }
        var s = w
        let rules: [(String, String)] = [
            ("izations", "ize"), ("ization", "ize"), ("fulness", "ful"), ("ousness", "ous"), ("iveness", "ive"),
            ("ational", "ate"), ("ically", "ic"), ("ations", "ate"), ("ation", "ate"), ("nesses", ""), ("ness", ""),
            ("ments", ""), ("ment", ""), ("ities", ""), ("ity", ""), ("ingly", ""), ("edly", ""), ("ings", ""), ("ing", ""),
            ("atic", "a"), ("ies", "y"), ("ied", "y"), ("ers", ""), ("ed", ""), ("es", ""), ("ly", ""), ("er", ""), ("s", ""),
        ]
        for (suf, rep) in rules where s.hasSuffix(suf) && s.count - suf.count >= 3 {
            if suf == "s" && (s.hasSuffix("ss") || s.hasSuffix("us") || s.hasSuffix("is")) { break }
            s = String(s.dropLast(suf.count)) + rep
            break
        }
        // breathe -> breath, relax(e) etc.
        if s.hasSuffix("e") && s.count > 4 { s.removeLast() }
        // doubled consonant: "tapp" -> "tap"
        if let last = s.last, s.count > 3, s.dropLast().last == last, !"lsz".contains(last), !"aeiou".contains(last) { s.removeLast() }
        return s
    }
}

/// In-memory Okapi BM25 inverted index.
public struct BM25Index: Sendable {
    public var k1: Double = 1.4
    public var b: Double = 0.75
    private(set) var postings: [String: [(doc: Int32, tf: UInt16)]] = [:]
    private(set) var docLengths: [Int] = []
    private(set) var avgLength: Double = 1

    public init() {}

    public init(documents: [String]) {
        for d in documents { add(d) }
        finalize()
    }

    public var count: Int { docLengths.count }

    public mutating func add(_ text: String) {
        let docID = Int32(docLengths.count)
        let toks = TextTokenizer.terms(text)
        docLengths.append(toks.count)
        var tf: [String: Int] = [:]
        for t in toks { tf[t, default: 0] += 1 }
        for (t, c) in tf { postings[t, default: []].append((docID, UInt16(min(c, Int(UInt16.max))))) }
    }

    public mutating func finalize() {
        avgLength = docLengths.isEmpty ? 1 : Double(docLengths.reduce(0, +)) / Double(docLengths.count)
    }

    /// Returns (docIndex, score) sorted descending.
    public func search(_ query: String, limit: Int, allowed: ((Int) -> Bool)? = nil) -> [(Int, Double)] {
        let qTerms = Array(Set(TextTokenizer.terms(query)))
        guard !qTerms.isEmpty, !docLengths.isEmpty else { return [] }
        let N = Double(docLengths.count)
        var scores: [Int: Double] = [:]
        for t in qTerms {
            guard let plist = postings[t] else { continue }
            let df = Double(plist.count)
            let idf = log(1 + (N - df + 0.5) / (df + 0.5))
            for p in plist {
                let d = Int(p.doc)
                if let allowed, !allowed(d) { continue }
                let tf = Double(p.tf)
                let dl = Double(docLengths[d])
                let s = idf * (tf * (k1 + 1)) / (tf + k1 * (1 - b + b * dl / avgLength))
                scores[d, default: 0] += s
            }
        }
        return scores.sorted { $0.value > $1.value }.prefix(limit).map { ($0.key, $0.value) }
    }
}
