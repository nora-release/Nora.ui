import Foundation

public struct RichContent: Identifiable, Equatable, Sendable {
    public enum HTMLPresentation: String, Sendable {
        case document, fragment
    }

    public enum Kind: String, Sendable {
        case mermaid, math, html, artifact
    }

    public var id: String
    public var kind: Kind
    public var source: String
    public var title: String?
    public var language: String?
    public var isInline: Bool
    public var htmlPresentation: HTMLPresentation

    public init(id: String, kind: Kind, source: String, title: String? = nil, language: String? = nil, isInline: Bool = false,
                htmlPresentation: HTMLPresentation = .document) {
        self.id = id
        self.kind = kind
        self.source = source
        self.title = title
        self.language = language
        self.isInline = isInline
        self.htmlPresentation = htmlPresentation
    }

    /// `singleDollarMath` reads `$x = y$` as inline math; without it only
    /// `$$…$$`, `\(…\)` and `\[…\]` are math and a lone `$` stays text.
    ///
    /// `math` and `diagrams` off leave formulas and Mermaid fences as they are written, and
    /// `tableMath` leaves the formulas in a table's cells in its text, for a renderer that draws
    /// them there, and `pages` shows a finished ```html fence as the page it is rather than its code.
    /// `isStreaming` keeps back an image still being written, which would show as its source.
    public static func parse(source: String, idPrefix: String, documentHTML: Bool = false,
                             singleDollarMath: Bool = true, math: Bool = true, diagrams: Bool = true,
                             pages: Bool = false, tableMath: Bool = false, isStreaming: Bool = false) -> [ContentBlock] {
        RichContentParser(source: source, idPrefix: idPrefix, documentHTML: documentHTML,
                                  singleDollarMath: singleDollarMath, math: math, diagrams: diagrams, pages: pages,
                                  tableMath: tableMath, isStreaming: isStreaming).parse()
    }
}

