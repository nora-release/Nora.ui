import AppKit
import ThemeKit

extension NSAttributedString.Key {
    static let markdownFootnoteAnchor = NSAttributedString.Key("MarkdownFootnoteAnchor")
}

@MainActor
final class MarkdownFootnotes {
    private struct Reference {
        let link: URL
        let anchor: URL
        let number: Int
    }

    private static let definition = try! NSRegularExpression(pattern: #"^ {0,3}\[\^((?:\\.|[^\[\]\\])+)\]:[ \t]*(.*)$"#)
    private static let citation = try! NSRegularExpression(pattern: #"\[\^((?:\\.|[^\[\]\\])+)\]"#)
    private static let fence = try! NSRegularExpression(pattern: #"^ {0,3}(`{3,}|~{3,})(.*)$"#)
    private let namespace = UUID().uuidString.lowercased()
    private let definitions: [String: String]
    private var orderedLabels: [String] = []
    private var references: [String: [Reference]] = [:]
    private var referenceLinks: [URL: Reference] = [:]
    let markdown: String
    var isEmpty: Bool { definitions.isEmpty }

    init(markdown: String = "") {
        let lines = markdown.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        guard MarkdownReferences.mayDefine(in: markdown) else {
            definitions = [:]
            self.markdown = lines.joined(separator: "\n")
            return
        }
        let literalLines = Self.codeLines(in: lines.joined(separator: "\n"))
        var visible: [String] = []
        var definitions: [String: String] = [:]
        var openFence: (character: Character, count: Int)?
        var index = 0
        while index < lines.count {
            let line = lines[index]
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
            guard openFence == nil, !literalLines.contains(index + 1),
                  let match = Self.definition.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
                  let labelRange = Range(match.range(at: 1), in: line),
                  let contentRange = Range(match.range(at: 2), in: line) else {
                visible.append(line)
                index += 1
                continue
            }
            let label = Self.normalizedLabel(String(line[labelRange]))
            guard !label.isEmpty else { visible.append(line); index += 1; continue }
            var content = [String(line[contentRange])]
            index += 1
            while index < lines.count {
                let continuation = lines[index]
                if MarkdownBlocks.indentation(of: continuation) >= 4 {
                    content.append(MarkdownBlocks.droppingIndent(4, from: continuation))
                    index += 1
                    continue
                }
                guard continuation.trimmingCharacters(in: .whitespaces).isEmpty else { break }
                var next = index + 1
                while next < lines.count, lines[next].trimmingCharacters(in: .whitespaces).isEmpty { next += 1 }
                guard next < lines.count, MarkdownBlocks.indentation(of: lines[next]) >= 4 else { break }
                content.append(contentsOf: repeatElement("", count: next - index))
                index = next
            }
            if definitions[label] == nil { definitions[label] = content.joined(separator: "\n") }
        }
        self.definitions = definitions
        self.markdown = visible.joined(separator: "\n")
    }

    func resolve(in text: String) -> String {
        guard !definitions.isEmpty, text.contains("[^") else { return text }
        let literals = Self.literalRanges(in: text)
        let matches = Self.citation.matches(in: text, range: NSRange(text.startIndex..., in: text))
        var result = ""
        var cursor = text.startIndex
        for match in matches {
            guard let range = Range(match.range, in: text), let labelRange = Range(match.range(at: 1), in: text),
                  !Self.isEscaped(range.lowerBound, in: text),
                  !literals.contains(where: { $0.overlaps(range) }) else { continue }
            if range.lowerBound > text.startIndex {
                let previous = text.index(before: range.lowerBound)
                if text[previous] == "!", !Self.isEscaped(previous, in: text) { continue }
            }
            if range.upperBound < text.endIndex {
                if text[range.upperBound] == "(" { continue }
                if text[range.upperBound] == "[", !text[range.upperBound...].hasPrefix("[^") { continue }
            }
            let label = Self.normalizedLabel(String(text[labelRange]))
            guard definitions[label] != nil else { continue }
            if references[label] == nil { orderedLabels.append(label); references[label] = [] }
            let number = orderedLabels.firstIndex(of: label)! + 1
            let occurrence = references[label]!.count + 1
            let note = anchor(path: "note/\(number)")
            let link = URL(string: note.absoluteString + "?reference=\(occurrence)")!
            let reference = Reference(link: link, anchor: anchor(path: "reference/\(number)/\(occurrence)"), number: number)
            references[label]!.append(reference)
            referenceLinks[link] = reference
            result.append(contentsOf: text[cursor..<range.lowerBound])
            result.append("[\(number)](<\(link.absoluteString)>)")
            cursor = range.upperBound
        }
        result.append(contentsOf: text[cursor...])
        return result
    }

    func attributes(for link: URL, font: NSFont) -> [NSAttributedString.Key: Any] {
        guard let reference = referenceLinks[link] else { return [:] }
        return [
            .font: NSFont.appMonospaced(ofSize: 10, weight: .regular),
            .foregroundColor: MarkdownStyle.secondaryText,
            .baselineOffset: font.pointSize * 0.34,
            .markdownFootnoteCitation: MarkdownFootnoteCitation(),
            .markdownFootnoteAnchor: reference.anchor.absoluteString,
            .toolTip: "Footnote \(reference.number)",
        ]
    }

    func append(to result: NSMutableAttributedString, attributes: [NSAttributedString.Key: Any], render: (String) -> NSAttributedString) {
        guard !orderedLabels.isEmpty else { return }
        // Each definition is rendered once, so references in notes can form cycles safely.
        let font = attributes[.font] as? NSFont ?? MarkdownFont.body(ofSize: 14)
        let footerSize = font.pointSize * 5 / 6
        let footerFont = MarkdownFont.body(drawnAt: footerSize)
        var bodies: [NSAttributedString] = []
        var index = 0
        while index < orderedLabels.count {
            let label = orderedLabels[index]
            bodies.append(render(definitions[label]!))
            index += 1
        }
        if result.length > 0, !result.string.hasSuffix("\n") { result.append(NSAttributedString(string: "\n", attributes: attributes)) }
        for (index, body) in bodies.enumerated() {
            let label = orderedLabels[index]
            var cardAttributes = attributes
            let style = (attributes[.paragraphStyle] as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle ?? NSMutableParagraphStyle()
            style.minimumLineHeight = footerSize * 1.6 + 2
            style.lineSpacing = footerSize * 0.5
            style.paragraphSpacingBefore = footerSize
            style.paragraphSpacing = 0
            cardAttributes[.font] = footerFont
            cardAttributes[.markdownLineFont] = footerFont
            cardAttributes[.foregroundColor] = MarkdownStyle.descriptionText
            cardAttributes[.paragraphStyle] = style
            let card = NSMutableAttributedString(string: "\(index + 1) ", attributes: cardAttributes)
            card.append(body)
            let numberRange = NSRange(location: 0, length: String(index + 1).utf16.count)
            let contentRange = NSRange(location: 0, length: card.length)
            var fonts: [(NSRange, NSFont)] = []
            var ordinary: [NSRange] = []
            var inlineCodeSizes: [(NSRange, CGFloat)] = []
            card.enumerateAttributes(in: NSRange(location: numberRange.length + 1, length: body.length)) { values, range, _ in
                if values[.markdownFootnoteCitation] == nil, let face = values[.font] as? NSFont { fonts.append((range, face)) }
                if let size = values[.markdownInlineCodeFontSize] as? CGFloat { inlineCodeSizes.append((range, size)) }
                if values[.link] == nil { ordinary.append(range) }
            }
            for (range, face) in fonts {
                if let smaller = NSFont(descriptor: face.fontDescriptor, size: face.pointSize * 5 / 6) {
                    card.addAttribute(.font, value: smaller, range: range)
                }
            }
            for (range, size) in inlineCodeSizes { card.addAttribute(.markdownInlineCodeFontSize, value: size * 5 / 6, range: range) }
            card.addAttributes([.foregroundColor: MarkdownStyle.descriptionText, .underlineStyle: 0,
                                .paragraphStyle: style, .markdownBodyFontSize: footerSize,
                                .markdownLineFont: footerFont], range: contentRange)
            card.addAttributes([.font: MarkdownFont.code(drawnAt: footerSize), .markdownFootnoteNumber: true], range: numberRange)
            let spaceWidth = (" " as NSString).size(withAttributes: [.font: footerFont]).width
            card.addAttribute(.kern, value: footerSize * 1.32 - spaceWidth,
                              range: NSRange(location: NSMaxRange(numberRange) - 1, length: 1))
            if let reference = references[label]?.first {
                let backlinkAttributes: [NSAttributedString.Key: Any] = [
                    .link: reference.anchor,
                    .toolTip: "Back to reference 1",
                ]
                card.addAttributes(backlinkAttributes, range: NSRange(location: 0, length: numberRange.length + 1))
                for range in ordinary { card.addAttributes(backlinkAttributes, range: range) }
            }
            let metadata = MarkdownFootnoteCard(numberLength: numberRange.length, fontSize: footerSize)
            card.addAttribute(.markdownFootnoteCard, value: metadata, range: contentRange)
            let start = result.length
            result.append(card)
            if card.length > 0 {
                result.addAttribute(.markdownFootnoteAnchor, value: anchor(path: "note/\(index + 1)").absoluteString,
                                    range: NSRange(location: start, length: 1))
            }
            if index < bodies.count - 1 {
                let gap = (" " as NSString).size(withAttributes: [.font: footerFont]).width
                var gapAttributes = cardAttributes
                gapAttributes[.kern] = footerSize * 0.5 - gap
                result.append(NSAttributedString(string: " ", attributes: gapAttributes))
            }
        }
    }

    private func anchor(path: String) -> URL {
        URL(string: "markdown-footnote://\(namespace)/\(path)")!
    }

    private static func normalizedLabel(_ label: String) -> String {
        label.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ").lowercased()
    }

    private static func codeLines(in text: String) -> Set<Int> {
        guard text.contains("[^"), let parsed = try? AttributedString(markdown: text, options: .init(appliesSourcePositionAttributes: true)) else { return [] }
        let ranges = parsed.runs.compactMap { run -> NSRange? in
            guard run.inlinePresentationIntent?.contains(.code) == true, let position = run.markdownSourcePosition,
                  let range = Range(position, in: text) else { return nil }
            return NSRange(range, in: text)
        }
        var lines: Set<Int> = []
        var offset = 0
        for (index, line) in text.components(separatedBy: "\n").enumerated() {
            let opening = offset + line.prefix(while: { $0 == " " }).utf16.count
            if ranges.contains(where: { NSLocationInRange(opening, $0) }) { lines.insert(index + 1) }
            offset += line.utf16.count + 1
        }
        return lines
    }

    private static func literalRanges(in text: String) -> [Range<String.Index>] {
        var ranges: [Range<String.Index>] = []
        if let parsed = try? AttributedString(markdown: text, options: .init(
            interpretedSyntax: .inlineOnlyPreservingWhitespace, appliesSourcePositionAttributes: true
        )) {
            for run in parsed.runs {
                guard run.inlinePresentationIntent?.contains(.code) == true || run.link != nil,
                      let position = run.markdownSourcePosition else {
                    if run.link != nil {
                        let display = String(parsed[run.range].characters)
                        guard !display.isEmpty else { continue }
                        var start = text.startIndex
                        while start < text.endIndex, let range = text.range(of: display, options: .literal, range: start..<text.endIndex) {
                            ranges.append(range)
                            start = range.upperBound
                        }
                    }
                    continue
                }
                if let range = Range(position, in: text) { ranges.append(range) }
            }
        }
        // Source positions for link runs cover labels; also protect the destinations.
        var cursor = text.startIndex
        while cursor < text.endIndex {
            guard text[cursor] == "]", !isEscaped(cursor, in: text) else { cursor = text.index(after: cursor); continue }
            let opening = text.index(after: cursor)
            guard opening < text.endIndex, text[opening] == "(" else { cursor = opening; continue }
            var end = text.index(after: opening)
            var depth = 1
            while end < text.endIndex {
                if !isEscaped(end, in: text) {
                    if text[end] == "(" { depth += 1 }
                    if text[end] == ")" { depth -= 1 }
                }
                end = text.index(after: end)
                if depth == 0 { break }
            }
            ranges.append(opening..<end)
            cursor = end
        }
        return ranges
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
