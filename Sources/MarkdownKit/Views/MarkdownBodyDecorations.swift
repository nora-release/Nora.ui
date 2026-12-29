import AppKit
import CoreText
import Litext
import ThemeKit

@MainActor
final class MarkdownBodyLineRenderer: TextLabel.LineRenderer {
    private enum Shape {
        case pill(NSRect, NSColor, CGFloat, Bool)
        case footnote(NSRect, CGFloat, CGFloat)
        case rule(NSRect, NSColor)
        case task(NSRect, Bool)
        case separator(NSRect)
    }

    private weak var measuredLayout: TextLabel.Layout?
    private var measuredSize: NSSize = .zero
    private var shapes: [Int: [Shape]] = [:]

    func invalidate() {
        measuredLayout = nil
        shapes.removeAll(keepingCapacity: true)
    }

    override func drawBackground(of line: CTLine, at index: Int, in context: CGContext, layout: TextLabel.Layout) {
        if measuredLayout !== layout || measuredSize != layout.containerSize { measure(layout) }
        guard let shapes = shapes[index] else { return }
        let origin = context.textPosition
        context.saveGState()
        defer { context.restoreGState() }
        for shape in shapes {
            switch shape {
            case let .pill(local, color, radius, hasBorder):
                let rect = local.offsetBy(dx: origin.x, dy: origin.y)
                context.setFillColor(color.cgColor)
                let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
                context.addPath(path)
                context.fillPath()
                if hasBorder {
                    context.setStrokeColor(MarkdownStyle.inlineCodeBorder.cgColor)
                    context.setLineWidth(1)
                    context.addPath(path)
                    context.strokePath()
                }
            case let .footnote(local, radius, numberWidth):
                let rect = local.offsetBy(dx: origin.x, dy: origin.y)
                let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
                context.setFillColor(MarkdownStyle.surface.cgColor)
                context.addPath(path)
                context.fillPath()
                if numberWidth > 0 {
                    context.saveGState()
                    context.addPath(path)
                    context.clip()
                    context.setFillColor(MarkdownStyle.controlBackground.cgColor)
                    context.fill(NSRect(x: rect.minX, y: rect.minY, width: min(rect.width, numberWidth), height: rect.height))
                    context.restoreGState()
                }
                context.setStrokeColor(MarkdownStyle.border.cgColor)
                context.setLineWidth(1)
                context.addPath(path)
                context.strokePath()
            case let .rule(local, color):
                context.setFillColor(color.cgColor)
                context.fill(local.offsetBy(dx: origin.x, dy: origin.y))
            case let .task(local, checked):
                drawTask(local.offsetBy(dx: origin.x, dy: origin.y), checked: checked, in: context)
            case let .separator(local):
                let rect = local.offsetBy(dx: origin.x, dy: origin.y)
                context.setStrokeColor(MarkdownStyle.detailRule.cgColor)
                context.setLineWidth(1)
                context.setLineDash(phase: 0, lengths: [2, 3])
                context.move(to: NSPoint(x: rect.minX, y: rect.midY))
                context.addLine(to: NSPoint(x: rect.maxX, y: rect.midY))
                context.strokePath()
                context.setLineDash(phase: 0, lengths: [])
            }
        }
    }

