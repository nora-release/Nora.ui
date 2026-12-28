#if canImport(AppKit)
import AppKit

extension NSImage {
    private struct HugeiconKey: Hashable {
        let icon: Hugeicon
        let size: CGFloat
        let strokeWidth: CGFloat
    }

    @MainActor private static var hugeicons: [HugeiconKey: NSImage] = [:]

    /// A Hugeicon as a template image `size` points square, which the view showing it tints the
    /// way it tints an SF Symbol, such as a menu item's. One image serves everywhere the icon is
    /// shown at that size; copy it to change it. `strokeWidth` is on the icon's 24-unit grid.
    @MainActor
    public static func hugeiconTemplate(_ icon: Hugeicon, size: CGFloat = 16, strokeWidth: CGFloat = Hugeicon.strokeWidth) -> NSImage {
        let key = HugeiconKey(icon: icon, size: size, strokeWidth: strokeWidth)
        if let kept = hugeicons[key] { return kept }
        let image = NSImage(size: NSSize(width: size, height: size), flipped: true) { rect in
            icon.draw(in: rect, color: .black, strokeWidth: strokeWidth)
            return true
        }
        image.isTemplate = true
        hugeicons[key] = image
        return image
    }
}

extension Hugeicon {
    /// Draws the icon upright in the current graphics context, as large as fits in `rect` and in
    /// its middle, as `HugeiconView` does. `strokeWidth` is the usual stroke's on the icon's 24-unit grid.
    public func draw(in rect: NSRect, color: NSColor, strokeWidth: CGFloat = Hugeicon.strokeWidth) {
        let side = min(rect.width, rect.height)
        guard side > 0, let graphics = NSGraphicsContext.current else { return }
        let context = graphics.cgContext
        let unit = side / 24
        context.saveGState()
        defer { context.restoreGState() }
        if !graphics.isFlipped {
            context.translateBy(x: 0, y: rect.minY + rect.maxY)
            context.scaleBy(x: 1, y: -1)
        }
        context.setLineCap(.round)
        context.setLineJoin(.round)
        for layer in layers {
            let path = layer.path(in: rect).cgPath
            let ink = color.withAlphaComponent(color.alphaComponent * layer.opacity).cgColor
            if layer.filled {
                context.addPath(path)
                context.setFillColor(ink)
                context.fillPath(using: layer.evenOdd ? .evenOdd : .winding)
            }
            guard layer.strokeWidth > 0 else { continue }
            context.addPath(path)
            context.setStrokeColor(ink)
            context.setLineWidth(layer.strokeWidth * unit * strokeWidth / Hugeicon.strokeWidth)
            context.setLineDash(phase: 0, lengths: layer.dash.map { $0 * unit })
            context.strokePath()
        }
    }
}
#endif
