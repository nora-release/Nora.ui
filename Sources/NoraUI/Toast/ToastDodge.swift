import CoreGraphics

/// How the bottom-right toast stack gets out of a bottom-right floating panel's way, after LobeHub
/// UI's resolveToastDodge: a lane beside the panel first, then above it, then a narrowed toast in
/// the lane, and last the panel lifting its own bottom edge, so a toast never lands inside it.
struct ToastDodge: Equatable {
    enum Mode: Equatable {
        case left
        case up
        case shrink
        case reserve
    }

    static let rowHeight: CGFloat = 88
    static let minWidth: CGFloat = 260
    static let gutter: CGFloat = 12

    var mode: Mode
    /// How far the toasts move left and up.
    var shiftX: CGFloat
    var shiftY: CGFloat
    /// The toasts' width.
    var width: CGFloat
    /// How far the panel lifts its bottom edge.
    var reserve: CGFloat
    /// How far the panel moves in from the right, to line up with the toasts' inset.
    var alignInline: CGFloat

    /// No panel: the toasts where they are.
    static let none = ToastDodge(mode: .left, shiftX: 0, shiftY: 0, width: ToastMetrics.width, reserve: 0, alignInline: 0)

    /// The verdict for a panel this big, this far from the corner of a window this big.
    static func resolve(panel: CGSize, offset: CGSize, window: CGSize) -> ToastDodge {
        let edge = ToastMetrics.edge
        let shiftX = max(0, panel.width + offset.width + gutter - edge)
        let shiftY = max(0, panel.height + offset.height + gutter - edge)
        let lane = window.width - shiftX - edge * 2
        let headroom = window.height - shiftY - edge * 2
        let alignBlock = max(0, edge - offset.height)
        let alignInline = max(0, edge - offset.width)

        if lane >= ToastMetrics.width {
            return ToastDodge(mode: .left, shiftX: shiftX, shiftY: 0, width: ToastMetrics.width, reserve: alignBlock, alignInline: 0)
        }
        if headroom >= rowHeight {
            return ToastDodge(mode: .up, shiftX: 0, shiftY: shiftY, width: ToastMetrics.width, reserve: 0, alignInline: alignInline)
        }
        if lane >= minWidth {
            return ToastDodge(mode: .shrink, shiftX: shiftX, shiftY: 0, width: lane, reserve: alignBlock, alignInline: 0)
        }
        return ToastDodge(
            mode: .reserve,
            shiftX: 0,
            shiftY: 0,
            width: ToastMetrics.width,
            reserve: max(0, edge + rowHeight + gutter - offset.height),
            alignInline: alignInline
        )
    }
}
