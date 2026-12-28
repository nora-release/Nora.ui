import SwiftUI

public enum SwitchSize: String, CaseIterable, Sendable {
    case `default`, small
}

/// A switch's track and thumb sizes, after LobeHub UI's Switch.
struct SwitchMetrics: Equatable {
    let size: SwitchSize
    let stretchOnPress: Bool

    var height: CGFloat { size == .small ? 16 : 22 }
    var width: CGFloat { size == .small ? 28 : 36 }
    /// The narrowest a track with inner text or icons may be.
    var textMinWidth: CGFloat { size == .small ? 32 : 44 }
    var textFont: CGFloat { size == .small ? 10 : 12 }
    /// The room a track with inner text keeps for the thumb and after the text.
    var textLeading: CGFloat { size == .small ? 16 : 24 }
    var textTrailing: CGFloat { size == .small ? 2 : 4 }
    var thumb: CGFloat { size == .small ? 12 : 18 }
    var spinner: CGFloat { size == .small ? 8 : 12 }
    static let padding: CGFloat = 2
    static let iconInset: CGFloat = 7

    /// The thumb's width: wider while pressed, unless it should not stretch.
    func thumbWidth(pressed: Bool) -> CGFloat {
        pressed && stretchOnPress ? thumb + 4 : thumb
    }

    /// How far the thumb travels from the leading edge on a track of `trackWidth`.
    func thumbOffset(checked: Bool, pressed: Bool, trackWidth: CGFloat) -> CGFloat {
        guard checked else { return 0 }
        return trackWidth - 2 * Self.padding - thumbWidth(pressed: pressed)
    }

    /// LobeHub UI's thumb spring: stiffness 360, damping 24.
    static let spring = Animation.interpolatingSpring(stiffness: 360, damping: 24)
    static let fade = Animation.easeOut(duration: 0.2)
}
