import AppKit
import SwiftUI

/// `Popover`'s card for an AppKit view, such as a button in a table, opened and closed from code.
/// It goes on a click elsewhere, Escape, scrolling, or its window moving. Keep one for as long as
/// its card may be up.
@MainActor
public final class PopoverPopup {
    /// Told once the card goes, whatever put it away.
    public var onClose: (() -> Void)?
    /// Offered each key pressed while the card is up, but Escape; true takes it.
    public var onKey: ((NSEvent) -> Bool)?

    public var isOpen: Bool { presenter.isOpen }

    private let presenter = PopupCardPresenter()

    public init() {
        presenter.closesOnHoverEnd = false
        presenter.closesOnScroll = true
        presenter.onClose = { [weak self] in self?.onClose?() }
        presenter.onKey = { [weak self] in self?.onKey?($0) ?? false }
    }

    isolated deinit {
        presenter.dismiss()
    }

    /// Opens a card against `anchor`, or puts other content in the one that is up.
    /// - Parameters:
    ///   - anchor: The view it stands beside, whose clicks stay its own.
    ///   - placement: Where it stands; the other side when there is no room.
    ///   - padding: The room around the content.
    ///   - takesKeyboard: Gives it the keyboard, for a field in it.
    ///   - content: What is on it; it can close the card through `@Environment(\.popoverContext)`.
    public func open(
        from anchor: NSView, placement: Placement = .top, padding: CGFloat = 12, takesKeyboard: Bool = false,
        @ViewBuilder content: () -> some View
    ) {
        presenter.anchor = anchor
        presenter.acceptsKey = takesKeyboard
        let card = PopoverCard(content: content(), arrow: false, model: presenter.model, padding: padding)
            .environment(\.popoverContext, PopoverContext { [weak presenter] in presenter?.close() })
        presenter.open(AnyView(card), placement: placement, gap: PopoverMetrics.gap)
        if takesKeyboard { presenter.takeKeyboard() }
    }

    public func close() {
        presenter.close()
    }
}
