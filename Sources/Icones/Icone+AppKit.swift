#if canImport(AppKit)
import AppKit
import SwiftUI

extension NSImage {
    /// An icone drawn as a stroked line at `size` points in `color`.
    public static func icone(_ icone: Icone, size: CGFloat = 16, color: NSColor = .labelColor) -> NSImage {
        self.icone(IconeShape(icone), size: size, color: color)
    }

    /// An icone as a template image `size` points square, which the view showing it tints the way
    /// it tints an SF Symbol. It is drawn at whatever size it is shown, so it stays sharp when scaled.
    public static func iconeTemplate(_ icone: Icone, size: CGFloat = 16) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size), flipped: true) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.addPath(icone.path(in: rect).cgPath)
            context.setStrokeColor(NSColor.black.cgColor)
            context.setLineWidth(rect.width / 16)
            context.setLineCap(.round)
            context.setLineJoin(.round)
            context.strokePath()
            return true
        }
        image.isTemplate = true
        return image
    }

    /// Any icon shape drawn as a stroked line at `size` points in `color`, with the line width
    /// Nora's icons use at that size.
    public static func icone(_ shape: some Shape, size: CGFloat = 16, color: NSColor = .labelColor) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size))
        image.lockFocus()
        defer { image.unlockFocus() }

        guard let context = NSGraphicsContext.current?.cgContext else { return image }

        context.saveGState()
        context.translateBy(x: 0, y: size)
        context.scaleBy(x: 1, y: -1)

        let path = shape.path(in: NSRect(origin: .zero, size: NSSize(width: size, height: size)))
        context.setStrokeColor(color.cgColor)
        context.setLineWidth(size / 16)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.addPath(path.cgPath)
        context.strokePath()

        context.restoreGState()
        return image
    }
}
#endif
