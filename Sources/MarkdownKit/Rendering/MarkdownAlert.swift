import AppKit
import Hugeicons

/// The bar beside an alert's lines. Two alerts one after another each have their own.
final class MarkdownQuoteBar {
    let color: NSColor
    init(color: NSColor) { self.color = color }
}

/// GitHub's alerts, a quote that opens with `[!NOTE]` or one of the others.
enum MarkdownAlert: String, CaseIterable {
    case note, tip, important, warning, caution

    private static let marker = try! NSRegularExpression(pattern: #"^\s*\[!(\w+)\][ \t]*(.*)$"#)

    /// The alert a quote's lines open, and the lines left of it.
    static func read(_ lines: [String]) -> (alert: MarkdownAlert, body: [String])? {
        guard let first = lines.first, let match = marker.firstMatch(in: first, range: NSRange(first.startIndex..., in: first)),
              let name = Range(match.range(at: 1), in: first), let alert = MarkdownAlert(rawValue: first[name].lowercased()),
              let rest = Range(match.range(at: 2), in: first) else { return nil }
        return (alert, (first[rest].isEmpty ? [] : [String(first[rest])]) + lines.dropFirst())
    }

    var title: String { rawValue.capitalized }

    @MainActor var color: NSColor {
        switch self {
        case .note: MarkdownStyle.info
        case .tip: MarkdownStyle.success
        case .important: MarkdownStyle.purple
        case .warning: MarkdownStyle.warning
        case .caution: MarkdownStyle.error
        }
    }

    private var icon: Hugeicon {
        switch self {
        case .note: .informationCircle
        case .tip: .bulb
        case .important: .messageSquareWarning
        case .warning: .alert02
        case .caution: .octagonAlert
        }
    }

    @MainActor func drawIcon(in rect: NSRect) {
        NSImage.hugeiconTemplate(icon, size: rect.width).drawTinted(color, in: rect)
    }
}
