import Foundation

struct MarkdownReferences {
    private static let definition = try! NSRegularExpression(pattern: #"^ {0,3}\[(?!\^)(?:\\.|[^\[\]\\])+\]:"#)
    private static let fence = try! NSRegularExpression(pattern: #"^ {0,3}(`{3,}|~{3,})(.*)$"#)
    private let definitions: String
    let lines: [String]
    var isEmpty: Bool { definitions.isEmpty }

    init(markdown: String = "") {
        let source = markdown.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        guard Self.mayDefine(in: markdown) else {
            definitions = ""
            lines = source
            return
        }
        let visibleLines = Self.visibleLines(in: markdown, source: source)
        var visible: [String] = []
        var definitions: [String] = []
        var openFence: (character: Character, count: Int)?
        var index = 0
        while index < source.count {
            let line = source[index]
            if let match = Self.fence.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
               let range = Range(match.range(at: 1), in: line), let character = line[range].first {
                let count = line[range].count
                if let current = openFence {
                    let suffix = Range(match.range(at: 2), in: line).map { String(line[$0]) } ?? ""
                    if character == current.character, count >= current.count, suffix.trimmingCharacters(in: .whitespaces).isEmpty {
                        openFence = nil
                    }
                } else {
                    openFence = (character, count)
                }
                visible.append(line)
                index += 1
                continue
            }
            guard openFence == nil,
                  !visibleLines.contains(index + 1),
                  Self.definition.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) != nil else {
                visible.append(line)
                index += 1
                continue
            }
            var consumed = 0
            var definition = ""
            for count in 1...min(3, source.count - index) {
                let candidate = source[index..<(index + count)].joined(separator: "\n")
                guard let parsed = try? AttributedString(markdown: candidate), parsed.characters.isEmpty else { continue }
                consumed = count
                definition = candidate
            }
            guard consumed > 0 else {
                visible.append(line)
                index += 1
                continue
            }
            definitions.append(definition)
            index += consumed
        }
        self.definitions = definitions.joined(separator: "\n")
        lines = visible
    }

    /// Every definition, of a link or a footnote, has these marks after its label.
    static func mayDefine(in markdown: String) -> Bool { (markdown as NSString).range(of: "]:", options: .literal).location != NSNotFound }

    func resolve(in text: String) -> String {
        guard !definitions.isEmpty, text.contains("[") else { return text }
        let literalRanges = inlineLiteralRanges(in: text)
        let brackets = Self.brackets(in: text, excluding: literalRanges)
        var destinations: [String: URL] = [:]
        var missing: Set<String> = []
        var result = ""
        var cursor = text.startIndex
        while cursor < text.endIndex {
            guard text[cursor] == "[", !Self.isEscaped(cursor, in: text),
                  !literalRanges.contains(where: { $0.contains(cursor) }),
                  let labelEnd = brackets[cursor] else {
                result.append(text[cursor])
                cursor = text.index(after: cursor)
                continue
            }
            let labelStart = text.index(after: cursor)
            let label = String(text[labelStart..<labelEnd])
            var end = text.index(after: labelEnd)
            var reference = label
            if end < text.endIndex, text[end] == "(" {
                end = Self.inlineDestinationEnd(after: end, in: text) ?? end
                result.append(contentsOf: text[cursor..<end])
                cursor = end
                continue
            }
            if end < text.endIndex, text[end] == "[", let referenceEnd = brackets[end] {
                let explicit = String(text[text.index(after: end)..<referenceEnd])
                if !explicit.isEmpty { reference = explicit }
                end = text.index(after: referenceEnd)
            }
            if cursor > text.startIndex, text[text.index(before: cursor)] == "!", !Self.isEscaped(text.index(before: cursor), in: text) {
                result.append(contentsOf: text[cursor..<end])
                cursor = end
                continue
            }
            let url = missing.contains(reference) ? nil : destinations[reference] ?? resolvedURL(reference: reference)
            guard !reference.hasPrefix("^"), let url else {
                missing.insert(reference)
                result.append(contentsOf: text[cursor..<end])
                cursor = end
                continue
            }
            destinations[reference] = url
            let destination = url.absoluteString.replacingOccurrences(of: ">", with: "%3E")
            result.append("[\(label)](<\(destination)>)")
            cursor = end
        }
        return result
    }

    private func resolvedURL(reference: String) -> URL? {
        let source = "[\(reference)]\n\n" + definitions
        guard let parsed = try? AttributedString(markdown: source), !parsed.characters.isEmpty,
              parsed.runs.allSatisfy({ $0.link != nil }) else { return nil }
        return parsed.runs.compactMap(\.link).first
    }

    private static func visibleLines(in markdown: String, source: [String]) -> Set<Int> {
        guard source.contains(where: { definition.firstMatch(in: $0, range: NSRange($0.startIndex..., in: $0)) != nil }),
              let parsed = try? AttributedString(markdown: markdown.replacingOccurrences(of: "\r\n", with: "\n"),
                                                options: .init(appliesSourcePositionAttributes: true)) else { return [] }
        var result: Set<Int> = []
        for run in parsed.runs {
            guard let position = run.markdownSourcePosition else { continue }
            result.formUnion(position.startLine...position.endLine)
        }
        return result
    }

    private static func inlineDestinationEnd(after opening: String.Index, in text: String) -> String.Index? {
        var depth = 1
        var cursor = text.index(after: opening)
        while cursor < text.endIndex {
            if !isEscaped(cursor, in: text) {
                if text[cursor] == "(" { depth += 1 }
                if text[cursor] == ")" { depth -= 1 }
                if depth == 0 { return text.index(after: cursor) }
            }
            cursor = text.index(after: cursor)
        }
        return nil
    }

    private func inlineLiteralRanges(in text: String) -> [Range<String.Index>] {
        guard let parsed = try? AttributedString(markdown: text, options: .init(
            interpretedSyntax: .inlineOnlyPreservingWhitespace, appliesSourcePositionAttributes: true
        )) else { return [] }
        var ranges: [Range<String.Index>] = []
        for run in parsed.runs where run.inlinePresentationIntent?.contains(.code) == true || run.link != nil {
            if let position = run.markdownSourcePosition, let range = Range(position, in: text) {
                ranges.append(range)
                continue
            }
            guard run.link != nil else { continue }
            let literal = String(parsed[run.range].characters)
            var cursor = text.startIndex
            while !literal.isEmpty, let match = text.range(of: literal, options: .literal, range: cursor..<text.endIndex) {
                ranges.append(match)
                cursor = match.upperBound
            }
        }
        return ranges
    }

    private static func brackets(in text: String, excluding codeRanges: [Range<String.Index>]) -> [String.Index: String.Index] {
        var openings: [String.Index] = []
        var result: [String.Index: String.Index] = [:]
        for cursor in text.indices where !isEscaped(cursor, in: text) && !codeRanges.contains(where: { $0.contains(cursor) }) {
            if text[cursor] == "[" { openings.append(cursor) }
            if text[cursor] == "]", let opening = openings.popLast() { result[opening] = cursor }
        }
        return result
    }

    private static func isEscaped(_ index: String.Index, in text: String) -> Bool {
        var cursor = index
        var slashes = 0
        while cursor > text.startIndex {
            cursor = text.index(before: cursor)
            guard text[cursor] == "\\" else { break }
            slashes += 1
        }
        return !slashes.isMultiple(of: 2)
    }
}
