import AppKit

@MainActor
public final class MarkdownTableMetadata: NSObject {
    let table: NSTextTable
    let source: String
    let nativeContent: NSAttributedString

    init(table: NSTextTable, source: String, nativeContent: NSAttributedString) {
        self.table = table
        self.source = source
        self.nativeContent = NSAttributedString(attributedString: nativeContent)
    }
}

@MainActor
enum MarkdownTable {
    static func startsTable(lines: [String], start: Int) -> Bool {
        header(in: lines, start: start) != nil
    }

    static func render(
        lines: [String],
        start: Int,
        font: NSFont,
        lineHeight: CGFloat = MarkdownTypography.chat.lineHeight,
        formulas: Bool = false,
        inline: (String, NSFont) -> NSAttributedString
    ) -> (text: NSAttributedString, nextIndex: Int)? {
        guard let header = header(in: lines, start: start, formulas: formulas) else { return nil }

        var rows = [header.cells]
        var nextIndex = start + 2
        while nextIndex < lines.count,
              !startsOtherBlock(lines[nextIndex]),
              let next = row(in: lines[nextIndex], formulas: formulas), next.hasDelimiter
        {
            let cells = Array(next.cells.prefix(header.cells.count))
            rows.append(cells + Array(repeating: "", count: header.cells.count - cells.count))
            nextIndex += 1
        }

        let table = NSTextTable()
        table.numberOfColumns = header.cells.count
        table.layoutAlgorithm = .fixed
        table.collapsesBorders = false
        table.hidesEmptyCells = false
        table.setContentWidth(100, type: .percentage)
        let result = NSMutableAttributedString(string: "")

        for (rowIndex, cells) in rows.enumerated() {
            for (columnIndex, value) in cells.enumerated() {
                let block = MarkdownTableBlock(
                    table: table,
                    startingRow: rowIndex,
                    rowSpan: 1,
                    startingColumn: columnIndex,
                    columnSpan: 1
                )
                block.setContentWidth(100 / CGFloat(table.numberOfColumns), type: .percentage)
                block.setWidth(font.pointSize * 0.75, type: .absolute, for: .padding, edge: .minY)
                block.setWidth(font.pointSize * 0.75, type: .absolute, for: .padding, edge: .maxY)
                block.setWidth(font.pointSize, type: .absolute, for: .padding, edge: .minX)
                block.setWidth(font.pointSize + (rowIndex == 0 && columnIndex == table.numberOfColumns - 1 ? 32 : 0), type: .absolute, for: .padding, edge: .maxX)
                block.setWidth(0, type: .absolute, for: .border)
                block.setBorderColor(MarkdownStyle.tableBorder)
                block.verticalAlignment = .top
                block.backgroundColor = rowIndex == 0 ? MarkdownStyle.tableHeader : nil

                let cellFont = rowIndex == 0 ? MarkdownFont.body(drawnAt: font.pointSize, weight: .semibold) : font
                let cell = NSMutableAttributedString(attributedString: inline(value, cellFont))
                cell.append(NSAttributedString(string: "\n", attributes: [
                    .font: cellFont,
                    .foregroundColor: MarkdownStyle.text,
                ]))
                let paragraph = NSMutableParagraphStyle()
                paragraph.alignment = header.alignments[columnIndex]
                paragraph.minimumLineHeight = font.pointSize * lineHeight
                paragraph.lineBreakMode = .byWordWrapping
                paragraph.textBlocks = [block]
                cell.addAttribute(.paragraphStyle, value: paragraph, range: NSRange(location: 0, length: cell.length))
            MarkdownInlineCodeLayout.apply(to: cell)
            MarkdownFootnoteLayout.apply(to: cell)
                result.append(cell)
            }
        }

        let metadata = MarkdownTableMetadata(table: table, source: lines[start ..< nextIndex].joined(separator: "\n"), nativeContent: result)
        result.addAttribute(.markdownTable, value: metadata, range: NSRange(location: 0, length: result.length))
        return (result, nextIndex)
    }

    private struct Row {
        let cells: [String]
        let hasDelimiter: Bool
    }

    private static func header(in lines: [String], start: Int, formulas: Bool = false) -> (cells: [String], alignments: [NSTextAlignment])? {
        guard start >= 0, start < lines.count - 1 else { return nil }
        // While a divider is still being written, `--` may go on to be anything.
        let isComplete = start + 2 < lines.count || lines[start + 1].trimmingCharacters(in: .whitespaces).hasSuffix("|")
        guard
              !startsOtherBlock(lines[start]),
              let header = row(in: lines[start], formulas: formulas), header.hasDelimiter,
              let divider = row(in: lines[start + 1]),
              header.cells.count == divider.cells.count,
              let alignments = alignments(for: divider.cells, isComplete: isComplete)
        else { return nil }
        return (header.cells, alignments)
    }

