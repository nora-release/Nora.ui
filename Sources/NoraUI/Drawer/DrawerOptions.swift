import SwiftUI

/// The window edge a drawer slides from.
public enum DrawerPlacement: String, CaseIterable, Sendable {
    case left
    case right
    case top
    case bottom

    var isHorizontal: Bool {
        self == .left || self == .right
    }

    var alignment: Alignment {
        switch self {
        case .left: .leading
        case .right: .trailing
        case .top: .top
        case .bottom: .bottom
        }
    }

    /// Which way a nested drawer pushes this one: towards the middle of the window, as LobeHub
    /// UI's pushAxis.
    var pushSign: CGFloat {
        switch self {
        case .left, .top: 1
        case .right, .bottom: -1
        }
    }
}

/// Whether a nested drawer pushes this one aside, and how far.
public enum DrawerPush: Sendable, Hashable {
    case off
    case on(distance: CGFloat = 180)

    /// LobeHub UI's `push={true}`: 180 points.
    public static let `default` = DrawerPush.on()

    var distance: CGFloat {
        switch self {
        case .off: 0
        case let .on(distance): distance
        }
    }
}

enum DrawerMetrics {
    static let defaultLength: CGFloat = 378
    static let radius: CGFloat = 12
    static let sidebarWidth: CGFloat = 280
    static let containerMaxWidth: CGFloat = 1024
    /// LobeHub UI's soft ease, cubic-bezier(0.32, 0.72, 0, 1), over 300 ms.
    static let enter = Animation.timingCurve(0.32, 0.72, 0, 1, duration: 0.3)
    /// cubic-bezier(0.4, 0, 1, 1) over 220 ms.
    static let exit = Animation.timingCurve(0.4, 0, 1, 1, duration: 0.22)
    static let exitDuration: Duration = .milliseconds(220)
    static let enterDuration: Duration = .milliseconds(300)
    /// The mask's fade, 180 ms on the soft ease.
    static let mask = Animation.timingCurve(0.32, 0.72, 0, 1, duration: 0.18)
}

/// What a drawer tells the drawer it opened inside: that a nested one is open, so it steps aside.
@MainActor
@Observable
final class DrawerPushParent {
    private(set) var openChildren = 0

    var pushed: Bool {
        openChildren > 0
    }

    func childOpened() {
        openChildren += 1
    }

    func childClosed() {
        openChildren = max(0, openChildren - 1)
    }
}

extension EnvironmentValues {
    /// The drawer this view is inside, which a nested drawer pushes aside.
    @Entry var drawerPushParent: DrawerPushParent?
}
