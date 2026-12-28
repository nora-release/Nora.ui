import Foundation

enum MarkdownInlineParser {
    private static let cjk = try! NSRegularExpression(pattern: #"^[\p{ea=W}\p{ea=F}\p{ea=H}\p{sc=Hangul}]$"#)

    static func parse(_ source: String) -> AttributedString? {
        parse(source, depth: 0)
    }

    private static func parse(_ source: String, depth: Int) -> AttributedString? {
        guard let original = foundation(source) else { return nil }
        let syntax = syntaxRanges(in: source)
        let protected = protectedRanges(in: source, parsed: original, syntax: syntax)
        let marker = temporaryMarker(excluding: source + String(original.characters))
        let prepared = marker.map { prepare(source, protected: protected, marker: $0) } ?? source
        guard let parsed = prepared == source ? original : foundation(prepared) else { return nil }
        let labels = prepared == source ? syntax.labels : syntaxRanges(in: prepared).labels
        var result = AttributedString()
        for run in parsed.runs {
            var fragment = AttributedString(parsed[run.range])
            if depth < 8, let url = run.link, let position = run.markdownSourcePosition,
               let approximate = Range(position, in: prepared),
               let range = labels.first(where: { $0.lowerBound <= approximate.lowerBound && $0.upperBound >= approximate.upperBound }),
               let label = parse(String(prepared[range]), depth: depth + 1),
               label.characters.elementsEqual(fragment.characters) {
                fragment = label
                fragment.link = url
                if let intent = run.inlinePresentationIntent {
                    for labelRun in fragment.runs {
                        fragment[labelRun.range].inlinePresentationIntent = (labelRun.inlinePresentationIntent ?? []).union(intent)
                    }
                }
            }
            for fragmentRun in fragment.runs {
                var text = String(fragment[fragmentRun.range].characters)
                if let marker { text = text.replacingOccurrences(of: marker, with: "") }
                var clean = AttributedString(text, attributes: fragmentRun.attributes)
                // Temporary boundary characters make the parser's source offsets unsuitable for callers.
                clean.markdownSourcePosition = nil
                result.append(clean)
            }
        }
        return result
    }

    private static func foundation(_ source: String) -> AttributedString? {
        try? AttributedString(markdown: source, options: .init(
            interpretedSyntax: .inlineOnlyPreservingWhitespace, appliesSourcePositionAttributes: true
        ))
    }

    private static func temporaryMarker(excluding source: String) -> String? {
        let occupied = Set(source.unicodeScalars.map(\.value))
        for value in 0xE000...0xF8FF where !occupied.contains(UInt32(value)) {
            return Unicode.Scalar(value).map(String.init)
        }
        for value in 0xF0000...0xFFFFD where !occupied.contains(UInt32(value)) {
            return Unicode.Scalar(value).map(String.init)
        }
        return nil
    }

    private struct SourceSyntax {
        var protected: [Range<String.Index>] = []
        var labels: [Range<String.Index>] = []
    }

    private static func protectedRanges(in source: String, parsed: AttributedString, syntax: SourceSyntax) -> [Range<String.Index>] {
        var ranges = syntax.protected
        for run in parsed.runs {
            let range = run.markdownSourcePosition.flatMap { Range($0, in: source) }
            if run.inlinePresentationIntent?.contains(.code) == true {
                if let range { ranges.append(range) }
            }
            guard run.link != nil else { continue }
            if let range {
                if syntax.labels.contains(where: { $0.lowerBound <= range.lowerBound && $0.upperBound >= range.upperBound }) { continue }
                ranges.append(range)
            } else {
                // Foundation's automatic URL detection can produce linked runs without source positions.
                let literal = String(parsed[run.range].characters)
                var cursor = source.startIndex
                while !literal.isEmpty, let match = source.range(of: literal, options: .literal, range: cursor..<source.endIndex) {
                    ranges.append(match)
                    cursor = match.upperBound
                }
            }
        }
        return ranges
    }

    private static func syntaxRanges(in source: String) -> SourceSyntax {
        var syntax = SourceSyntax()
        var brackets: [String.Index] = []
        var index = source.startIndex
        while index < source.endIndex {
            guard !isEscaped(index, in: source) else {
                index = source.index(after: index)
                continue
            }
            if source[index] == "`" {
                if let end = codeSpanEnd(from: index, in: source) {
                    syntax.protected.append(index..<end)
                    index = end
                } else {
                    repeat { index = source.index(after: index) } while index < source.endIndex && source[index] == "`"
                }
                continue
            }
            if source[index] == "[" { brackets.append(index) }
            if source[index] == "]", let opening = brackets.popLast() {
                let next = source.index(after: index)
                if next < source.endIndex, source[next] == "(", let end = destinationEnd(from: next, in: source) {
                    syntax.labels.append(source.index(after: opening)..<index)
                    syntax.protected.append(next..<end)
                    index = end
                    continue
                }
            }
            if source[index] == "<", let closing = source[index...].firstIndex(of: ">") {
                let end = source.index(after: closing)
                syntax.protected.append(index..<end)
                index = end
                continue
            }
            index = source.index(after: index)
        }
        return syntax
    }

    private static func codeSpanEnd(from start: String.Index, in source: String) -> String.Index? {
        var index = start
        var openingCount = 0
        while index < source.endIndex, source[index] == "`" {
            openingCount += 1
            index = source.index(after: index)
        }
        while index < source.endIndex {
            guard source[index] == "`" else { index = source.index(after: index); continue }
            var count = 0
            while index < source.endIndex, source[index] == "`" {
                count += 1
                index = source.index(after: index)
            }
            if count == openingCount { return index }
        }
        return nil
    }

    private static func destinationEnd(from start: String.Index, in source: String) -> String.Index? {
        var depth = 0
        var quote: Character?
        var angle = false
        var index = start
        while index < source.endIndex {
            let character = source[index]
            defer { index = source.index(after: index) }
            guard !isEscaped(index, in: source) else { continue }
            if let current = quote {
                if character == current { quote = nil }
                continue
            }
            if angle {
                if character == ">" { angle = false }
                continue
            }
            if character == "<" { angle = true; continue }
            if character == "\"" || character == "'", index > start,
               source[source.index(before: index)].isWhitespace { quote = character; continue }
            if character == "(" { depth += 1 }
            if character == ")" {
                depth -= 1
                if depth == 0 { return source.index(after: index) }
            }
        }
        return nil
    }

    private static func prepare(_ source: String, protected: [Range<String.Index>], marker: String) -> String {
        let scalars = source.unicodeScalars
        var result = ""
        var index = scalars.startIndex
        while index < scalars.endIndex {
            guard scalars[index] == "*", !isEscaped(index, in: source), !protected.contains(where: { $0.contains(index) }) else {
                result.unicodeScalars.append(scalars[index])
                index = scalars.index(after: index)
                continue
            }
            let start = index
            repeat { index = scalars.index(after: index) } while index < scalars.endIndex && scalars[index] == "*"
            let before = precedingClass(before: start, in: source)
            let after = characterClass(index < scalars.endIndex ? scalars[index] : nil)
            let ordinaryOpen = !after.space && (!after.punctuation || before.space || before.punctuation)
            let ordinaryClose = !before.space && (!before.punctuation || after.space || after.punctuation)
            // https://github.com/tats-u/markdown-cjk-friendly/blob/main/implementers-tips.md
            let cjkOpen = !after.space && (!after.punctuation || before.space || before.punctuation || before.cjk || before.ivs || after.cjk)
            let cjkClose = !before.space && (!before.punctuation || after.space || after.punctuation || before.cjk || after.cjk)
            if cjkClose && !ordinaryClose { result += marker }
            result += String(source[start..<index])
            if cjkOpen && !ordinaryOpen { result += marker }
        }
        return result
    }

    private struct CharacterClass {
        var space = false
        var punctuation = false
        var cjk = false
        var ivs = false
    }

    private static func precedingClass(before index: String.Index, in source: String) -> CharacterClass {
        let scalars = source.unicodeScalars
        guard index > scalars.startIndex else { return characterClass(nil) }
        let previous = scalars.index(before: index)
        let scalar = scalars[previous]
        guard (0xFE00...0xFE0E).contains(scalar.value), previous > scalars.startIndex else { return characterClass(scalar) }
        let base = scalars[scalars.index(before: previous)]
        if scalar.value == 0xFE01, [0x2018, 0x2019, 0x201C, 0x201D].contains(base.value) {
            return CharacterClass(punctuation: true, cjk: true)
        }
        var result = characterClass(base)
        if result.space { return characterClass(scalar) }
        result.ivs = false
        return result
    }

    private static func characterClass(_ scalar: Unicode.Scalar?) -> CharacterClass {
        guard let scalar else { return CharacterClass(space: true) }
        var result = CharacterClass(space: scalar.properties.isWhitespace)
        switch scalar.properties.generalCategory {
        case .connectorPunctuation, .dashPunctuation, .openPunctuation, .closePunctuation,
             .initialPunctuation, .finalPunctuation, .otherPunctuation,
             .mathSymbol, .currencySymbol, .modifierSymbol, .otherSymbol:
            result.punctuation = true
        default: break
        }
        result.ivs = (0xE0100...0xE01EF).contains(scalar.value)
        let text = String(scalar)
        result.cjk = !scalar.properties.isEmojiPresentation && cjk.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
        return result
    }

    private static func isEscaped(_ index: String.Index, in source: String) -> Bool {
        let scalars = source.unicodeScalars
        var cursor = index
        var count = 0
        while cursor > scalars.startIndex {
            cursor = scalars.index(before: cursor)
            guard scalars[cursor] == "\\" else { break }
            count += 1
        }
        return count % 2 != 0
    }
}