private struct RichContentParser {
    public let source: String
    public let idPrefix: String
    public let documentHTML: Bool
    let singleDollarMath: Bool
    let math: Bool
    let diagrams: Bool
    let pages: Bool
    let tableMath: Bool
    let isStreaming: Bool
    private static let chatHTML = try! NSRegularExpression(pattern: #"^<(lobeartifact|lobethinking|think|localfile|mention|use-skill|skill|tool|svg|details|table|div|iframe|img|audio|video|recording)\b([^>]*)>"#, options: .caseInsensitive)
    private static let documentHTMLBlocks = try! NSRegularExpression(pattern: #"^<(lobeartifact|lobethinking|think|localfile|mention|use-skill|skill|tool|svg|details|table|div|iframe|img|audio|video|recording|h[1-6]|p|blockquote|ul|ol|dl|figure|section|article|header|footer|main|nav|aside|pre|html|body|center|hr|br|picture)\b([^>]*)>"#, options: .caseInsensitive)

    private nonisolated(unsafe) static let linkOpening = /<a(\s[^>]*)>\s*/.ignoresCase()
    private nonisolated(unsafe) static let linkClosing = /\s*<\/a\s*>/.ignoresCase()

    public func parse() -> [ContentBlock] {
        var blocks: [ContentBlock] = []
        var pending = ""
        var index = source.startIndex
        var ordinal = 0
        var tableEnd = source.startIndex
        func flush() {
            guard !pending.isEmpty else { return }
            blocks.append(.markdown(pending))
            pending = ""
        }
        func append(_ content: RichContent) {
            flush()
            blocks.append(.rich(content))
            ordinal += 1
        }
        while index < source.endIndex {
            let remaining = source[index...]
            let isLineStart = index == source.startIndex || source[source.index(before: index)] == "\n"
            if isLineStart, let end = referenceDefinition(at: index) {
                pending += source[index..<end]
                index = end
                continue
            }
            if isLineStart, let fence = fencedBlock(at: index) {
                if diagrams, fence.language == "mermaid", fence.closed {
                    append(.init(id: "\(idPrefix)-rich-\(ordinal)", kind: .mermaid, source: fence.body))
                } else if pages, fence.language == "html", fence.closed {
                    append(.init(id: "\(idPrefix)-rich-\(ordinal)", kind: .html, source: fence.body, language: "html"))
                } else {
                    pending += source[index..<fence.end]
                }
                index = fence.end
                continue
            }
            if remaining.hasPrefix("`") {
                let count = remaining.prefix { $0 == "`" }.count
                let delimiter = String(repeating: "`", count: count)
                let start = source.index(index, offsetBy: count)
                if let closing = source.range(of: delimiter, range: start..<source.endIndex) {
                    pending += source[index..<closing.upperBound]
                    index = closing.upperBound
                    continue
                }
            }
            if let first = remaining.first, first == "!" || first == "[" || first == "<" {
                let reading = linkedPicture(at: index, ordinal: ordinal) ?? picture(at: index, ordinal: ordinal)
                if case let .picture(picture, end) = reading {
                    flush()
                    blocks.append(.attachment(picture))
                    ordinal += 1
                    index = end
                    continue
                }
                if isStreaming, case .unfinished = reading { break }
            }
            if remaining.hasPrefix("<"), let element = htmlElement(at: index) {
                let id = "\(idPrefix)-rich-\(ordinal)"
                if ["think", "lobethinking"].contains(element.tag) {
                    flush()
                    blocks.append(.reasoning(title: "Thinking", text: element.body))
                    ordinal += 1
                } else if element.tag == "localfile", let path = element.attributes["path"], !path.isEmpty {
                    flush()
                    let name = element.attributes["name"] ?? (path as NSString).lastPathComponent
                    let mime = element.attributes["isdirectory"] == "true" ? "inode/directory" : nil
                    blocks.append(.attachment(.init(id: id, name: name.isEmpty ? path : name, source: path, mimeType: mime, kind: .file, isInline: true)))
                    ordinal += 1
                } else if ["skill", "use-skill"].contains(element.tag) {
                    let label = element.attributes["label"] ?? element.attributes["display-name"] ?? element.attributes["name"] ?? element.body
                    let name = element.attributes["name"] ?? (element.body.isEmpty ? label : element.body)
                    if let tag = SkillTag(htmlLabel: label, htmlName: name, htmlSourceRepo: element.attributes["source-repo"]) {
                        pending += tag.markdown
                        if element.end < source.endIndex, !source[element.end].isWhitespace { pending += " " }
                    }
                } else if ["mention", "tool"].contains(element.tag) {
                    let label: String
                    if element.tag == "mention" {
                        label = element.attributes["id"] == "ALL_MEMBERS"
                            ? "All members"
                            : element.attributes["name"] ?? (element.body.isEmpty ? "unknown" : element.body)
                        pending += "@" + markdownLiteral(label)
                    } else {
                        label = element.attributes["label"] ?? element.attributes["display-name"] ?? element.attributes["name"] ?? element.body
                        pending += markdownLiteral(label)
                    }
                } else if ["audio", "video", "recording"].contains(element.tag), let url = element.attributes["src"] ?? mediaSource(in: element.body), !url.isEmpty {
                    flush()
                    let kind: MediaAttachment.Kind = element.tag == "video" ? .video : .audio
                    blocks.append(.attachment(.init(id: id, name: element.attributes["alt"] ?? element.attributes["title"] ?? URL(string: url)?.lastPathComponent ?? element.tag, source: url, mimeType: element.attributes["type"], kind: kind, isInline: true)))
                    ordinal += 1
                } else {
                    let isArtifact = element.tag == "lobeartifact"
                    append(.init(id: id, kind: isArtifact ? .artifact : .html, source: isArtifact ? element.body : String(source[index..<element.end]), title: element.attributes["title"] ?? element.attributes["identifier"], language: element.attributes["language"] ?? element.attributes["type"]))
                }
                index = element.end
                continue
            }
            if isLineStart, index >= tableEnd, tableMath, let end = table(at: index) { tableEnd = end }
            if math, index >= tableEnd, let math = mathExpression(at: index) {
                append(.init(id: "\(idPrefix)-rich-\(ordinal)", kind: .math, source: math.body, isInline: math.inline))
                index = math.end
                continue
            }
            if remaining.hasPrefix("\\"), source.index(after: index) < source.endIndex {
                let end = source.index(index, offsetBy: 2)
                pending += source[index..<end]
                index = end
                continue
            }
            pending.append(source[index])
            index = source.index(after: index)
        }
        flush()
        return blocks
    }

    private enum PictureReading {
        case picture(MediaAttachment, end: String.Index)
        /// Everything to the end of the source could begin a picture.
        case unfinished
    }

    /// The picture that starts here, as `![title](address)` or an `<img>`.
    private func picture(at index: String.Index, ordinal: Int) -> PictureReading? {
        if source[index...].hasPrefix("![") {
            switch MarkdownImage.read(source, at: index) {
            case let .image(image):
                let name = image.title.isEmpty ? URL(string: image.address)?.lastPathComponent ?? "Image" : image.title
                return .picture(.init(id: "\(idPrefix)-image-\(ordinal)", name: name, source: image.address, kind: .image, isInline: true), end: image.end)
            case .unfinished: return .unfinished
            case .none: return nil
            }
        }
        guard source[index...].prefix(4).lowercased() == "<img", let element = htmlElement(at: index), element.tag == "img",
              let address = element.attributes["src"]?.decodingHTMLEntities, !address.isEmpty else { return nil }
        let name = (element.attributes["alt"] ?? element.attributes["title"])?.decodingHTMLEntities ?? URL(string: address)?.lastPathComponent ?? element.tag
        return .picture(.init(id: "\(idPrefix)-rich-\(ordinal)", name: name, source: address, mimeType: element.attributes["type"], kind: .image, isInline: true,
                              size: MediaSize(width: element.attributes["width"], height: element.attributes["height"])), end: element.end)
    }

    /// The picture that is all of the link that starts here, as `[![title](address)](link)` or an `<a>`.
    private func linkedPicture(at index: String.Index, ordinal: Int) -> PictureReading? {
        let remaining = source[index...]
        if remaining.hasPrefix("[!") || remaining.hasPrefix("[<") {
            let reading = picture(at: source.index(after: index), ordinal: ordinal)
            guard case .picture(var picture, let end)? = reading else { return reading }
            switch MarkdownImage.readLink(source, at: end) {
            case let .link(address, end):
                picture.link = address
                return .picture(picture, end: end)
            case .unfinished: return .unfinished
            case .none: return nil
            }
        }
        guard remaining.hasPrefix("<a") || remaining.hasPrefix("<A"), let opening = remaining.prefixMatch(of: Self.linkOpening),
              let address = tagAttributes(String(opening.output.1))["href"]?.decodingHTMLEntities, !address.isEmpty,
              case .picture(var picture, let end)? = picture(at: opening.range.upperBound, ordinal: ordinal),
              let closing = source[end...].prefixMatch(of: Self.linkClosing) else { return nil }
        picture.link = address
        return .picture(picture, end: closing.range.upperBound)
    }

    /// Where the table that starts on this line ends, when one does.
    private func table(at start: String.Index) -> String.Index? {
        func line(at start: String.Index) -> Substring { source[start...].prefix { $0 != "\n" } }
        let header = line(at: start)
        guard header.contains("|"), header.endIndex < source.endIndex else { return nil }
        let divider = line(at: source.index(after: header.endIndex))
        guard divider.contains("-"), divider.contains("|"), divider.allSatisfy({ "|-: \t".contains($0) }) else { return nil }
        var end = divider.endIndex
        while end < source.endIndex {
            let row = line(at: source.index(after: end))
            guard row.contains("|") else { break }
            end = row.endIndex
        }
        return end
    }

    private func referenceDefinition(at start: String.Index) -> String.Index? {
        let end = source[start...].firstIndex(of: "\n") ?? source.endIndex
        let line = String(source[start..<end])
        guard line.range(of: #"^ {0,3}\[(?:\\.|[^\[\]\\])+\]:"#, options: .regularExpression) != nil else { return nil }
        var cursor = end < source.endIndex ? source.index(after: end) : end
        while cursor < source.endIndex {
            let lineEnd = source[cursor...].firstIndex(of: "\n") ?? source.endIndex
            let continuation = source[cursor..<lineEnd]
            guard continuation.trimmingCharacters(in: .whitespaces).isEmpty || continuation.hasPrefix("    ") || continuation.hasPrefix("\t") else { break }
            cursor = lineEnd < source.endIndex ? source.index(after: lineEnd) : lineEnd
        }
        return cursor
    }

    private func fencedBlock(at index: String.Index) -> (language: String, body: String, end: String.Index, closed: Bool)? {
        let lineEnd = source[index...].firstIndex(of: "\n") ?? source.endIndex
        let opening = String(source[index..<lineEnd])
        guard let expression = try? NSRegularExpression(pattern: #"^ {0,3}(`{3,}|~{3,})\s*([^\s]*)[^\n]*$"#),
              let match = expression.firstMatch(in: opening, range: NSRange(opening.startIndex..., in: opening)),
              let markerRange = Range(match.range(at: 1), in: opening),
              let languageRange = Range(match.range(at: 2), in: opening)
        else { return nil }
        let marker = String(opening[markerRange])
        let language = opening[languageRange].lowercased()
        guard lineEnd < source.endIndex else { return (language, "", source.endIndex, false) }
        let bodyStart = source.index(after: lineEnd)
        var cursor = bodyStart
        while cursor < source.endIndex {
            let end = source[cursor...].firstIndex(of: "\n") ?? source.endIndex
            let line = source[cursor..<end].trimmingCharacters(in: .whitespaces)
            if line.count >= marker.count, line.allSatisfy({ $0 == marker.first }) {
                return (language, String(source[bodyStart..<cursor]).trimmingCharacters(in: .newlines), end < source.endIndex ? source.index(after: end) : end, true)
            }
            cursor = end < source.endIndex ? source.index(after: end) : end
        }
        return (language, String(source[bodyStart...]), source.endIndex, false)
    }

    private func mathExpression(at index: String.Index) -> (body: String, end: String.Index, inline: Bool)? {
        let remaining = source[index...]
        let opening: String
        let closing: String
        let inline: Bool
        if remaining.hasPrefix("\\[") { opening = "\\["; closing = "\\]"; inline = false }
        else if remaining.hasPrefix("\\(") { opening = "\\("; closing = "\\)"; inline = true }
        else if remaining.hasPrefix("$$") { opening = "$$"; closing = "$$"; inline = false }
        else if singleDollarMath, remaining.hasPrefix("$") { opening = "$"; closing = "$"; inline = true }
        else { return nil }
        let start = source.index(index, offsetBy: opening.count)
        var cursor = start
        while cursor < source.endIndex {
            if source[cursor...].hasPrefix(closing) {
                let body = String(source[start..<cursor])
                guard !body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
                if opening == "$" {
                    // `$ x $` may be prices, unless it is written in TeX.
                    let isPadded = body.first?.isWhitespace != false || body.last?.isWhitespace != false
                    guard !isPadded || body.range(of: #"\\[A-Za-z]+"#, options: .regularExpression) != nil,
                          !body.contains("\n"),
                          body.range(of: #"[A-Za-z\\^_{}=+*/]"#, options: .regularExpression) != nil
                    else { return nil }
                }
                return (body, source.index(cursor, offsetBy: closing.count), inline)
            }
            if source[cursor] == "\\", source.index(after: cursor) < source.endIndex {
                cursor = source.index(cursor, offsetBy: 2)
            } else {
                cursor = source.index(after: cursor)
            }
        }
        return nil
    }

    private func htmlElement(at index: String.Index) -> (tag: String, attributes: [String: String], body: String, end: String.Index)? {
        let remainder = String(source[index...])
        let expression = documentHTML ? Self.documentHTMLBlocks : Self.chatHTML
        guard let match = expression.firstMatch(in: remainder, range: NSRange(remainder.startIndex..., in: remainder)),
              let tagRange = Range(match.range(at: 1), in: remainder),
              let attributesRange = Range(match.range(at: 2), in: remainder),
              let openingRange = Range(match.range, in: remainder)
        else { return nil }
        let tag = remainder[tagRange].lowercased()
        let bodyStart = openingRange.upperBound
        let attributes = tagAttributes(String(remainder[attributesRange]))
        if tag == "img" || documentHTML && ["hr", "br"].contains(tag) || remainder[openingRange].hasSuffix("/>") {
            return (tag, attributes, "", source.index(index, offsetBy: remainder[..<bodyStart].count))
        }
        guard let tagPattern = try? NSRegularExpression(pattern: "</?\(tag)\\b[^>]*>", options: .caseInsensitive) else { return nil }
        var depth = 1
        var closingRange: Range<String.Index>?
        for tagMatch in tagPattern.matches(in: remainder, range: NSRange(bodyStart..<remainder.endIndex, in: remainder)) {
            guard let range = Range(tagMatch.range, in: remainder) else { continue }
            let tagText = remainder[range]
            if tagText.hasPrefix("</") { depth -= 1 }
            else if !tagText.hasSuffix("/>") { depth += 1 }
            if depth == 0 { closingRange = range; break }
        }
        guard let end = closingRange else {
            if ["think", "lobethinking"].contains(tag) {
                return (tag, attributes, String(remainder[bodyStart...]), source.endIndex)
            }
            return nil
        }
        return (tag, attributes, String(remainder[bodyStart..<end.lowerBound]), source.index(index, offsetBy: remainder[..<end.upperBound].count))
    }

    private func tagAttributes(_ text: String) -> [String: String] {
        guard let expression = try? NSRegularExpression(pattern: #"([\w:-]+)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+))"#) else { return [:] }
        var attributes: [String: String] = [:]
        for match in expression.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let key = Range(match.range(at: 1), in: text),
                  let valueIndex = (2...4).first(where: { match.range(at: $0).location != NSNotFound }),
                  let value = Range(match.range(at: valueIndex), in: text)
            else { continue }
            attributes[text[key].lowercased()] = String(text[value])
        }
        return attributes
    }

    private func mediaSource(in body: String) -> String? {
        guard let expression = try? NSRegularExpression(pattern: #"<source\b([^>]*)>"#, options: .caseInsensitive),
              let match = expression.firstMatch(in: body, range: NSRange(body.startIndex..., in: body)),
              let attributes = Range(match.range(at: 1), in: body)
        else { return nil }
        return tagAttributes(String(body[attributes]))["src"]
    }

    private func markdownLiteral(_ text: String) -> String {
        var value = text.replacingOccurrences(of: "\\", with: "\\\\")
        for marker in ["[", "]", "*", "_", "`", "<", ">"] {
            value = value.replacingOccurrences(of: marker, with: "\\" + marker)
        }
        return value
    }
}
