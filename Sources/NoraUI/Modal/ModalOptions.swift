import SwiftUI

/// How a modal's footer looks, after LobeHub UI's footerVariant.
public enum ModalFooterVariant: String, CaseIterable, Sendable {
    /// On a tinted band under a hairline, with more room above it.
    case filled
    /// Plain, with the body's own padding.
    case borderless
}

/// Lets what a modal shows close it, or keep a click outside from closing it, after LobeHub UI's
/// `useModalContext`.
public struct ModalContext: Sendable {
    public let close: @MainActor @Sendable () -> Void
    public let setCanDismissByClickOutside: @MainActor @Sendable (Bool) -> Void

    public init(
        close: @escaping @MainActor @Sendable () -> Void,
        setCanDismissByClickOutside: @escaping @MainActor @Sendable (Bool) -> Void = { _ in }
    ) {
        self.close = close
        self.setCanDismissByClickOutside = setCanDismissByClickOutside
    }
}

extension EnvironmentValues {
    /// The modal the view is in; outside one, closing does nothing.
    @Entry public var modalContext = ModalContext {}
    /// The panel the view is in, which its header drags and its body fills.
    @Entry var modalPanel: ModalModel?
}

enum ModalMetrics {
    static let width: CGFloat = 520
    static let radius: CGFloat = 12
    /// The room left beside and above and below the panel.
    static let sideInset: CGFloat = 16
    static let topBottomInset: CGFloat = 32

    static let enter = Animation.timingCurve(0.32, 0.72, 0, 1, duration: 0.22)
    static let exit = Animation.timingCurve(0.4, 0, 1, 1, duration: 0.12)
    static let backdrop = Animation.timingCurve(0.32, 0.72, 0, 1, duration: 0.18)
    static let enterDuration: Duration = .milliseconds(220)
    static let exitDuration: Duration = .milliseconds(180)

    /// The panel's width: what was asked, or 520, and never closer than 16 to the window's sides.
    static func panelWidth(_ width: WindowLength?, in available: CGSize) -> CGFloat {
        let wanted = width?.resolve(in: available.width) ?? ModalMetrics.width
        return max(0, min(wanted, available.width - sideInset * 2))
    }

    /// The panel's height when given one, never taller than the window less 64.
    static func panelHeight(_ height: WindowLength?, in available: CGSize) -> CGFloat? {
        height.map { min($0.resolve(in: available.height), maxHeight(in: available)) }
    }

    static func maxHeight(in available: CGSize) -> CGFloat {
        max(0, available.height - topBottomInset * 2)
    }

    /// Keeps a dragged panel inside the window.
    static func clamp(_ offset: CGSize, panel: CGSize, in available: CGSize) -> CGSize {
        let x = max(0, (available.width - panel.width) / 2)
        let y = max(0, (available.height - panel.height) / 2)
        return CGSize(width: min(max(offset.width, -x), x), height: min(max(offset.height, -y), y))
    }
}
