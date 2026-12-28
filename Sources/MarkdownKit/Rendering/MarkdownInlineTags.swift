import AppKit

/// The HTML tags Markdown has no marks for, drawn as LobeHub's `remarkGfmPlus` and `remarkBr` have
/// them: small raised and lowered text, underlines, highlights, keys and line breaks.
enum MarkdownInlineTag: String {
    case sub, sup, ins, u, kbd, mark, del, b, strong, i, em

    /// A run of a line, with the tags around it.
    struct Piece {
        var text: String
        var attributes: AttributeContainer
        var tags: [MarkdownInlineTag] = []
        fileprivate var isHTML: Bool { attributes.inlinePresentationIntent?.contains(.inlineHTML) == true }
        fileprivate var isCode: Bool { attributes.inlinePresentationIntent?.contains(.code) == true }
    }

    private static let tag = try! NSRegularExpression(pattern: #"<(/?)(\w+)\s*>"#)

    /// The line's runs without the tags they are drawn by. A tag that is never closed, and one not
    /// known, stays as it is written.
    static func pieces(of line: AttributedString) -> [Piece] {
        var pieces = line.runs.flatMap { run in split(String(line[run.range].characters), run.attributes) }
        var open: [(tag: MarkdownInlineTag, index: Int)] = []
        var hidden = IndexSet()
        for index in pieces.indices where pieces[index].isHTML {
            guard let (tag, closes) = read(pieces[index].text) else { continue }
            guard closes else { open.append((tag, index)); continue }
            guard let start = open.lastIndex(where: { $0.tag == tag }) else { continue }
            for inside in open[start].index + 1 ..< index { pieces[inside].tags.append(tag) }
            hidden.insert(open[start].index)
            hidden.insert(index)
            open.removeSubrange(start...)
        }
        return pieces.enumerated().filter { !hidden.contains($0.offset) }.map(\.element)
    }

    /// Tags written side by side come as one run.
    private static func split(_ text: String, _ attributes: AttributeContainer) -> [Piece] {
        let whole = Piece(text: text, attributes: attributes)
        if !whole.isHTML { return [whole.isCode ? whole : Piece(text: breakingLines(in: text), attributes: attributes)] }
        if breakingLines(in: text) != text {
            var plain = attributes
            plain.inlinePresentationIntent?.remove(.inlineHTML)
            return [Piece(text: breakingLines(in: text), attributes: plain)]
        }
        let string = text as NSString
        let tags = tag.matches(in: text, range: NSRange(location: 0, length: string.length))
        guard tags.count > 1, tags.reduce(0, { $0 + $1.range.length }) == string.length else { return [whole] }
        return tags.map { Piece(text: string.substring(with: $0.range), attributes: attributes) }
    }

    /// `<br>` as a line break inside the paragraph.
    private static func breakingLines(in text: String) -> String {
        guard text.contains("<") else { return text }
        return text.replacingOccurrences(of: #"<\s*br\s*/?\s*>"#, with: "\u{2028}", options: [.regularExpression, .caseInsensitive])
    }

    private static func read(_ text: String) -> (MarkdownInlineTag, closes: Bool)? {
        let range = NSRange(location: 0, length: (text as NSString).length)
        guard let match = tag.firstMatch(in: text, range: range), match.range == range,
              let name = Range(match.range(at: 2), in: text), let tag = MarkdownInlineTag(rawValue: text[name].lowercased()) else { return nil }
        return (tag, match.range(at: 1).length > 0)
    }

    /// The keys of a `<kbd>` as the Mac writes them: `mod+c` as ⌘ C.
    static func keys(_ text: String) -> String {
        let symbols = [
            "mod": "⌘", "meta": "⌘", "cmd": "⌘", "command": "⌘", "commandorcontrol": "⌘", "ctrl": "⌃", "control": "⌃",
            "alt": "⌥", "option": "⌥", "shift": "⇧", "enter": "↩", "return": "↩", "backspace": "⌫", "delete": "⌫",
            "tab": "⇥", "esc": "⎋", "escape": "⎋", "space": "Space", "up": "↑", "down": "↓", "left": "←", "right": "→",
        ]
        return text.split(separator: "+").map { key in
            let key = key.trimmingCharacters(in: .whitespaces)
            return symbols[key.lowercased()] ?? (key.count == 1 ? key.uppercased() : key)
        }.joined(separator: " ")
    }
}
