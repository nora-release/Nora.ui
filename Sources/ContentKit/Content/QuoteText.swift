import Foundation

/// Quotes are kept as the Markdown they came from but read as plain text.
public enum QuoteText {
    /// Where `text` stands in `source` when it appears there exactly once.
    /// A quote records this range and whoever shows the quote finds it again
    /// by it, so both match the same way: character for character, overlapping
    /// occurrences counted.
    public static func uniqueRange(of text: String, in source: String) -> NSRange? {
        let matches = occurrences(of: text, in: source as NSString)
        return matches.count == 1 ? matches[0] : nil
    }

    public static func occurrences(of text: String, in body: NSString, within search: NSRange? = nil) -> [NSRange] {
        guard !text.isEmpty else { return [] }
        let search = search ?? NSRange(location: 0, length: body.length)
        var cursor = search.location
        let end = NSMaxRange(search)
        var result: [NSRange] = []
        while cursor < end {
            let match = body.range(of: text, options: .literal, range: NSRange(location: cursor, length: end - cursor))
            guard match.location != NSNotFound else { break }
            result.append(match)
            cursor = match.location + 1
        }
        return result
    }

    /// The quote as the conversation showed it: Markdown markers removed and
    /// blocks run together on one line, shortened to `limit` characters.
    public static func preview(_ markdown: String, limit: Int = .max) -> String {
        var preview = ""
        if let parsed = try? AttributedString(markdown: markdown) {
            var block: PresentationIntent?
            for run in parsed.runs {
                if !preview.isEmpty, run.presentationIntent != block {
                    preview += " "
                }
                block = run.presentationIntent
                preview += String(parsed[run.range].characters)
            }
        } else {
            preview = markdown
        }
        preview = preview.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard preview.count > limit else { return preview }
        return String(preview.prefix(limit)).trimmingCharacters(in: .whitespaces) + "\u{2026}"
    }
}
