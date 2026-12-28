import AppKit
import CoreText

@MainActor
public final class MarkdownEmbeddedTable: NSObject {
    public let metadata: MarkdownTableMetadata
    public let content: NSAttributedString
    public let indent: CGFloat
    public let trailingInset: CGFloat
    private var measurements: [CGFloat: NSSize] = [:]
    private lazy var naturalColumnWidths = measureNaturalColumnWidths()
    private var naturalWidth: CGFloat { naturalColumnWidths.reduce(0, +) }

    public init(metadata: MarkdownTableMetadata, content: NSAttributedString, indent: CGFloat, trailingInset: CGFloat) {
        self.metadata = metadata
        self.content = content
        self.indent = indent
        self.trailingInset = trailingInset
    }

    public func measurement(viewportWidth: CGFloat) -> NSSize {
        let width = max(1, max(CGFloat(metadata.table.numberOfColumns) * 120, min(viewportWidth, naturalWidth)))
        if let cached = measurements[width] { return cached }
        let storage = NSTextStorage(attributedString: makeLayoutContent(viewportWidth: width))
        let manager = MarkdownTextLayoutManager()
        let container = NSTextContainer(containerSize: NSSize(width: width, height: .greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        manager.addTextContainer(container)
        storage.addLayoutManager(manager)
        manager.ensureLayout(for: container)
        var height = manager.usedRect(for: container).maxY
        if manager.extraLineFragmentTextContainer === container {
            height = min(height, manager.extraLineFragmentUsedRect.minY)
        }
        let size = NSSize(width: width, height: max(0, height))
        if measurements.count >= 4 { measurements.removeAll(keepingCapacity: true) }
        measurements[width] = size
        return size
    }

    private func measureNaturalColumnWidths() -> [CGFloat] {
        var cells: [ObjectIdentifier: (NSTextTableBlock, NSMutableAttributedString)] = [:]
        content.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: content.length)) { value, range, _ in
            guard let paragraph = value as? NSParagraphStyle,
                  let block = paragraph.textBlocks.compactMap({ $0 as? NSTextTableBlock }).last,
                  block.table === metadata.table else { return }
            let id = ObjectIdentifier(block)
            if let cell = cells[id] {
                cell.1.append(content.attributedSubstring(from: range))
            } else {
                cells[id] = (block, NSMutableAttributedString(attributedString: content.attributedSubstring(from: range)))
            }
        }
        var columns = Array(repeating: CGFloat(120), count: max(1, metadata.table.numberOfColumns))
        for (block, text) in cells.values {
            guard columns.indices.contains(block.startingColumn) else { continue }
            let horizontalInsets = [NSRectEdge.minX, .maxX].reduce(CGFloat.zero) { width, edge in
                width + block.width(for: .padding, edge: edge) + block.width(for: .border, edge: edge)
            }
            let width = Self.singleLineWidth(of: text) + horizontalInsets
            columns[block.startingColumn] = max(columns[block.startingColumn], width / CGFloat(max(1, block.columnSpan)))
        }
        return columns
    }

    private static func singleLineWidth(of text: NSAttributedString) -> CGFloat {
        let string = text.string
        var width: CGFloat = 0
        string.enumerateSubstrings(in: string.startIndex ..< string.endIndex, options: [.byLines, .substringNotRequired]) { _, range, _, _ in
            let characters = NSRange(range, in: string)
            guard characters.length > 0 else { return }
            let line = text.attributedSubstring(from: characters)
            let paragraph = line.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle
            let startsParagraph = (string as NSString).paragraphRange(for: NSRange(location: characters.location, length: 0)).location == characters.location
            let indent = max(0, startsParagraph ? (paragraph?.firstLineHeadIndent ?? 0) : (paragraph?.headIndent ?? 0))
            let shapedLine = CTLineCreateWithAttributedString(line as CFAttributedString)
            width = max(width, CGFloat(CTLineGetTypographicBounds(shapedLine, nil, nil, nil)) + indent)
        }
        return width
    }

    func columnWidths(viewportWidth: CGFloat) -> [CGFloat] {
        let available = max(CGFloat(naturalColumnWidths.count) * 120, min(viewportWidth, naturalWidth))
        let minimum = CGFloat(naturalColumnWidths.count) * 120
        let extra = max(0, available - minimum)
        let naturalExtra = naturalWidth - minimum
        guard naturalExtra > 0 else { return naturalColumnWidths }
        return naturalColumnWidths.map { 120 + ($0 - 120) * extra / naturalExtra }
    }

