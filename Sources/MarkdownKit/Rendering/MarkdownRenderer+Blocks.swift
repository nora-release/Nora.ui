import AppKit
import ContentKit

public extension MarkdownRenderer {
    /// Renders the Markdown among `blocks` as one document, a fragment for each Markdown block and
    /// the footnotes they share: a reference in one may be defined in another, and text that goes
    /// on after a formula is still the same paragraph. A `nil` is something else shown among them,
    /// which parts the text around it.
    func document(from blocks: [ContentBlock?]) -> (fragments: [NSAttributedString], footnotes: NSAttributedString) {
        var sources: [String] = []
        var separators: [String] = []
        var separator = ""
        var leadingSource = ""
        for block in blocks {
            switch block {
            case let .markdown(markdown):
                if sources.isEmpty { leadingSource = separator }
                else { separators.append(separator.isEmpty ? "\n\n" : separator) }
                sources.append(markdown)
                separator = ""
            case let .rich(content):
                separator += content.isInline ? "$" + content.source + "$" : "\n\n"
            case let .attachment(attachment):
                separator += attachment.isInline ? "![image](<" + attachment.source + ">)" : "\n\n"
            default:
                separator += "\n\n"
            }
        }
        return document(from: sources, separators: separators, leadingSource: leadingSource)
    }

    /// The text of a document of Markdown, formulas, diagrams, pages and media, ready for a
    /// ``MarkdownBodyView``.
    /// - Parameters:
    ///   - sizes: How large each formula, diagram, page and medium turned out, by its id.
    ///   - collapsedCodeBlocks: The code blocks folded to their header, by their order.
    func body(from blocks: [ContentBlock], sizes: [String: MarkdownEmbedSize] = [:], collapsedCodeBlocks: Set<Int> = [],
              showsFootnotes: Bool = true) -> NSAttributedString {
        let document = document(from: blocks)
        let result = NSMutableAttributedString()
        var fragments = document.fragments.makeIterator()
        var followsInline = false
        for block in blocks {
            switch block {
            case .markdown:
                guard let fragment = fragments.next(), fragment.length > 0 else { continue }
                if result.length > 0, !followsInline { result.append(NSAttributedString(string: "\n\n", attributes: [.font: NSFont.app(ofSize: 14)])) }
                result.append(fragment)
                followsInline = false
            case let .rich(content):
                result.appendEmbed(content, size: sizes[content.id])
                followsInline = content.isInline
            case let .attachment(attachment):
                result.appendEmbed(attachment, size: sizes[attachment.id])
                followsInline = false
            default:
                continue
            }
        }
        if showsFootnotes { result.append(document.footnotes) }
        MarkdownCodeProjection.apply(to: result, collapsedCodeBlocks: collapsedCodeBlocks)
        return MarkdownTableProjection.project(result)
    }
}

/// How large a view in a body turned out, and how far it reaches below the line it stands on.
public struct MarkdownEmbedSize: Equatable {
    public var size: NSSize
    public var baselineOffset: CGFloat?

    public init(size: NSSize, baselineOffset: CGFloat? = nil) {
        self.size = size
        self.baselineOffset = baselineOffset
    }

    func isClose(to other: Self) -> Bool {
        abs(size.width - other.size.width) < 0.5 && abs(size.height - other.size.height) < 0.5 && baselineOffset == other.baselineOffset
    }
}

@MainActor
public extension NSMutableAttributedString {
    /// Keeps a place for a formula, diagram or page: in the line when it is inline, else on its own.
    func appendEmbed(_ content: RichContent, size: MarkdownEmbedSize?) {
        if !content.isInline { startBlock() }
        let attachment = MarkdownRichAttachment(content: content, size: size?.size, baselineOffset: size?.baselineOffset)
        append(attachment, for: .markdownRichContent)
    }

    /// Keeps a place for an image, sound, film or file, on a line of its own.
    func appendEmbed(_ attachment: MediaAttachment, size: MarkdownEmbedSize?) {
        startBlock()
        append(MarkdownInlineMediaAttachment(attachment: attachment, size: size?.size), for: .markdownInlineMedia)
    }

    private func startBlock() {
        guard length > 0, !string.hasSuffix("\n") else { return }
        append(NSAttributedString(string: "\n\n"))
    }

    private func append(_ attachment: NSTextAttachment, for key: NSAttributedString.Key) {
        let marker = NSMutableAttributedString(attachment: attachment)
        marker.addAttribute(key, value: attachment, range: NSRange(location: 0, length: marker.length))
        append(marker)
    }
}
