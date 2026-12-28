import Foundation

/// Markdown that is still being written, made to read as it will once its last marks arrive:
/// bold, italic, struck and code text that has begun is closed, and a mark that is only half
/// there, a link, a table's header or a code fence's first line is left out until the rest comes.
/// So no mark shows as text for a moment and then goes.
public enum UnfinishedMarkdown {
    /// How long a link's label may be. A bracket open for longer is text.
    private static let longestLabel = 80

    public static func closed(_ source: String) -> String {
        let lines = source.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
        guard let last = lines.last else { return source }
        let fences = Fences(lines)
        if let open = fences.open {
            let isHalfClosing = lines.count - 1 > open.line && !last.isEmpty && last.trimmed.allSatisfy { $0 == open.mark }
            return open.line == lines.count - 1 || isHalfClosing ? String(source[..<last.startIndex]) : source
        }
        guard fences.lastClosed != lines.count - 1 else { return source }
        if let start = unfinishedTable(in: lines) { return String(source[..<start]) }
        guard !isOnlyMarks(last) else { return String(source[..<last.startIndex]) }

        guard let first = firstLineOfParagraph(in: lines, after: fences.lastClosed) else { return source }
        let line = lines[first]
        let content = contentStart(of: line)
        let text = source[content...]
        if first == lines.count - 1, isHalfTaskBox(text, in: line) { return String(source[..<line.startIndex]) }
        let start = cellStart(in: text, of: line)
        let closed = closedInline(source[start...])
        // A list item or heading of which only marks have arrived is not there yet.
        if first == lines.count - 1, start == content, closed.allSatisfy(\.isWhitespace) { return String(source[..<line.startIndex]) }
        return source[..<start] + closed
    }

    // MARK: - Blocks

    /// The fenced code in the lines: the fence still open at the end, and the last line that closed one.
    private struct Fences {
        var open: (line: Int, mark: Character, count: Int)?
        var lastClosed: Int?

        init(_ lines: [Substring]) {
            for (index, line) in lines.enumerated() {
                let text = line.drop { $0 == " " || $0 == "\t" || $0 == ">" }
                guard let mark = text.first, mark == "`" || mark == "~" else { continue }
                let count = text.prefix { $0 == mark }.count
                let rest = text.dropFirst(count)
                if let open {
                    guard mark == open.mark, count >= open.count, rest.allSatisfy(\.isWhitespace) else { continue }
                    self.open = nil
                    lastClosed = index
                } else if count >= 3, mark == "~" || !rest.contains("`") {
                    open = (index, mark, count)
                }
            }
        }
    }

    /// Where a table starts whose header and the line under it are not both there yet.
    private static func unfinishedTable(in lines: [Substring]) -> String.Index? {
        func isRow(_ index: Int) -> Bool { index >= 0 && lines[index].trimmed.hasPrefix("|") }
        let last = lines.count - 1
        guard isRow(last) || (lines[last].isEmpty && isRow(last - 1)) else { return nil }
        guard isRow(last), isRow(last - 1) else {
            let header = isRow(last) ? last : last - 1
            return isRow(header - 1) ? nil : lines[header].startIndex
        }
        guard !isRow(last - 2) else { return nil }
        let divider = lines[last].trimmed
        guard divider.allSatisfy({ "|-: \t".contains($0) }) else { return nil }
        let isWhole = divider.hasSuffix("|") && divider.count { $0 == "|" } >= bars(in: lines[last - 1]).count
        return isWhole ? nil : lines[last - 1].startIndex
    }

    /// A line of nothing but marks may yet be a list item, a heading, a rule or bold text; under a
    /// paragraph, a lone `-` would even make that a heading.
    private static func isOnlyMarks(_ line: Substring) -> Bool {
        let text = line.trimmed
        guard !text.isEmpty, !text.hasPrefix("|") else { return false }
        if text.allSatisfy({ "-=*+#>_~`".contains($0) || $0.isWhitespace }) { return true }
        let rest = text.drop(while: \.isASCIIDigit)
        return rest.count < text.count && (rest.isEmpty || rest == "." || rest == ")")
    }

