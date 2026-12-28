import AppKit
import SwiftUI

/// Shows a `Tooltip` for AppKit views, which say when the pointer comes onto them and leaves. One
/// serves many: moving from view to view, the card glides along as in a `TooltipGroup`.
@MainActor
public final class TooltipPopup {
    private let presenter = TooltipPresenter()
    private weak var view: NSView?
    private var id = UUID()

    public init() {}

    var isShown: Bool { presenter.visibleID != nil }

    /// Shows `text` over `view` after the usual delay, or hides it once `text` is nil.
    public func set(_ text: String?, for view: NSView, placement: TooltipPlacement = .top) {
        guard let text, !text.isEmpty else {
            guard self.view === view else { return }
            self.view = nil
            presenter.leave(id, closeDelay: TooltipMetrics.closeDelay)
            return
        }
        show(SwiftUI.Text(verbatim: text), for: view, placement: placement)
    }

    /// Shows a card of more than words over `view` after the usual delay; `set` with nil hides it.
    public func show(_ content: some View, for view: NSView, placement: TooltipPlacement = .top) {
        if self.view !== view { id = UUID() }
        self.view = view
        presenter.enter(TooltipRequest(
            id: id,
            anchor: view,
            content: TooltipContent(title: AnyView(content), hotkey: nil, arrow: false, placement: placement),
            openDelay: TooltipMetrics.openDelay,
            closeDelay: TooltipMetrics.closeDelay
        ))
    }

    /// Hides at once, as when the views it serves go away.
    public func hide() {
        view = nil
        presenter.hide()
    }
}
