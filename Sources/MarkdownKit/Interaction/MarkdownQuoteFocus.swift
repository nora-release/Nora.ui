import AppKit
import ContentKit

public enum MarkdownQuoteFocusResult: Equatable, Sendable {
    case selected
    case messageFocused
    case pending
}

public enum MarkdownQuoteFocus {
    public enum Attempt {
        case selected(NSRect)
        case unmapped
        case notRendered
    }

    static func range(source: String, sourceRange: NSRange, rendered: String, expectedText: String? = nil, offsetsAreRendered: Bool = false) -> NSRange? {
        guard sourceRange.location >= 0, sourceRange.length > 0 else { return nil }
        if offsetsAreRendered {
            guard let expectedText, !expectedText.isEmpty,
                  let parsed = try? AttributedString(markdown: source) else { return nil }
            let available = String(parsed.characters) as NSString
            guard sourceRange.location <= available.length,
                  sourceRange.length <= available.length - sourceRange.location else { return nil }
            // Historical DOM offsets cannot disambiguate duplicate text after native layout adds separators.
            return uniqueRange(expectedText, in: rendered as NSString, search: NSRange(location: 0, length: (rendered as NSString).length))
        }
        let original = source as NSString
        guard sourceRange.location <= original.length,
              sourceRange.length <= original.length - sourceRange.location,
              isUTF16Boundary(sourceRange.location, in: original),
              isUTF16Boundary(NSMaxRange(sourceRange), in: original) else { return nil }
        let body = rendered as NSString
        var mapped: NSRange?
        if let parsed = try? AttributedString(markdown: source, options: .init(appliesSourcePositionAttributes: true)) {
            var cursor = 0
            for run in parsed.runs {
                let visible = String(parsed[run.range].characters)
                guard !visible.isEmpty, cursor <= body.length else { continue }
                let match = body.range(of: visible, options: .literal, range: NSRange(location: cursor, length: body.length - cursor))
                guard match.location != NSNotFound else { continue }
                cursor = NSMaxRange(match)
                guard let position = run.markdownSourcePosition, let indices = Range(position, in: source) else { continue }
                let origin = NSRange(indices, in: source)
                let intersection = NSIntersectionRange(origin, sourceRange)
                guard intersection.length > 0 else { continue }
                let selected: NSRange?
                if original.substring(with: origin).utf16.elementsEqual(visible.utf16) {
                    selected = NSRange(location: match.location + intersection.location - origin.location, length: intersection.length)
                } else if intersection == origin {
                    selected = match
                } else {
                    // The run reads shorter than it is written, as one with an escape or an entity does.
                    let text = readable(intersection, of: original)
                    let before = readable(NSRange(location: origin.location, length: intersection.location - origin.location), of: original)
                    let place = NSRange(location: match.location + before.utf16.count, length: text.utf16.count)
                    selected = NSMaxRange(place) <= NSMaxRange(match) && body.substring(with: place) == text ? place : uniqueRange(text, in: body, search: match)
                }
                if let selected { mapped = mapped.map { NSUnionRange($0, selected) } ?? selected }
            }
        }
        let expected = expectedText?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let expected, !expected.isEmpty else { return mapped }
        if let mapped, body.substring(with: mapped) == expected { return mapped }
        let matches = QuoteText.occurrences(of: expected, in: body)
        return matches.count == 1 ? matches[0] : nil
    }

    /// Part of a source as it reads once its Markdown is drawn.
    private static func readable(_ range: NSRange, of source: NSString) -> String {
        let written = source.substring(with: range)
        return MarkdownInlineParser.parse(written).map { String($0.characters) } ?? written
    }

    private static func isUTF16Boundary(_ offset: Int, in text: NSString) -> Bool {
        guard offset > 0, offset < text.length else { return true }
        return !(0xDC00...0xDFFF).contains(text.character(at: offset))
    }

    private static func uniqueRange(_ text: String, in body: NSString, search: NSRange) -> NSRange? {
        let matches = QuoteText.occurrences(of: text, in: body, within: search)
        return matches.count == 1 ? matches[0] : nil
    }
}
