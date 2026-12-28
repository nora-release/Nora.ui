import CoreGraphics
import Foundation

/// A slider's sizes, after LobeHub UI's Slider.
enum SliderMetrics {
    static let height: CGFloat = 20
    static let track: CGFloat = 4
    static let paintedTrack: CGFloat = 10
    static let thumb = CGSize(width: 8, height: 16)
    /// How far from the thumb's centre a press still takes hold of it rather than moving it there.
    static let grab: CGFloat = 12
}

/// Where a slider's value sits on its track, and which values it can take.
enum SliderMath {
    /// How far along the track a value is, 0 to 1; a value past either end stays at that end.
    static func fraction(_ value: Double, min: Double, max: Double) -> Double {
        guard max > min else { return 0 }
        return Swift.min(1, Swift.max(0, (value - min) / (max - min)))
    }

    /// The value at a point of the track, on a step.
    static func value(at x: CGFloat, width: CGFloat, min: Double, max: Double, step: Double) -> Double {
        guard width > 0 else { return min }
        let along = Swift.min(1, Swift.max(0, Double(x / width)))
        return snapped(min + along * (max - min), min: min, max: max, step: step)
    }

    /// The step nearest a value, counted from `min`, kept in bounds and free of rounding noise.
    static func snapped(_ value: Double, min: Double, max: Double, step: Double) -> Double {
        guard max > min else { return min }
        guard step > 0 else { return Swift.min(max, Swift.max(min, value)) }
        let stepped = min + ((value - min) / step).rounded() * step
        let digits = Swift.max(InputNumberMath.decimals(of: step) ?? 0, InputNumberMath.decimals(of: min) ?? 0)
        let scale = pow(10, Double(digits))
        return Swift.min(max, Swift.max(min, (stepped * scale).rounded() / scale))
    }
}
