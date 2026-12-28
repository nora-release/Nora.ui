import AppKit
import CoreText

@MainActor
public final class MarkdownEmbeddedCode: NSObject {
    static let snippetHeight: CGFloat = 38
    static let snippetLeadingPadding: CGFloat = 12
    static let snippetCopyAreaWidth: CGFloat = 40
    private static let horizontalPadding = MarkdownTextLayoutManager.codeHorizontalPadding * 2
    private static let verticalPadding = MarkdownTextLayoutManager.codeTopPadding + MarkdownTextLayoutManager.codeBottomPadding

    public let block: MarkdownCodeBlock
    public let content: NSAttributedString
    public let indent: CGFloat
    public let trailingInset: CGFloat
    let maximumHeight: CGFloat?
    private lazy var naturalWidth = naturalSize.width
    /// Lines of code never wrap, so their height is the same at every width.
    private lazy var naturalHeight = naturalSize.height
    private lazy var naturalSize = measureNaturalSize()
    /// A reply that streams in makes its code blocks again with each piece; the same code has the same size.
    private static let naturalSizes = {
        let sizes = NSCache<NSAttributedString, NSValue>()
        sizes.countLimit = 512
        sizes.totalCostLimit = 4_000_000
        return sizes
    }()

    public init(block: MarkdownCodeBlock, content: NSAttributedString, indent: CGFloat, trailingInset: CGFloat, maximumHeight: CGFloat? = nil) {
        self.block = block
        self.indent = indent
        self.trailingInset = trailingInset
        self.maximumHeight = maximumHeight.flatMap { $0.isFinite && $0 > 0 ? max(64, $0) : nil }
        let text = NSMutableAttributedString(attributedString: content)
        let all = NSRange(location: 0, length: text.length)
        for key in [NSAttributedString.Key.markdownCodeBlock, .markdownEmbeddedCode, .markdownCodeNaturalWidth, .markdownBlockIndent,
                    .markdownQuote, .markdownQuoteDepth, .markdownQuoteOrigins, .markdownBlockSpacing, .markdownCodeMaximumHeight] {
            text.removeAttribute(key, range: all)
        }
        if text.length > 0 {
            let font = text.attribute(.font, at: 0, effectiveRange: nil) as? NSFont ?? MarkdownFont.code(ofSize: 11.9)
            let sourceParagraph = text.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle
            let logicalFontSize = (text.attribute(.markdownBodyFontSize, at: 0, effectiveRange: nil) as? CGFloat ?? 14) * 0.85
            let declaredLineHeight = sourceParagraph?.minimumLineHeight ?? 0
            let paragraph = NSMutableParagraphStyle()
            paragraph.minimumLineHeight = declaredLineHeight > 0 ? declaredLineHeight : logicalFontSize * 1.6
            paragraph.maximumLineHeight = paragraph.minimumLineHeight
            paragraph.paragraphSpacing = 4
            paragraph.lineBreakMode = .byClipping
            paragraph.tabStops = []
            paragraph.defaultTabInterval = (" " as NSString).size(withAttributes: [.font: font]).width * 8
            text.addAttributes([.paragraphStyle: paragraph, .markdownCodeBody: true, .ligature: 0, .kern: 0], range: all)
            let last = (text.string as NSString).paragraphRange(for: NSRange(location: text.length - 1, length: 0))
            let finalParagraph = paragraph.mutableCopy() as! NSMutableParagraphStyle
            finalParagraph.paragraphSpacing = 0
            text.addAttribute(.paragraphStyle, value: finalParagraph, range: last)
            if MarkdownDiffLines.isDiff(block.language) { MarkdownDiffLines.mark(text) }
        }
        self.content = text
    }

    public static func minimumCardWidth(for block: MarkdownCodeBlock) -> CGFloat {
        if block.isSnippet { return snippetLeadingPadding + snippetCopyAreaWidth }
        return MarkdownCodeHeaderView.minimumWidth(title: block.headerTitle, hasIcon: block.headerIcon != nil)
    }

    public var naturalCardWidth: CGFloat {
        if block.isSnippet { return naturalWidth + Self.snippetLeadingPadding + Self.snippetCopyAreaWidth }
        return max(Self.minimumCardWidth(for: block), naturalWidth + Self.horizontalPadding)
    }

    var snippetTextHeight: CGFloat {
        (content.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?.minimumLineHeight ?? 0
    }

    func preferredCardWidth(availableWidth: CGFloat) -> CGFloat {
        block.isSnippet ? min(max(1, availableWidth), naturalCardWidth) : max(1, availableWidth)
    }

    func measurement(viewportWidth: CGFloat) -> NSSize {
        if block.isSnippet {
            return NSSize(width: max(viewportWidth, naturalWidth + Self.snippetLeadingPadding), height: Self.snippetHeight)
        }
        let width = max(Self.horizontalPadding + 1, max(viewportWidth, naturalWidth + Self.horizontalPadding))
        return NSSize(width: width, height: naturalHeight + Self.verticalPadding)
    }

    private func measureNaturalSize() -> NSSize {
        let key = content.copy() as! NSAttributedString
        if let known = Self.naturalSizes.object(forKey: key) { return known.sizeValue }
        let width = measureNaturalWidth()
        let size = NSSize(width: width, height: measureNaturalHeight(width: width))
        Self.naturalSizes.setObject(NSValue(size: size), forKey: key, cost: key.length)
        return size
    }

    private func measureNaturalHeight(width: CGFloat) -> CGFloat {
        let storage = NSTextStorage(attributedString: content)
        let manager = MarkdownTextLayoutManager()
        let container = NSTextContainer(containerSize: NSSize(width: max(1, width), height: .greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        manager.addTextContainer(container)
        storage.addLayoutManager(manager)
        manager.ensureLayout(for: container)
        var height = manager.usedRect(for: container).maxY
        if manager.extraLineFragmentTextContainer === container {
            height = min(height, manager.extraLineFragmentUsedRect.minY)
        }
        return max(0, height)
    }

    private func measureNaturalWidth() -> CGFloat {
        let string = content.string
        var width: CGFloat = 0
        string.enumerateSubstrings(in: string.startIndex ..< string.endIndex, options: [.byLines, .substringNotRequired]) { _, range, _, _ in
            let characters = NSRange(range, in: string)
            guard characters.length > 0 else { return }
            let line = CTLineCreateWithAttributedString(self.content.attributedSubstring(from: characters) as CFAttributedString)
            width = max(width, CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil)))
        }
        return width
    }
}

extension NSAttributedString.Key {
    public static let markdownEmbeddedCode = NSAttributedString.Key("MarkdownEmbeddedCode")
    public static let markdownCodeNaturalWidth = NSAttributedString.Key("MarkdownCodeNaturalWidth")
    static let markdownCodeBody = NSAttributedString.Key("MarkdownCodeBody")
    public static let markdownCodeMaximumHeight = NSAttributedString.Key("MarkdownCodeMaximumHeight")
}