    private func measure(_ layout: TextLabel.Layout) {
        measuredLayout = layout
        measuredSize = layout.containerSize
        shapes.removeAll(keepingCapacity: true)
        let text = layout.attributedString
        guard text.length > 0 else { return }
        let lines = layout.layoutLines
        let all = NSRange(location: 0, length: text.length)
        for key in [NSAttributedString.Key.markdownInlineCode, .markdownSkillTag, .markdownFootnoteCitation, .markdownFootnoteCard] {
            text.enumerateAttribute(key, in: all) { value, range, _ in
                guard let value else { return }
                var lineIndex = firstLineIndex(touching: range, in: lines)
                while lineIndex < lines.count, lines[lineIndex].stringRange.location < NSMaxRange(range) {
                    let line = lines[lineIndex]
                    lineIndex += 1
                    let intersection = NSIntersectionRange(line.stringRange, range)
                    guard intersection.length > 0 else { continue }
                    let isPadded = key == .markdownInlineCode || key == .markdownFootnoteCard
                    let rects = isPadded ? layout.glyphRects(for: intersection, on: line) : layout.rects(for: intersection)
                    for rect in rects {
                        let local = rect.offsetBy(dx: -line.baselineOrigin.x, dy: -line.baselineOrigin.y)
                        let first = intersection.location == range.location
                        let last = NSMaxRange(intersection) == NSMaxRange(range)
                        if key == .markdownInlineCode, let color = value as? NSColor {
                            let font = text.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont
                            let size = text.attribute(.markdownInlineCodeFontSize, at: range.location, effectiveRange: nil) as? CGFloat ?? font?.pointSize ?? 12.25
                            let metrics = MarkdownInlineCodeMetrics(pointSize: size)
                            let background = metrics.backgroundRect(for: rect, containerWidth: layout.containerSize.width,
                                                                    isFirstFragment: first, isLastFragment: last)
                                .offsetBy(dx: -line.baselineOrigin.x, dy: -line.baselineOrigin.y)
                            shapes[line.index, default: []].append(.pill(background, color, metrics.cornerRadius, true))
                        } else if key == .markdownSkillTag {
                            shapes[line.index, default: []].append(.pill(local.insetBy(dx: -3, dy: -2), MarkdownStyle.controlBackground, 5, false))
                        } else if let card = value as? MarkdownFootnoteCard {
                            let padding = card.fontSize * 0.66
                            let left = max(0.5, rect.minX - (first ? padding : 0))
                            let right = min(layout.containerSize.width - 0.5, rect.maxX + (last ? 0 : padding))
                            let background = NSRect(x: left, y: rect.midY - card.fontSize * 0.8 - 1,
                                                    width: max(0, right - left), height: card.fontSize * 1.6 + 2)
                                .offsetBy(dx: -line.baselineOrigin.x, dy: -line.baselineOrigin.y)
                            let font = text.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont ?? MarkdownFont.code(drawnAt: card.fontSize)
                            let number = (text.string as NSString).substring(with: NSRange(location: range.location, length: card.numberLength))
                            let numberWidth = first ? (number as NSString).size(withAttributes: [.font: font]).width + card.fontSize * 1.32 : 0
                            shapes[line.index, default: []].append(.footnote(background, 8, numberWidth))
                        } else if key == .markdownFootnoteCitation {
                            let height = MarkdownFootnoteLayout.citationHeight, width = max(height, local.width)
                            let background = NSRect(x: local.midX - width / 2, y: local.midY - height / 2, width: width, height: height)
                            shapes[line.index, default: []].append(.pill(background, MarkdownStyle.controlHover, 4, false))
                        }
                    }
                }
            }
        }
        for line in lines {
            guard line.stringRange.location < text.length else { continue }
            let attributes = text.attributes(at: line.stringRange.location, effectiveRange: nil)
            let origins = attributes[.markdownQuoteOrigins] as? [CGFloat] ?? []
            let bars = attributes[.markdownQuoteBars] as? [CGFloat: MarkdownQuoteBar] ?? [:]
            let lineBottom = line.rect.minY - line.baselineOrigin.y
            let lineTop = line.rect.maxY - line.baselineOrigin.y
            for x in origins {
                let next = line.index + 1 < lines.count ? lines[line.index + 1] : nil
                let continues = next.map { next in
                    guard next.stringRange.location < text.length else { return false }
                    let attributes = text.attributes(at: next.stringRange.location, effectiveRange: nil)
                    return (attributes[.markdownQuoteOrigins] as? [CGFloat])?.contains(x) == true
                        && (attributes[.markdownQuoteBars] as? [CGFloat: MarkdownQuoteBar])?[x] === bars[x]
                } ?? false
                let bottom = continues ? min(lineBottom, next!.rect.maxY - line.baselineOrigin.y) : lineBottom
                shapes[line.index, default: []].append(.rule(NSRect(x: x - line.baselineOrigin.x, y: bottom, width: 4, height: lineTop - bottom), bars[x]?.color ?? MarkdownStyle.detailRule))
            }
            if attributes[.markdownDetail] as? Bool == true {
                shapes[line.index, default: []].append(.rule(NSRect(x: 1 - line.baselineOrigin.x, y: lineBottom + 1, width: 2, height: max(0, lineTop - lineBottom - 2)), MarkdownStyle.detailRule))
            }
            if let task = attributes[.markdownTaskMarker] as? MarkdownTaskMarker {
                shapes[line.index, default: []].append(.task(NSRect(x: task.indent - line.baselineOrigin.x, y: line.rect.midY - line.baselineOrigin.y - 6.5, width: 13, height: 13), task.checked))
            }
            if let indent = attributes[.markdownThematicBreak] as? CGFloat {
                let paragraph = attributes[.paragraphStyle] as? NSParagraphStyle
                let trailing = max(0, -(paragraph?.tailIndent ?? 0))
                shapes[line.index, default: []].append(.separator(NSRect(x: indent - line.baselineOrigin.x, y: line.rect.midY - line.baselineOrigin.y,
                                                                       width: max(0, layout.containerSize.width - indent - trailing), height: 0)))
            }
        }
    }

