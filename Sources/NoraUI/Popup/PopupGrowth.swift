import AppKit
import SwiftUI

/// How a popup's window grows in from its trigger, or shrinks back as it goes. Only the drawn
/// picture moves: an animated `scaleEffect` or `offset` also lays out the AppKit views in it, such as a list or a
/// field, at the smaller size, and leaves them between pixels, blurred, once it has grown.
struct PopupGrowth {
    var x: CGFloat = 1
    var y: CGFloat = 1
    /// How far down it starts, or up when negative.
    var slide: CGFloat = 0
    /// The point of the card that stays where it is.
    var anchor: UnitPoint
    /// The room round the card in its window.
    var margin: CGFloat

    private static let key = "popupGrowth"

    @MainActor
    func grow(_ window: NSWindow, duration: TimeInterval) {
        play(in: window, from: transform(in: window), to: CATransform3DIdentity, duration: duration, timing: .easeOut)
    }

    @MainActor
    func shrink(_ window: NSWindow, duration: TimeInterval) {
        play(in: window, from: CATransform3DIdentity, to: transform(in: window), duration: duration, timing: .easeIn)
    }

    /// Full size again, for a window that shrank and is shown without growing.
    @MainActor
    static func reset(_ window: NSWindow) {
        window.contentView?.layer?.removeAnimation(forKey: key)
    }

    @MainActor
    private func play(
        in window: NSWindow, from: CATransform3D, to: CATransform3D, duration: TimeInterval,
        timing: CAMediaTimingFunctionName
    ) {
        guard let host = window.contentView else { return }
        host.wantsLayer = true
        let animation = CABasicAnimation(keyPath: "transform")
        animation.fromValue = from
        animation.toValue = to
        animation.duration = duration
        animation.timingFunction = CAMediaTimingFunction(name: timing)
        // A popup that shrank stays so until its window goes, or it grows again.
        animation.fillMode = .forwards
        animation.isRemovedOnCompletion = CATransform3DIsIdentity(to)
        host.layer?.add(animation, forKey: Self.key)
    }

    /// The scale about the anchor. A layer turns about its own anchor point, in the window's
    /// upward y.
    @MainActor
    private func transform(in window: NSWindow) -> CATransform3D {
        guard let host = window.contentView, let layer = host.layer else { return CATransform3DIdentity }
        let card = host.bounds.insetBy(dx: margin, dy: margin)
        let fixed = CGPoint(
            x: card.minX + card.width * anchor.x - host.bounds.width * layer.anchorPoint.x,
            y: card.minY + card.height * (1 - anchor.y) - host.bounds.height * layer.anchorPoint.y
        )
        return CATransform3DMakeAffineTransform(
            CGAffineTransform(translationX: fixed.x, y: fixed.y - slide)
                .scaledBy(x: x, y: y)
                .translatedBy(x: -fixed.x, y: -fixed.y)
        )
    }
}
