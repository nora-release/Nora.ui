import AppKit
import MathKit

/// The formulas in a table's cell. They are drawn in its text rather than by views of their own, as
/// those of a document are, since a cell is laid out by its table.
struct MarkdownCellFormulas {
    /// The cell with a mark where each formula goes, which Markdown leaves alone.
    let text: String
    let sources: [String]

    /// `$…$` with nothing but the formula inside, or a code span, which holds none.
    static let pattern = try! NSRegularExpression(pattern: #"(`+)[\s\S]*?\1|\$(?!\s)((?:\\.|[^$\n\\])+?)(?<!\s)\$(?!\d)"#)
    private static let firstMark: UInt32 = 0xF0000

    init(_ cell: String) {
        var text = cell
        var sources: [String] = []
        for match in Self.pattern.matches(in: cell, range: NSRange(cell.startIndex..., in: cell)).reversed() {
            guard let source = Range(match.range(at: 2), in: cell), let whole = Range(match.range, in: cell),
                  let mark = Unicode.Scalar(Self.firstMark + UInt32(sources.count)) else { continue }
            text.replaceSubrange(whole, with: String(Character(mark)))
            sources.append(String(cell[source]))
        }
        self.text = text
        self.sources = sources
    }

    /// Where the formula that starts at `start` ends.
    static func end(in text: String, from start: String.Index) -> String.Index? {
        pattern.firstMatch(in: text, options: .anchored, range: NSRange(start..., in: text)).flatMap { Range($0.range, in: text)?.upperBound }
    }

    @MainActor
    func drawn(in cell: NSAttributedString, font: NSFont) -> NSAttributedString {
        let result = NSMutableAttributedString(attributedString: cell)
        for (index, source) in sources.enumerated() {
            guard let mark = Unicode.Scalar(Self.firstMark + UInt32(index)) else { continue }
            let range = (result.string as NSString).range(of: String(Character(mark)))
            guard range.location != NSNotFound else { continue }
            var attributes = result.attributes(at: range.location, effectiveRange: nil)
            guard let formula = try? MathRenderer.render(source, isInline: true, fontSize: font.pointSize, color: .black) else {
                result.replaceCharacters(in: range, with: "$" + source + "$")
                continue
            }
            attributes[.markdownCellFormula] = "$" + source + "$"
            attributes[.attachment] = MarkdownAdornmentAttachment(size: formula.size, baseline: formula.baselineOffset) { rect in
                formula.image.drawTinted(MarkdownStyle.text, in: rect)
            }
            result.replaceCharacters(in: range, with: NSAttributedString(string: "\u{FFFC}", attributes: attributes))
        }
        return result
    }
}

extension NSAttributedString.Key {
    /// The source of a formula drawn in a table's cell, which is what copying it gives.
    static let markdownCellFormula = NSAttributedString.Key("MarkdownCellFormula")
}

extension NSImage {
    /// Draws the image's shape in a colour.
    func drawTinted(_ color: NSColor, in rect: NSRect) {
        NSImage(size: rect.size, flipped: false) { bounds in
            self.draw(in: bounds)
            color.set()
            bounds.fill(using: .sourceAtop)
            return true
        }.draw(in: rect)
    }
}