    func makeLayoutContent(viewportWidth: CGFloat? = nil) -> NSAttributedString {
        let result = NSMutableAttributedString(attributedString: content)
        let columns = columnWidths(viewportWidth: viewportWidth ?? naturalWidth)
        var tables: [ObjectIdentifier: NSTextTable] = [:]
        var blocks: [ObjectIdentifier: NSTextTableBlock] = [:]
        content.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: content.length)) { value, range, _ in
            guard let original = value as? NSParagraphStyle, !original.textBlocks.isEmpty,
                  let paragraph = original.mutableCopy() as? NSMutableParagraphStyle else { return }
            paragraph.textBlocks = original.textBlocks.map { originalBlock in
                guard let block = originalBlock as? NSTextTableBlock else { return originalBlock.copy() as! NSTextBlock }
                let blockID = ObjectIdentifier(block)
                if let copy = blocks[blockID] { return copy }
                let tableID = ObjectIdentifier(block.table)
                let table: NSTextTable
                if let copy = tables[tableID] {
                    table = copy
                } else {
                    table = NSTextTable()
                    table.numberOfColumns = block.table.numberOfColumns
                    table.layoutAlgorithm = block.table.layoutAlgorithm
                    table.collapsesBorders = block.table.collapsesBorders
                    table.hidesEmptyCells = block.table.hidesEmptyCells
                    Self.copyPresentation(from: block.table, to: table)
                    if block.table === metadata.table {
                        table.setContentWidth(columns.reduce(0, +), type: .absolute)
                    }
                    tables[tableID] = table
                }
                let copy = block is MarkdownTableBlock
                    ? MarkdownTableBlock(table: table, startingRow: block.startingRow, rowSpan: block.rowSpan,
                                                 startingColumn: block.startingColumn, columnSpan: block.columnSpan)
                    : NSTextTableBlock(table: table, startingRow: block.startingRow, rowSpan: block.rowSpan,
                                       startingColumn: block.startingColumn, columnSpan: block.columnSpan)
                Self.copyPresentation(from: block, to: copy)
                if block.table === metadata.table, columns.indices.contains(block.startingColumn) {
                    let end = min(columns.count, block.startingColumn + block.columnSpan)
                    let width = columns[block.startingColumn ..< end].reduce(0, +)
                    let insets = [NSRectEdge.minX, .maxX].reduce(CGFloat.zero) { amount, edge in
                        amount + block.width(for: .padding, edge: edge) + block.width(for: .border, edge: edge)
                    }
                    copy.setContentWidth(max(1, width - insets), type: .absolute)
                }
                blocks[blockID] = copy
                return copy
            }
            result.addAttribute(.paragraphStyle, value: paragraph, range: range)
        }
        return result
    }

    private static func copyPresentation(from original: NSTextBlock, to copy: NSTextBlock) {
        for dimension: NSTextBlock.Dimension in [.width, .minimumWidth, .maximumWidth, .height, .minimumHeight, .maximumHeight] {
            copy.setValue(original.value(for: dimension), type: original.valueType(for: dimension), for: dimension)
        }
        for edge: NSRectEdge in [.minX, .maxX, .minY, .maxY] {
            for layer: NSTextBlock.Layer in [.padding, .border, .margin] {
                copy.setWidth(original.width(for: layer, edge: edge), type: original.widthValueType(for: layer, edge: edge), for: layer, edge: edge)
            }
            copy.setBorderColor(original.borderColor(for: edge), for: edge)
        }
        copy.backgroundColor = original.backgroundColor
        copy.verticalAlignment = original.verticalAlignment
    }
}

