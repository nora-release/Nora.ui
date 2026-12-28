import CoreGraphics
import Foundation

/// Which star, and how much of it, a value or a point stands for.
enum RateMath {
    static func clamped(_ value: Double, count: Int) -> Double {
        min(Double(max(0, count)), max(0, value))
    }

    /// How much of the star at `index` a value fills, 0 to 1.
    static func fill(of index: Int, value: Double) -> Double {
        min(1, max(0, value - Double(index)))
    }

    /// The value the star under a point stands for, half of one on its leading half with `allowHalf`;
    /// none in the gap between two.
    static func value(at x: CGFloat, size: CGFloat, gap: CGFloat, count: Int, allowHalf: Bool) -> Double? {
        guard x >= 0, size > 0 else { return nil }
        let index = Int(x / (size + gap))
        let within = x - CGFloat(index) * (size + gap)
        guard index < count, within <= size else { return nil }
        return Double(index) + (allowHalf && within < size / 2 ? 0.5 : 1)
    }

    /// One step up or down, landing on a whole step from a value between two.
    static func stepped(_ value: Double, by steps: Double, allowHalf: Bool, count: Int) -> Double {
        let step = allowHalf ? 0.5 : 1
        return clamped(((value + steps * step) / step).rounded() * step, count: count)
    }

    /// "4.3 out of 5".
    static func spoken(_ value: Double, count: Int) -> String {
        let rounded = (clamped(value, count: count) * 100).rounded() / 100
        return "\(rounded.formatted(.number.precision(.fractionLength(0 ... 2)).locale(english))) out of \(count)"
    }

    /// "1,284 reviews".
    static func reviews(_ count: Int) -> String {
        "\(count.formatted(.number.locale(english))) \(count == 1 ? "review" : "reviews")"
    }

    private static let english = Locale(identifier: "en_US")
}