    /// The first line of the paragraph, list item or heading the text ends in, `nil` when it ends
    /// between two.
    private static func firstLineOfParagraph(in lines: [Substring], after closedFence: Int?) -> Int? {
        var index = lines.count - 1
        if lines[index].isEmpty, index > 0 { index -= 1 }
        guard !lines[index].allSatisfy(\.isWhitespace), index != closedFence else { return nil }
        if index < lines.count - 1, lines[index].trimmed.hasPrefix("#") || lines[index].trimmed.hasPrefix("|") { return nil }
        while index > 0, contentStart(of: lines[index]) == lines[index].startIndex, !lines[index].trimmed.hasPrefix("|") {
            let previous = lines[index - 1]
            guard !previous.allSatisfy(\.isWhitespace), index - 1 != closedFence, !previous.trimmed.hasPrefix("|"),
                  !previous.trimmed.hasPrefix("#") else { break }
            index -= 1
        }
        return index
    }

    /// Where a line's text starts, after the marks that make it a quote, a list item or a heading.
    private static func contentStart(of line: Substring) -> String.Index {
        var start = line.startIndex
        while true {
            let rest = line[start...].drop { $0 == " " || $0 == "\t" }
            let mark: Substring
            if rest.hasPrefix(">") {
                mark = rest.prefix(1)
            } else if let first = rest.first, "-*+".contains(first), rest.dropFirst().first?.isWhitespace == true {
                mark = rest.prefix(2)
            } else {
                let hashes = rest.prefix { $0 == "#" }
                let digits = rest.prefix(while: \.isASCIIDigit)
                let ending = rest.dropFirst(digits.count).prefix(2)
                if (1 ... 6).contains(hashes.count), rest.dropFirst(hashes.count).first?.isWhitespace == true {
                    mark = rest.prefix(hashes.count + 1)
                } else if (1 ... 9).contains(digits.count), ending == ". " || ending == ") " {
                    mark = rest.prefix(digits.count + 2)
                } else {
                    return start
                }
            }
            start = mark.endIndex
        }
    }

    /// Whether a list item has only the start of a task's box, such as `[` or `[x]`.
    private static func isHalfTaskBox(_ text: Substring, in line: Substring) -> Bool {
        text.startIndex > line.startIndex && ["[", "[ ", "[x", "[X", "[ ]", "[x]", "[X]"].contains(text.trimmingSuffix(while: \.isNewline))
    }

    /// Where the cell being written starts in a table's row; marks do not reach across cells.
    private static func cellStart(in text: Substring, of line: Substring) -> String.Index {
        guard line.trimmed.hasPrefix("|"), let bar = bars(in: text).last else { return text.startIndex }
        return text.index(after: bar)
    }

    private static func bars(in text: Substring) -> [String.Index] {
        var isEscaped = false
        return text.indices.filter { index in
            defer { isEscaped = !isEscaped && text[index] == "\\" }
            return text[index] == "|" && !isEscaped
        }
    }

    // MARK: - Text

    private struct Mark {
        let character: Character
        var count: Int
        /// Where its text starts.
        let content: Int
        let start: Int
    }

    private static func closedInline(_ source: Substring) -> String {
        let text = Array(source)
        var open: [Mark] = []
        var end = text.count
        var closingCode = ""
        var index = 0
        scan: while index < text.count {
            let character = text[index]
            switch character {
            case "\\":
                guard index + 1 < text.count else {
                    end = index
                    break scan
                }
                index += 2
            case "`":
                let count = run(of: character, in: text, at: index)
                if let next = closingCodeEnd(in: text, from: index + count, count: count) {
                    index = next
                    continue
                }
                let written = (index + count ..< text.count).last { text[$0] != "`" }
                if let written, text[index + count ... written].contains(where: { !$0.isWhitespace }) {
                    end = written + 1
                    closingCode = String(repeating: "`", count: count)
                } else {
                    end = index
                }
                break scan
            case "[":
                switch link(in: text, at: index) {
                case let .whole(next): index = next
                case .text: index += 1
                case .unfinished:
                    end = index > 0 && text[index - 1] == "!" ? index - 1 : index
                    break scan
                }
            case "*", "_", "~":
                let count = run(of: character, in: text, at: index)
                guard take(character, count: count, at: index, in: text, open: &open) else {
                    end = index
                    break scan
                }
                index += count
            default:
                index += 1
            }
        }
        if closingCode.isEmpty {
            // Marks with nothing after them yet.
            while let last = open.last, text[last.content ..< end].allSatisfy(\.isWhitespace) {
                end = last.start
                open.removeLast()
            }
        }
        guard !open.isEmpty || !closingCode.isEmpty else { return String(text[..<end]) }
        // A closing mark after a space would be text.
        let space = closingCode.isEmpty ? text[..<end].reversed().prefix(while: \.isWhitespace).count : 0
        let closing = open.reversed().map { String(repeating: $0.character, count: $0.count) }.joined()
        return String(text[..<(end - space)]) + closingCode + closing + String(text[(end - space) ..< end])
    }

