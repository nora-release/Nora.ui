import SwiftUI

public typealias PopoverPlacement = Placement

/// What opens a popover, as LobeHub UI's Trigger names it.
public enum PopoverTrigger: String, CaseIterable, Sendable {
    /// The pointer resting on the trigger; clicking it does not pin the card.
    case hover
    /// A click on the trigger, which a click elsewhere or Escape undoes.
    case click
    /// Either.
    case both

    var opensOnHover: Bool { self != .click }
    var opensOnClick: Bool { self != .hover }
}

/// Lets a popover's content close it without holding its open state, after LobeHub UI's
/// `usePopoverContext`.
public struct PopoverContext: Sendable {
    public let close: @MainActor @Sendable () -> Void
    /// Keeps the card up whatever is clicked, as while a file is chosen for it.
    var hold: @MainActor @Sendable (Bool) -> Void = { _ in }
    /// Keeps the card up while another app is used, as while a file is dragged to it.
    var stayForOtherApps: @MainActor @Sendable (Bool) -> Void = { _ in }

    public init(close: @escaping @MainActor @Sendable () -> Void) {
        self.close = close
    }
}

extension EnvironmentValues {
    /// The popover the view is in; closing it outside one does nothing.
    @Entry public var popoverContext = PopoverContext {}
    @Entry var popoverGroup: PopoverGroupContext?
}

enum PopoverMetrics {
    /// The gap to the trigger, wider with an arrow.
    static let gap: CGFloat = 6
    static let arrowGap: CGFloat = 10
    static let radius: CGFloat = 8
    static let padding: CGFloat = 12
    static let minWidth: CGFloat = 120

    /// Milliseconds win over seconds, as LobeHub UI resolves its delays.
    static func delay(milliseconds: Int?, seconds: Double) -> Int {
        milliseconds ?? Int((seconds * 1000).rounded())
    }
}