    /// - Parameter formulas: A `|` inside `$…$` is the formula's.
    private static func row(in source: String, formulas: Bool = false) -> Row? {
        let source = source.trimmingCharacters(in: .whitespaces)
        guard !source.isEmpty else { return nil }
        var cells: [String] = []
        var cell = ""
        var index = source.startIndex
        while index < source.endIndex {
            let character = source[index]
            let next = source.index(after: index)
            if character == "\\", next < source.endIndex {
                cell.append(contentsOf: source[index ... next])
                index = source.index(after: next)
                continue
            }
            if character == "`" {
                let end = endOfBackticks(in: source, from: index)
                if let closingEnd = endOfCodeSpan(in: source, after: end, count: source.distance(from: index, to: end)) {
                    cell.append(contentsOf: source[index ..< closingEnd].replacingOccurrences(of: "\\|", with: "|"))
                    index = closingEnd
                    continue
                }
                cell.append(contentsOf: source[index ..< end])
                index = end
                continue
            }
            if formulas, character == "$", let end = MarkdownCellFormulas.end(in: source, from: index) {
                cell.append(contentsOf: source[index ..< end])
                index = end
                continue
            }
            if character == "|" {
                cells.append(cell)
                cell = ""
            } else {
                cell.append(character)
            }
            index = next
        }
        let hasDelimiter = !cells.isEmpty
        cells.append(cell)
        if hasDelimiter, cells.first == "" {
            cells.removeFirst()
        }
        if hasDelimiter, cells.last == "" {
            cells.removeLast()
        }
        if cells.isEmpty {
            cells = [""]
        }
        return Row(cells: cells.map { $0.trimmingCharacters(in: .whitespaces) }, hasDelimiter: hasDelimiter)
    }

    private static func endOfBackticks(in text: String, from start: String.Index) -> String.Index {
        var index = start
        while index < text.endIndex, text[index] == "`" {
            index = text.index(after: index)
        }
        return index
    }

    private static func endOfCodeSpan(in text: String, after start: String.Index, count: Int) -> String.Index? {
        var index = start
        while index < text.endIndex {
            guard text[index] == "`" else {
                index = text.index(after: index)
                continue
            }
            let end = endOfBackticks(in: text, from: index)
            if text.distance(from: index, to: end) == count {
                return end
            }
            index = end
        }
        return nil
    }

    private static func alignments(for cells: [String], isComplete: Bool) -> [NSTextAlignment]? {
        var result: [NSTextAlignment] = []
        for cell in cells {
            var divider = cell[...]
            let startsColon = divider.first == ":"
            let endsColon = divider.last == ":"
            if startsColon { divider.removeFirst() }
            if endsColon, !divider.isEmpty { divider.removeLast() }
            guard divider.count >= (isComplete ? 1 : 3), divider.allSatisfy({ $0 == "-" }) else { return nil }
            result.append(startsColon && endsColon ? .center : endsColon ? .right : .left)
        }
        return result
    }

    private static func startsOtherBlock(_ line: String) -> Bool {
        let text = line.trimmingCharacters(in: .whitespaces)
        if line.hasPrefix("    ") || line.hasPrefix("\t") { return true }
        if text.hasPrefix("```") || text.hasPrefix("~~~") || text.hasPrefix(">") { return true }
        return text.range(of: "^(#{1,6}[ \\t]|[-+*][ \\t]|[0-9]{1,9}[.)][ \\t])", options: .regularExpression) != nil
    }
}

final class MarkdownTableBlock: NSTextTableBlock {
    override func rectForLayout(at startingPoint: NSPoint, in rect: NSRect, textContainer: NSTextContainer, characterRange charRange: NSRange) -> NSRect {
        var content = super.rectForLayout(at: startingPoint, in: rect, textContainer: textContainer, characterRange: charRange)
        let left = ceil(width(for: .padding, edge: .minX)) - width(for: .padding, edge: .minX)
        let right = ceil(width(for: .padding, edge: .maxX)) - width(for: .padding, edge: .maxX)
        let top = ceil(width(for: .padding, edge: .minY)) - width(for: .padding, edge: .minY)
        let bottom = ceil(width(for: .padding, edge: .maxY)) - width(for: .padding, edge: .maxY)
        content.origin.x -= left
        content.origin.y -= top
        content.size.width += left + right
        content.size.height += top + bottom
        if valueType(for: .width) == .absolute {
            // NSTextTable also truncates fractional content widths (and can
            // remove a point while apportioning columns). A naturally sized
            // cell must retain its complete shaped line rather than wrap its
            // final character into a new row.
            content.size.width = value(for: .width)
        }
        return content
    }

    override func boundsRect(forContentRect contentRect: NSRect, in rect: NSRect, textContainer: NSTextContainer, characterRange charRange: NSRange) -> NSRect {
        // NSTextTable rounds fractional padding up, making a 10.5pt inset 11pt
        // and adding a point to every row. Keep the CSS insets unrounded, and
        // keep the table's own bounds otherwise: they stretch the cell to its row.
        let bounds = super.boundsRect(forContentRect: contentRect, in: rect, textContainer: textContainer, characterRange: charRange)
        let rounding = { (edge: NSRectEdge) in ceil(self.width(for: .padding, edge: edge)) - self.width(for: .padding, edge: edge) }
        let left = rounding(.minX), right = rounding(.maxX), top = rounding(.minY), bottom = rounding(.maxY)
        return NSRect(x: bounds.minX + left, y: bounds.minY + top,
                      width: bounds.width - left - right, height: bounds.height - top - bottom)
    }

    override func drawBackground(withFrame frameRect: NSRect, in controlView: NSView?, characterRange charRange: NSRange, layoutManager: NSLayoutManager) {
        super.drawBackground(withFrame: frameRect, in: controlView, characterRange: charRange, layoutManager: layoutManager)
        let color = MainActor.assumeIsolated { MarkdownStyle.tableBorder }
        color.setStroke()
        let path = NSBezierPath()
        path.move(to: NSPoint(x: frameRect.minX, y: frameRect.maxY + 0.5))
        path.line(to: NSPoint(x: frameRect.maxX, y: frameRect.maxY + 0.5))
        path.lineWidth = 1
        path.stroke()
    }
}

extension NSAttributedString.Key {
    static let markdownTable = NSAttributedString.Key("MarkdownTable")
}
