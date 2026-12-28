import AppKit
import SwiftUI

/// The window corner a floating panel is anchored to.
public enum FloatingPanelPlacement: String, CaseIterable, Sendable {
    case bottomLeft
    case bottomRight
    case topLeft
    case topRight

    var isTop: Bool {
        self == .topLeft || self == .topRight
    }

    var isLeft: Bool {
        self == .bottomLeft || self == .topLeft
    }

    var alignment: Alignment {
        switch self {
        case .bottomLeft: .bottomLeading
        case .bottomRight: .bottomTrailing
        case .topLeft: .topLeading
        case .topRight: .topTrailing
        }
    }

    /// The free edges and corner, away from the anchored corner, which resize it.
    var resizeHandles: [FloatingPanelResizeHandle] {
        switch self {
        case .bottomLeft: [.top, .right, .topRight]
        case .topLeft: [.bottom, .right, .bottomRight]
        case .topRight: [.bottom, .left, .bottomLeft]
        case .bottomRight: [.top, .left, .topLeft]
        }
    }
}

/// An edge or corner a floating panel is dragged by to resize it.
public enum FloatingPanelResizeHandle: String, CaseIterable, Sendable {
    case top
    case bottom
    case left
    case right
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight

    var growsLeft: Bool { self == .left || self == .topLeft || self == .bottomLeft }
    var growsRight: Bool { self == .right || self == .topRight || self == .bottomRight }
    var growsTop: Bool { self == .top || self == .topLeft || self == .topRight }
    var growsBottom: Bool { self == .bottom || self == .bottomLeft || self == .bottomRight }

    var isCorner: Bool {
        (growsLeft || growsRight) && (growsTop || growsBottom)
    }

    var alignment: Alignment {
        switch self {
        case .top: .top
        case .bottom: .bottom
        case .left: .leading
        case .right: .trailing
        case .topLeft: .topLeading
        case .topRight: .topTrailing
        case .bottomLeft: .bottomLeading
        case .bottomRight: .bottomTrailing
        }
    }

    var cursor: NSCursor {
        switch self {
        case .top, .bottom: return .resizeUpDown
        case .left, .right: return .resizeLeftRight
        case .topLeft, .topRight, .bottomLeft, .bottomRight:
            guard #available(macOS 15, *) else { return .crosshair }
            return .frameResize(position: framePosition, directions: .all)
        }
    }

    @available(macOS 15, *)
    private var framePosition: NSCursor.FrameResizePosition {
        switch self {
        case .topLeft: .topLeft
        case .topRight: .topRight
        case .bottomLeft: .bottomLeft
        default: .bottomRight
        }
    }
}

/// A floating panel's width and height, as `onResize` reports them.
public struct FloatingPanelSize: Equatable, Sendable {
    public var width: CGFloat
    public var height: CGFloat

    public init(width: CGFloat, height: CGFloat) {
        self.width = width
        self.height = height
    }
}

enum FloatingPanelMetrics {
    static let defaultWidth: CGFloat = 640
    static let minWidth: CGFloat = 320
    static let minHeight: CGFloat = 180
    static let radius: CGFloat = 12
    /// The room around the panel in its window, for its shadow and the handles outside its edge.
    static let margin: CGFloat = 24
    /// LobeHub UI's entrance: fade, 0.98 scale and 12 points, 200 ms on the soft ease.
    static let enter = Animation.timingCurve(0.32, 0.72, 0, 1, duration: 0.2)
    static let exit = Animation.timingCurve(0.4, 0, 1, 1, duration: 0.14)
    static let exitDuration: Duration = .milliseconds(140)
    static let enterDuration: Duration = .milliseconds(200)

    /// The size a drag of `handle` by `delta` (rightwards and downwards) makes, within the bounds.
    static func resized(
        _ start: FloatingPanelSize,
        by delta: CGSize,
        handle: FloatingPanelResizeHandle,
        min: FloatingPanelSize,
        max: FloatingPanelSize
    ) -> FloatingPanelSize {
        let width = handle.growsLeft ? start.width - delta.width : handle.growsRight ? start.width + delta.width : start.width
        let height = handle.growsTop ? start.height - delta.height : handle.growsBottom ? start.height + delta.height : start.height
        return FloatingPanelSize(
            width: Swift.min(Swift.max(width, min.width), Swift.max(min.width, max.width)),
            height: Swift.min(Swift.max(height, min.height), Swift.max(min.height, max.height))
        )
    }
}
