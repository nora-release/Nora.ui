import AppKit
import QuartzCore

/// A row of the list a Markdown body is drawn in. A table prepares rows before they scroll in, when
/// AppKit still says nothing of them is visible, so what shows of one is worked out from its clips.
@MainActor
public protocol MarkdownRowView: NSView {}

@MainActor
public enum MarkdownVisibility {
    public static func interactionRect(for view: NSView) -> NSRect {
        var ancestor = view.superview
        var rect = view.bounds
        var isInRow = false
        while let current = ancestor {
            if current is any MarkdownRowView { isInRow = true }
            if current is NSClipView || current.clipsToBounds {
                rect = rect.intersection(view.convert(current.bounds, from: current))
            }
            ancestor = current.superview
        }
        let visible = isInRow ? rect : view.visibleRect
        return isUsableRect(visible) ? visible : .zero
    }

    public static func cursorRect(for view: NSView) -> NSRect? {
        guard view.window != nil, !view.isHiddenOrHasHiddenAncestor else { return nil }
        let rect = interactionRect(for: view)
        return isUsableRect(rect) ? rect : nil
    }

    private static func isUsableRect(_ rect: NSRect) -> Bool {
        !rect.isEmpty && rect.origin.x.isFinite && rect.origin.y.isFinite
            && rect.size.width.isFinite && rect.size.height.isFinite
    }

    public static func setVisible(
        _ visible: Bool,
        for view: NSView,
        duration: TimeInterval = 0.2,
        timing: CAMediaTimingFunctionName = .easeOut
    ) {
        setOpacity(visible ? 1 : 0, for: view, duration: duration, timing: timing)
    }

    static func setOpacity(
        _ opacity: CGFloat,
        for view: NSView,
        duration: TimeInterval = 0.2,
        timing: CAMediaTimingFunctionName = .easeOut
    ) {
        let target = min(1, max(0, opacity))
        guard view.alphaValue != target else { return }

        let previous = view.layer?.presentation()?.opacity ?? Float(view.alphaValue)
        view.wantsLayer = true
        view.alphaValue = target
        view.layer?.removeAnimation(forKey: "markdown.visibility")

        guard duration > 0, view.window != nil,
              !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        else { return }

        let animation = CABasicAnimation(keyPath: "opacity")
        animation.fromValue = previous
        animation.toValue = Float(target)
        animation.duration = duration
        animation.timingFunction = timing == .easeOut
            ? CAMediaTimingFunction(controlPoints: 0.215, 0.61, 0.355, 1)
            : timing == .easeInEaseOut
                ? CAMediaTimingFunction(controlPoints: 0.645, 0.045, 0.355, 1)
                : CAMediaTimingFunction(name: timing)
        view.layer?.add(animation, forKey: "markdown.visibility")
    }
}
