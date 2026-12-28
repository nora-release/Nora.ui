import Foundation

/// How much streamed text appears at once: a letter, a word or a phrase.
public enum StreamUnit: Sendable, Hashable {
    case letter
    /// Up to the next space. Chinese, Japanese and Korean have no spaces, so there
    /// a word is one character, with closing punctuation kept with it.
    case word
    /// Up to and including the next , . ; : ! ? (or a CJK form, or a line break).
    case phrase

    /// Where the unit that starts at `start` ends, or `nil` while it has not all arrived.
    /// `final` says nothing more will arrive, which completes any unit.
    public func end(in characters: [Character], from start: Int, final: Bool) -> Int? {
        let count = characters.count
        guard start < count else { return nil }
        switch self {
        case .letter:
            return start + 1
        case .word:
            return Self.wordEnd(in: characters, from: start, final: final)
        case .phrase:
            var index = start
            while index < count, !Self.endsPhrase(characters[index]) { index += 1 }
            guard index < count else { return final ? count : nil }
            return Self.absorbingTrail(in: characters, from: index + 1)
        }
    }

    private static func wordEnd(in characters: [Character], from start: Int, final: Bool) -> Int? {
        let count = characters.count
        let first = characters[start]
        if first.isWhitespace {
            var index = start + 1
            while index < count, characters[index].isWhitespace { index += 1 }
            return index < count || final ? index : nil
        }
        if isCJK(first) || isClosing(first) {
            // Wait for what follows, so closing punctuation joins the character before it.
            guard start + 1 < count || final else { return nil }
            return absorbingTrail(in: characters, from: start + 1)
        }
        var index = start + 1
        while index < count, !characters[index].isWhitespace, !isCJK(characters[index]) { index += 1 }
        guard index < count || final else { return nil }
        return absorbingTrail(in: characters, from: index)
    }

    /// `index` moved past the closing punctuation and spaces that follow a unit.
    private static func absorbingTrail(in characters: [Character], from index: Int) -> Int {
        var index = index
        while index < characters.count, isClosing(characters[index]) { index += 1 }
        while index < characters.count, characters[index].isWhitespace, characters[index] != "\n" { index += 1 }
        return index
    }

    private static let phraseEnds: Set<Character> = [",", ".", ";", ":", "!", "?", "，", "。", "；", "：", "！", "？", "、", "\n"]
    private static let closers: Set<Character> = [
        "，", "。", "、", "；", "：", "！", "？", "）", "」", "』", "】", "》", "〉", "”", "’", "…",
        ",", ".", ";", ":", "!", "?", ")", "]", "}", "\"", "'",
    ]

    static func endsPhrase(_ character: Character) -> Bool { phraseEnds.contains(character) }
    static func isClosing(_ character: Character) -> Bool { closers.contains(character) }

    /// Whether `character` is written without spaces between words: Han, kana or Hangul.
    public static func isCJK(_ character: Character) -> Bool {
        guard let scalar = character.unicodeScalars.first?.value else { return false }
        switch scalar {
        case 0x1100 ... 0x11FF, 0x3040 ... 0x30FF, 0x3130 ... 0x318F, 0x3400 ... 0x4DBF,
             0x4E00 ... 0x9FFF, 0xAC00 ... 0xD7AF, 0xF900 ... 0xFAFF, 0x20000 ... 0x2FFFF:
            return true
        default:
            return false
        }
    }
}
