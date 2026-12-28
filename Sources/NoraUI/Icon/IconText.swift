import AppKit
import SwiftUI
import ThemeKit

/// Where text sits beside an icon. A line's box is centred on its capitals, which leaves the
/// small letters most words are made of below the middle of an icon next to them.
enum IconTextMetrics {
    /// How far text moves for its letters' middle, halfway between the capitals' and the small
    /// letters', to meet the middle of its line, in whole pixels so it stays sharp.
    static func offset(font: NSFont, scale: CGFloat) -> CGFloat {
        let line = (font.ascender + font.descender) / 2
        let letters = (font.capHeight + font.xHeight) / 4
        return ((letters - line) * scale).rounded() / scale
    }
}

private struct IconText: ViewModifier {
    let size: CGFloat
    /// Whether the text moves to the icon; else the icon moves to the text.
    let movesText: Bool

    @Environment(\.displayScale) private var scale

    func body(content: Content) -> some View {
        let offset = IconTextMetrics.offset(font: .app(ofSize: size), scale: max(scale, 1))
        content.offset(y: movesText ? offset : -offset)
    }
}

public extension View {
    /// Lines text in the app's font at `size` up with the middle of the icons beside it.
    func besideIcon(size: CGFloat) -> some View {
        modifier(IconText(size: size, movesText: true))
    }

    /// Lines an icon up with the middle of the text beside it, in the app's font at `size`, for
    /// text that has to stay in line with other text.
    func besideText(size: CGFloat) -> some View {
        modifier(IconText(size: size, movesText: false))
    }
}