@MainActor
public enum MarkdownTableProjection {
    public static func project(_ body: NSAttributedString) -> NSAttributedString {
        guard body.length > 0 else { return body }
        let result = NSMutableAttributedString(attributedString: body)
        body.enumerateAttribute(.markdownTable, in: NSRange(location: 0, length: body.length)) { value, range, _ in
            guard let metadata = value as? MarkdownTableMetadata,
                  body.attribute(.markdownEmbeddedTable, at: range.location, effectiveRange: nil) == nil,
                  metadata.nativeContent.length == range.length,
                  metadata.nativeContent.string == body.attributedSubstring(from: range).string
            else { return }
            let content = NSMutableAttributedString(attributedString: metadata.nativeContent)
            let contentRange = NSRange(location: 0, length: content.length)
            for attribute in [NSAttributedString.Key.markdownTable, .markdownEmbeddedTable, .markdownQuote, .markdownQuoteDepth, .markdownQuoteOrigins, .markdownBlockIndent] {
                content.removeAttribute(attribute, range: contentRange)
            }
            var ordinaryTextRanges: [NSRange] = []
            content.enumerateAttributes(in: contentRange) { attributes, range, _ in
                guard attributes[.markdownInlineCode] == nil,
                      let kern = attributes[.kern] as? NSNumber, kern.doubleValue == 0 else { return }
                ordinaryTextRanges.append(range)
            }
            // A zero kern disables font kerning; table cells inherit CSS font-kerning: normal.
            for range in ordinaryTextRanges { content.removeAttribute(.kern, range: range) }
            let indent = max(0, (body.attribute(.markdownBlockIndent, at: range.location, effectiveRange: nil) as? CGFloat) ?? 0)
            let depth = (body.attribute(.markdownQuoteDepth, at: range.location, effectiveRange: nil) as? Int) ?? 0
            let font = body.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont
            let fontSize = (body.attribute(.markdownBodyFontSize, at: range.location, effectiveRange: nil) as? CGFloat) ?? font?.pointSize ?? 14
            let embedded = MarkdownEmbeddedTable(metadata: metadata, content: content, indent: indent, trailingInset: CGFloat(depth) * fontSize)
            let paragraph = NSMutableParagraphStyle()
            paragraph.firstLineHeadIndent = indent
            paragraph.headIndent = indent
            paragraph.tailIndent = -embedded.trailingInset
            paragraph.minimumLineHeight = 0
            paragraph.maximumLineHeight = 0
            paragraph.lineSpacing = 0
            paragraph.paragraphSpacing = 0
            paragraph.paragraphSpacingBefore = 0
            paragraph.lineBreakMode = .byCharWrapping
            result.addAttributes([
                .markdownEmbeddedTable: embedded,
                .paragraphStyle: paragraph,
            ], range: range)
            MarkdownBlockProjection.applyMargins(from: body, range: range, to: result)
        }
        return result
    }
}

@MainActor
enum MarkdownBlockProjection {
    static func applyMargins(from source: NSAttributedString, range: NSRange, to result: NSMutableAttributedString) {
        guard range.length > 0 else { return }
        let firstStyle = source.attribute(.paragraphStyle, at: range.location, effectiveRange: nil) as? NSParagraphStyle
        let lastStyle = source.attribute(.paragraphStyle, at: NSMaxRange(range) - 1, effectiveRange: nil) as? NSParagraphStyle
        let before = firstStyle?.paragraphSpacingBefore ?? 0
        let after = lastStyle?.paragraphSpacing ?? 0
        // TextKit ignores spacing before its first paragraph, and paragraphs
        // suppressed by an embedded viewport cannot carry the block's trailing
        // margin. Reserve both once in the block's first layout fragment.
        result.addAttribute(.markdownEmbeddedBlockMargins, value: MarkdownEmbeddedBlockMargins(before: before, after: after), range: range)
        result.enumerateAttribute(.paragraphStyle, in: range) { value, paragraphRange, _ in
            guard let paragraph = (value as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle else { return }
            paragraph.paragraphSpacingBefore = 0
            paragraph.paragraphSpacing = 0
            result.addAttribute(.paragraphStyle, value: paragraph, range: paragraphRange)
        }
    }
}

final class MarkdownEmbeddedBlockMargins: NSObject {
    let before: CGFloat
    let after: CGFloat
    init(before: CGFloat, after: CGFloat) { self.before = before; self.after = after }
}

extension NSAttributedString.Key {
    public static let markdownEmbeddedTable = NSAttributedString.Key("MarkdownEmbeddedTable")
    static let markdownEmbeddedBlockMargins = NSAttributedString.Key("MarkdownEmbeddedBlockMargins")
}
