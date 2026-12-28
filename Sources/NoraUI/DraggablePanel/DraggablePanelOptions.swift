import AppKit
import SwiftUI

/// The side a draggable panel is anchored to, as LobeHub UI's `placement`; the edge across from it
/// resizes it.
public enum DraggablePanelPlacement: String, CaseIterable, Sendable {
    case left, right, top, bottom

    /// Whether it is resized up and down rather than across.
    var isVertical: Bool { self == .top || self == .bottom }

    /// Whether dragging right, or down, makes it larger (1) or smaller (-1).
    var growth: CGFloat { self == .left || self == .top ? 1 : -1 }

    /// The side its content holds on to while it folds.
    var anchor: Alignment {
        switch self {
        case .left: .leading
        case .right: .trailing
        case .top: .top
        case .bottom: .bottom
        }
    }

    /// The edge that resizes it.
    var seam: Alignment {
        switch self {
        case .left: .trailing
        case .right: .leading
        case .top: .bottom
        case .bottom: .top
        }
    }

    var seamEdge: Edge.Set {
        switch self {
        case .left: .trailing
        case .right: .leading
        case .top: .bottom
        case .bottom: .top
        }
    }

    var cursor: NSCursor { isVertical ? .resizeUpDown : .resizeLeftRight }
}

/// How a draggable panel sits with what is beside it, as LobeHub UI's `mode`.
public enum DraggablePanelMode: String, CaseIterable, Sendable {
    /// It takes its own room.
    case fixed
    /// It lies over what is beside it, which keeps all of the room.
    case float
}

public enum DraggablePanelMotion {
    /// How a panel folds and unfolds, for what moves along with it.
    public static let fold = Animation.timingCurve(0.32, 0.72, 0, 1, duration: 0.25)

    static let gap = Animation.timingCurve(0.215, 0.61, 0.355, 1, duration: 0.25)
    static let bend = Animation.timingCurve(0.215, 0.61, 0.355, 1, duration: 0.24)
    static let tone = Animation.timingCurve(0.215, 0.61, 0.355, 1, duration: 0.16)
}

enum DraggablePanelMetrics {
    static func defaultSize(_ placement: DraggablePanelPlacement) -> CGFloat { placement.isVertical ? 180 : 280 }

    /// How far the edge can be taken hold of on each side of its line.
    static func reach(wide: Bool) -> CGFloat { wide ? 8 : 4 }

    static let step: CGFloat = 10
    static let largeStep: CGFloat = 50
    /// What VoiceOver's increment and decrement move the edge by.
    static let accessibilityStep: CGFloat = 20
}

/// The sizes a panel can have.
struct DraggablePanelBounds: Equatable {
    let min: CGFloat
    /// Infinite when it has no largest size.
    let max: CGFloat

    init(min: CGFloat?, max: CGFloat?) {
        let least = Swift.max(min ?? 0, 0)
        self.min = least
        self.max = Swift.max(max ?? .infinity, least)
    }

    func clamp(_ size: CGFloat) -> CGFloat {
        Swift.min(Swift.max(size, min), max)
    }
}

/// A key that resizes a panel while its edge has the keyboard.
enum DraggablePanelKey: CaseIterable {
    case left, right, up, down, pageUp, pageDown, home, end

    static let resizing = Set(allCases.map(\.equivalent))

    init?(_ equivalent: KeyEquivalent) {
        guard let key = Self.allCases.first(where: { $0.equivalent == equivalent }) else { return nil }
        self = key
    }

    private var equivalent: KeyEquivalent {
        switch self {
        case .left: .leftArrow
        case .right: .rightArrow
        case .up: .upArrow
        case .down: .downArrow
        case .pageUp: .pageUp
        case .pageDown: .pageDown
        case .home: .home
        case .end: .end
        }
    }
}

/// What a drag or a key makes of a panel's size.
struct DraggablePanelSizing: Equatable {
    var placement: DraggablePanelPlacement
    var bounds: DraggablePanelBounds
    /// A drag that would leave the panel smaller than this folds it.
    var collapseThreshold: CGFloat?

    /// The size once an edge that was at `start` has been dragged `offset` right, or down. Nil below
    /// the threshold, where letting go folds the panel.
    func size(from start: CGFloat, draggedBy offset: CGFloat) -> CGFloat? {
        let size = start + offset * placement.growth
        if let collapseThreshold, size < collapseThreshold { return nil }
        return bounds.clamp(size).rounded()
    }

    /// The size a key makes of `size`; nil for a key that does not resize this panel.
    func size(from size: CGFloat, pressing key: DraggablePanelKey, shift: Bool) -> CGFloat? {
        let step = (shift ? DraggablePanelMetrics.largeStep : DraggablePanelMetrics.step) * placement.growth
        let large = DraggablePanelMetrics.largeStep * placement.growth
        let next: CGFloat
        switch key {
        case .left where !placement.isVertical, .up where placement.isVertical: next = size - step
        case .right where !placement.isVertical, .down where placement.isVertical: next = size + step
        case .left, .right, .up, .down: return nil
        case .pageUp: next = size - large
        case .pageDown: next = size + large
        case .home: next = bounds.min
        case .end: next = bounds.max.isFinite ? bounds.max : size
        }
        return bounds.clamp(next)
    }
}
