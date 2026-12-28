import AppKit
import Hugeicons

/// `Icon` for AppKit: a control that shows an image, and a view that draws itself. Both draw what
/// the SwiftUI view does without hosting one, which a list of many rows cannot afford to.
extension Icon {
    /// The icon as a template image of that size, which the control showing it tints. The same
    /// image serves everywhere; copy it to change it.
    @MainActor
    public static func image(_ icon: Hugeicon, size: IconSize = .middle) -> NSImage {
        .hugeiconTemplate(icon, size: size.side, strokeWidth: size.gridStrokeWidth)
    }

    /// Draws the icon in the middle of `rect`, as large as fits.
    public static func draw(_ icon: Hugeicon, in rect: NSRect, color: NSColor, strokeWidth: CGFloat = IconSize.defaultStrokeWidth) {
        icon.draw(in: rect, color: color, strokeWidth: strokeWidth)
    }
}
