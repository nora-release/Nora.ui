import AppKit

struct MarkdownTaskMarker: Hashable, Sendable {
    let checked: Bool
    let indent: CGFloat
}

struct MarkdownContext {
    var indent: CGFloat = 0
    var quoteDepth = 0
    var quoteOrigins: [CGFloat] = []
    var listDepth = 0
    /// Inside an alert, whose text is as strong as the document's and whose bar is its colour.
    var alert: MarkdownAlert?
    /// The bars of the alerts around the text, by where they stand.
    var quoteBars: [CGFloat: MarkdownQuoteBar] = [:]
}

enum MarkdownBlocks {
    struct ListItem {
        let indent: Int
        let contentIndent: Int
        let marker: String
        let number: Int?
        let text: String

        var kind: String {
            number == nil ? marker : String(marker.suffix(1))
        }
    }

    static func indentation(of line: String, startingColumn: Int = 0) -> Int {
        var columns = startingColumn
        for character in line {
            if character == " " {
                columns += 1
            } else if character == "\t" {
                columns += 4 - columns % 4
            } else {
                break
            }
        }
        return columns - startingColumn
    }

    static func droppingIndent(_ columns: Int, from line: String, startingColumn: Int = 0) -> String {
        var removed = 0
        var index = line.startIndex
        while index < line.endIndex, removed < columns {
            let character = line[index]
            guard character == " " || character == "\t" else { break }
            removed += character == "\t" ? 4 - (startingColumn + removed) % 4 : 1
            index = line.index(after: index)
        }
        return String(repeating: " ", count: max(0, removed - columns)) + line[index...]
    }

    static func listItem(in line: String) -> ListItem? {
        let indent = indentation(of: line)
        guard indent <= 3 else { return nil }
        let content = droppingIndent(indent, from: line)
        let expression = #"^([-+*]|[0-9]{1,9}[.)])([ \t]+)(.*)$"#
        guard let range = content.range(of: expression, options: .regularExpression) else { return nil }
        let match = String(content[range])
        let marker = String(match.prefix { $0 != " " && $0 != "\t" })
        let remainder = String(match.dropFirst(marker.count))
        let padding = indentation(of: remainder, startingColumn: indent + marker.count)
        let contentPadding = padding > 4 ? 1 : padding
        let text = droppingIndent(contentPadding, from: remainder, startingColumn: indent + marker.count)
        let number = Int(marker.dropLast())
        return ListItem(
            indent: indent,
            contentIndent: indent + marker.count + contentPadding,
            marker: marker,
            number: number,
            text: text
        )
    }

    static func task(in text: String) -> (checked: Bool, text: String)? {
        guard text.hasPrefix("[ ]") || text.hasPrefix("[x]") || text.hasPrefix("[X]") else { return nil }
        let remainder = text.dropFirst(3)
        guard let first = remainder.first, first == " " || first == "\t" else { return nil }
        return (text.hasPrefix("[x]") || text.hasPrefix("[X]"), String(remainder.dropFirst()))
    }

    static func isThematicBreak(_ line: String) -> Bool {
        guard indentation(of: line) <= 3 else { return false }
        let characters = line.filter { $0 != " " && $0 != "\t" }
        guard characters.count >= 3, let marker = characters.first, "-*_".contains(marker) else { return false }
        return characters.allSatisfy { $0 == marker }
    }

    static func setextLevel(_ line: String) -> Int? {
        guard indentation(of: line) <= 3 else { return nil }
        let text = line.trimmingCharacters(in: .whitespaces)
        guard let first = text.first, first == "=" || first == "-", text.allSatisfy({ $0 == first }) else { return nil }
        return first == "=" ? 1 : 2
    }
}

extension NSAttributedString.Key {
    static let markdownTaskMarker = NSAttributedString.Key("MarkdownTaskMarker")
    static let markdownThematicBreak = NSAttributedString.Key("MarkdownThematicBreak")
    public static let markdownQuoteDepth = NSAttributedString.Key("MarkdownQuoteDepth")
    static let markdownQuoteOrigins = NSAttributedString.Key("MarkdownQuoteOrigins")
    static let markdownQuoteBars = NSAttributedString.Key("MarkdownQuoteBars")
    public static let markdownBlockIndent = NSAttributedString.Key("MarkdownBlockIndent")
    /// A quiet passage with a rule beside it, such as a tool's detail or a quoted prompt.
    public static let markdownDetail = NSAttributedString.Key("MarkdownDetail")
    /// Text of the model's reasoning, whose code and tables take its colour.
    public static let markdownReasoning = NSAttributedString.Key("MarkdownReasoning")
}
