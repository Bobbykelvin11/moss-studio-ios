import Foundation

/// Client-side copy of the server's permanent guardrails (the server enforces them too).
/// Deliberately narrow: blocks minor / under-18 wording and a basic list of real public figures only.
public enum ContentGuard {
    public struct Verdict: Equatable {
        public let ok: Bool
        public let message: String
    }

    public static let adultNegative = "child, children, kid, minor, underage, teen, teenager, young-looking, childlike, juvenile, toddler, baby face, school uniform, loli"

    private static var cache: [String: NSRegularExpression] = [:]
    private static let lock = NSLock()

    private static func rx(_ pattern: String) -> NSRegularExpression {
        lock.lock(); defer { lock.unlock() }
        if let r = cache[pattern] { return r }
        let r = try! NSRegularExpression(pattern: pattern)
        cache[pattern] = r
        return r
    }

    private static func firstMatch(_ pattern: String, in text: String) -> NSTextCheckingResult? {
        rx(pattern).firstMatch(in: text, range: NSRange(text.startIndex..., in: text))
    }

    private static func sub(_ pattern: String, _ template: String, _ text: String) -> String {
        rx(pattern).stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: template)
    }

    private static let leetMap: [Character: Character] = ["0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "@": "a", "$": "s", "!": "i", "|": "i"]

    static func base(_ text: String) -> String {
        let zeroWidth: Set<Unicode.Scalar> = ["\u{200B}", "\u{200C}", "\u{200D}", "\u{2060}", "\u{FEFF}", "\u{00AD}"]
        var scalars = String.UnicodeScalarView()
        for s in text.decomposedStringWithCompatibilityMapping.unicodeScalars
        where !zeroWidth.contains(s) && !CharacterSet.nonBaseCharacters.contains(s) {
            scalars.append(s)
        }
        return String(scalars).lowercased()
    }

    static func words(_ text: String, leet: Bool) -> String {
        var t = base(text)
        if leet { t = String(t.map { leetMap[$0] ?? $0 }) }
        t = sub(#"(.)\1{2,}"#, "$1", t)
        t = sub(#"[^a-z0-9]+"#, " ", t)
        t = sub(#"\s+"#, " ", t)
        return t.trimmingCharacters(in: .whitespaces)
    }

    static func squash(_ text: String) -> String { sub(#"[^a-z]+"#, "", words(text, leet: true)) }

    private static let numWords = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen"]

    private static func ageUnder18(_ s: String) -> Bool {
        for p in MossPatterns.ageDigits {
            let r = rx(p)
            for m in r.matches(in: s, range: NSRange(s.startIndex..., in: s)) {
                if let rg = Range(m.range(at: 1), in: s), let n = Int(s[rg]), n > 0, n < 18 { return true }
            }
        }
        for p in [MossPatterns.ageWords, MossPatterns.ageWords2] {
            for m in rx(p).matches(in: s, range: NSRange(s.startIndex..., in: s)) {
                if let rg = Range(m.range(at: 1), in: s), numWords.contains(String(s[rg])) { return true }
            }
        }
        return false
    }

    /// Short reason if the text refers to a minor / under-18, else nil.
    public static func minorHit(_ text: String) -> String? {
        let plain = words(text, leet: false)
        let leet = words(text, leet: true)
        let ageText = sub(#"[^a-z0-9/]+"#, " ", sub(#"(.)\1{2,}"#, "$1", base(text)))
        if ageUnder18(ageText) || ageUnder18(plain) { return "age under 18" }
        for candidate in [plain, leet] {
            if let m = firstMatch(MossPatterns.minorWords, in: candidate), let r = Range(m.range, in: candidate) {
                return String(candidate[r])
            }
        }
        let sq = squash(text)
        for term in MossPatterns.squashed where sq.contains(term) { return term }
        return nil
    }

    public static func celebrityHit(_ text: String) -> String? {
        for candidate in [words(text, leet: false), words(text, leet: true)] {
            for p in [MossPatterns.names, MossPatterns.likeness] {
                if let m = firstMatch(p, in: candidate), let r = Range(m.range, in: candidate) {
                    return String(candidate[r])
                }
            }
        }
        return nil
    }

    public static func check(_ texts: String...) -> Verdict {
        let joined = texts.filter { !$0.isEmpty }.joined(separator: " . ")
        if let hit = minorHit(joined) {
            return Verdict(ok: false, message: "Blocked: the prompt refers to a minor or an age under 18 ('\(hit)'). This app only makes images of adults (18+).")
        }
        if let hit = celebrityHit(joined) {
            return Verdict(ok: false, message: "Blocked: '\(hit)' looks like a real person's name. Describe a fictional adult instead; real people are not allowed.")
        }
        return Verdict(ok: true, message: "")
    }
}
