import CoreGraphics

/// The edge a progressive blur sits on, as LobeHub UI's `position`.
public enum ProgressiveBlurPosition: String, CaseIterable, Sendable {
    case top, bottom, left, right

    var isHorizontal: Bool {
        self == .left || self == .right
    }
}

/// How a progressive blur draws, as LobeHub UI's `mode`.
public enum ProgressiveBlurMode: String, CaseIterable, Sendable {
    /// Blur layers, falling back to the gradient alone while Reduce Transparency is on.
    case auto
    /// Always the blur layers.
    case blur
    /// Never blur layers, only a stronger gradient: the cheap option for long lists.
    case gradient
}

/// One blur layer of the band: its blur, and where along the band (0 at the inner side, 1 at
/// the edge) it starts to apply and where it applies fully, staying on up to the edge.
struct ProgressiveBlurLayer: Equatable {
    var blur: CGFloat
    var start: CGFloat
    var end: CGFloat
}

/// LobeHub UI's `getBlurLayers`: the band split into `layers` segments, layer `i` fading in over
/// segment `i`, its blur doubling at each step up to `maxBlur`.
enum ProgressiveBlurMath {
    static let maxBlur: CGFloat = 12
    static let maxLayers = 8

    nonisolated static func layers(count: Int, maxBlur: CGFloat) -> [ProgressiveBlurLayer] {
        let count = min(max(count, 1), maxLayers)
        let blur = maxBlur.isFinite ? min(max(maxBlur, 0), Self.maxBlur) : 0
        return (0 ..< count).map { index in
            ProgressiveBlurLayer(
                blur: round(blur / pow(2, CGFloat(count - 1 - index))),
                start: round(CGFloat(index) / CGFloat(count)),
                end: round(CGFloat(index + 1) / CGFloat(count))
            )
        }
    }

    /// How far the shader reaches for a sample: two standard deviations of the blur at the edge,
    /// where every layer adds up.
    nonisolated static func reach(_ layers: [ProgressiveBlurLayer]) -> CGFloat {
        2 * sqrt(layers.reduce(0) { $0 + $1.blur * $1.blur })
    }

    /// The band's rect: `height` deep along the visible rect's edge at `position`, no deeper
    /// than the visible rect.
    nonisolated static func band(in viewport: CGRect, position: ProgressiveBlurPosition, height: CGFloat) -> CGRect {
        let depth = min(max(height, 0), position.isHorizontal ? viewport.width : viewport.height)
        switch position {
        case .top:
            return CGRect(x: viewport.minX, y: viewport.minY, width: viewport.width, height: depth)
        case .bottom:
            return CGRect(x: viewport.minX, y: viewport.maxY - depth, width: viewport.width, height: depth)
        case .left:
            return CGRect(x: viewport.minX, y: viewport.minY, width: depth, height: viewport.height)
        case .right:
            return CGRect(x: viewport.maxX - depth, y: viewport.minY, width: depth, height: viewport.height)
        }
    }

    /// The gradient's opacity: doubled, up to 1, when it has to carry the contrast alone.
    nonisolated static func gradientOpacity(_ opacity: Double, blurred: Bool) -> Double {
        let opacity = opacity.isFinite ? min(max(opacity, 0), 1) : 0
        return blurred ? opacity : min(opacity * 2, 1)
    }

    private nonisolated static func round(_ value: CGFloat) -> CGFloat {
        (value * 100_000).rounded() / 100_000
    }
}