    private static func run(of character: Character, in text: [Character], at start: Int) -> Int {
        text[start...].prefix { $0 == character }.count
    }

    /// Where the code that starts at `start` ends, past its closing backticks.
    private static func closingCodeEnd(in text: [Character], from start: Int, count: Int) -> Int? {
        var index = start
        while index < text.count {
            guard text[index] == "`" else {
                index += 1
                continue
            }
            let length = run(of: "`", in: text, at: index)
            index += length
            if length == count { return index }
        }
        return nil
    }

    /// Opens or closes emphasis at a run of marks. `false` when the run ends the text and may be
    /// only part of what is coming.
    private static func take(_ character: Character, count: Int, at index: Int, in text: [Character], open: inout [Mark]) -> Bool {
        let before = index > 0 ? text[index - 1] : nil
        let after = index + count < text.count ? text[index + count] : nil
        let begun = open.last { $0.character == character }
        let closes = begun != nil && before?.isWhitespace == false
        guard let after else {
            guard closes, let begun, count >= begun.count else { return false }
            close(character, count: count, in: &open)
            return true
        }
        guard count <= 3, character != "~" || count == 2 else { return true }
        // `2*3`, `a**b` and `snake_case` are text.
        let isInsideWord = before.map { $0.isASCII && ($0.isLetter || $0.isNumber) } == true && (after.isLetter || after.isNumber)
        let opens = !after.isWhitespace && !isInsideWord && (character != "_" || before.map { !$0.isLetter && !$0.isNumber } ?? true)
        if closes, let begun, !opens || count >= begun.count {
            close(character, count: count, in: &open)
        } else if opens {
            open.append(Mark(character: character, count: count, content: index + count, start: index))
        }
        return true
    }

    private static func close(_ character: Character, count: Int, in open: inout [Mark]) {
        var left = count
        while left > 0, let position = open.lastIndex(where: { $0.character == character }) {
            open.removeSubrange((position + 1)...)
            let used = min(left, open[position].count)
            left -= used
            open[position].count -= used
            if open[position].count == 0 { open.removeLast() }
        }
    }

    private enum Link {
        /// The link ends before this place.
        case whole(Int)
        case unfinished
        case text
    }

    private static func link(in text: [Character], at start: Int) -> Link {
        guard let label = closing("]", of: "[", in: text, from: start) else {
            return text.count - start > longestLabel || text[start...].contains(where: \.isNewline) ? .text : .unfinished
        }
        guard label + 1 < text.count else { return .unfinished }
        switch text[label + 1] {
        case "(":
            if let end = closing(")", of: "(", in: text, from: label + 1) { return .whole(end + 1) }
            return text[label...].contains(where: \.isNewline) ? .text : .unfinished
        case "[":
            if let end = closing("]", of: "[", in: text, from: label + 1) { return .whole(end + 1) }
            return text.count - label > longestLabel ? .text : .unfinished
        default:
            return .text
        }
    }

    private static func closing(_ closing: Character, of opening: Character, in text: [Character], from start: Int) -> Int? {
        var depth = 0
        var index = start
        while index < text.count {
            switch text[index] {
            case "\\": index += 1
            case opening: depth += 1
            case closing:
                depth -= 1
                if depth == 0 { return index }
            default: break
            }
            index += 1
        }
        return nil
    }
}

private extension Substring {
    var trimmed: Substring { drop(while: \.isWhitespace).trimmingSuffix(while: \.isWhitespace) }

    func trimmingSuffix(while isLeftOut: (Character) -> Bool) -> Substring {
        var end = endIndex
        while end > startIndex, isLeftOut(self[index(before: end)]) { end = index(before: end) }
        return self[..<end]
    }
}

private extension Character {
    var isASCIIDigit: Bool { isASCII && isNumber }
}