    private func firstLineIndex(touching range: NSRange, in lines: [TextLabel.LayoutLine]) -> Int {
        var lower = 0
        var upper = lines.count
        while lower < upper {
            let middle = (lower + upper) / 2
            if NSMaxRange(lines[middle].stringRange) <= range.location { lower = middle + 1 }
            else { upper = middle }
        }
        return lower
    }

    private func drawTask(_ rect: NSRect, checked: Bool, in context: CGContext) {
        let path = CGPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), cornerWidth: 3, cornerHeight: 3, transform: nil)
        context.addPath(path)
        if checked {
            context.setFillColor(NSColor.themeAccent.cgColor)
            context.fillPath()
            context.setStrokeColor(NSColor.onAccent.cgColor)
            context.setLineWidth(1.5)
            context.setLineCap(.round)
            context.setLineJoin(.round)
            context.move(to: NSPoint(x: rect.minX + 3, y: rect.minY + 6.5))
            context.addLine(to: NSPoint(x: rect.minX + 5.5, y: rect.minY + 4))
            context.addLine(to: NSPoint(x: rect.minX + 10, y: rect.minY + 9))
            context.strokePath()
        } else {
            context.setStrokeColor(MarkdownStyle.secondaryText.withAlphaComponent(0.45).cgColor)
            context.setLineWidth(1)
            context.strokePath()
        }
    }
}

private extension TextLabel.Layout {
    /// The boxes the glyphs of `range` take on `line`, each with the spacing after it. The carets
    /// `rects(for:)` goes by stand in the middle of that spacing, so where it makes room for padding
    /// they are half of it away from the letters.
    func glyphRects(for range: NSRange, on line: TextLabel.LayoutLine) -> [CGRect] {
        guard let box = rects(for: range).first else { return [] }
        var extents: [ClosedRange<CGFloat>] = []
        for run in CTLineGetGlyphRuns(line.line) as? [CTRun] ?? [] {
            let count = CTRunGetGlyphCount(run)
            var characters = [CFIndex](repeating: 0, count: count)
            var positions = [CGPoint](repeating: .zero, count: count)
            var advances = [CGSize](repeating: .zero, count: count)
            CTRunGetStringIndices(run, CFRange(), &characters)
            CTRunGetPositions(run, CFRange(), &positions)
            CTRunGetAdvances(run, CFRange(), &advances)
            for glyph in 0 ..< count where NSLocationInRange(characters[glyph], range) {
                let start = positions[glyph].x
                extents.append(start ... start + max(0, advances[glyph].width))
            }
        }
        var merged: [ClosedRange<CGFloat>] = []
        for extent in extents.sorted(by: { $0.lowerBound < $1.lowerBound }) {
            if let last = merged.last, extent.lowerBound <= last.upperBound + 0.5 {
                merged[merged.count - 1] = last.lowerBound ... max(last.upperBound, extent.upperBound)
            } else {
                merged.append(extent)
            }
        }
        return merged.map { CGRect(x: line.baselineOrigin.x + $0.lowerBound, y: box.minY, width: $0.upperBound - $0.lowerBound, height: box.height) }
    }
}
