import SwiftUI

/// A Hugeicon drawn to fill its frame in the foreground style, or `ink`, its outlines filled with
/// `fill` when given. Its strokes are the collection's own widths scaled with the frame, times
/// `strokeScale`; or, given `strokeWidth`, that many points for the icon's usual stroke.
public struct HugeiconView: View {
    private let icon: Hugeicon
    private let ink: AnyShapeStyle?
    private let fill: AnyShapeStyle?
    private let strokeScale: CGFloat
    private let strokeWidth: CGFloat?

    public init(
        _ icon: Hugeicon,
        ink: AnyShapeStyle? = nil,
        fill: AnyShapeStyle? = nil,
        strokeScale: CGFloat = 1,
        strokeWidth: CGFloat? = nil
    ) {
        self.icon = icon
        self.ink = ink
        self.fill = fill
        self.strokeScale = strokeScale
        self.strokeWidth = strokeWidth
    }

    public var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            let unit = min(size.width, size.height) / 24
            let shading: GraphicsContext.Shading = ink.map { .style($0) } ?? .foreground
            for layer in icon.layers {
                var context = context
                context.opacity = layer.opacity
                let path = layer.path(in: rect)
                if let fill, !layer.filled {
                    context.fill(path, with: .style(fill))
                }
                if layer.filled {
                    context.fill(path, with: shading, style: FillStyle(eoFill: layer.evenOdd))
                }
                guard layer.strokeWidth > 0 else { continue }
                let width = strokeWidth.map { $0 * layer.strokeWidth / Hugeicon.strokeWidth }
                    ?? layer.strokeWidth * unit * strokeScale
                context.stroke(path, with: shading, style: StrokeStyle(
                    lineWidth: width,
                    lineCap: .round,
                    lineJoin: .round,
                    dash: layer.dash.map { $0 * unit }
                ))
            }
        }
        .accessibilityElement()
        .accessibilityAddTraits(.isImage)
        .accessibilityLabel(icon.rawValue)
    }
}
