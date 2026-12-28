import AppKit
import MarkdownKit

/// Opens a `DropdownMenu`'s card from an AppKit view: under a button, or where a view was
/// right-clicked.
@MainActor
public final class MenuPopup {
    private let presenter = DropdownMenuPresenter()

    public init() {}

    public var isOpen: Bool { presenter.isOpen }

    /// Opens `items` against `view`, or closes them when they are open there. `onClose` is told
    /// however the menu closes, before the chosen row's action runs.
    public func toggle(
        _ items: [DropdownMenuItem],
        under view: NSView,
        placement: DropdownMenuPlacement = .bottomLeft,
        onClose: @escaping () -> Void = {}
    ) {
        let wasOpenHere = isOpen && presenter.anchor === view
        close()
        guard !wasOpenHere else { return }
        open(items, from: view, placement: placement, at: .trigger, onClose: onClose)
    }

    /// Opens `items` at `event`'s pointer, over `view`.
    public func open(
        _ items: [DropdownMenuItem],
        at event: NSEvent,
        in view: NSView,
        onClose: @escaping () -> Void = {}
    ) {
        close()
        guard let window = view.window else { return }
        let point = window.convertPoint(toScreen: event.locationInWindow)
        open(items, from: view, placement: .bottomLeft, at: .point(point), onClose: onClose)
    }

    public func close() {
        presenter.close()
    }

    private func open(
        _ items: [DropdownMenuItem],
        from view: NSView,
        placement: DropdownMenuPlacement,
        at origin: DropdownMenuOrigin,
        onClose: @escaping () -> Void
    ) {
        guard !items.isEmpty else { return }
        presenter.anchor = view
        presenter.onClose = onClose
        presenter.open(DropdownMenuConfiguration(items: items, placement: placement), at: origin)
    }
}
