import AppKit
import SwiftUI

/// Says that something failed in an error `Alert` beside the AppKit view it was asked of. It stays
/// until it is closed, Escape is pressed or something else is clicked.
@MainActor
public final class FailurePopup {
    private let presenter = PopupCardPresenter()

    public init() {
        presenter.closesOnHoverEnd = false
    }

    public var isOpen: Bool { presenter.isOpen }

    public func show(_ title: String, description: String? = nil, beside view: NSView, placement: Placement = .bottom) {
        presenter.anchor = view
        presenter.open(
            AnyView(FailureCard(title: title, description: description) { [weak self] in self?.close() }),
            placement: placement,
            gap: 6
        )
        guard presenter.isOpen else { return }
        NSAccessibility.post(
            element: view.window ?? view,
            notification: .announcementRequested,
            userInfo: [
                .announcement: [title, description].compactMap(\.self).joined(separator: ". "),
                .priority: NSAccessibilityPriorityLevel.high.rawValue,
            ]
        )
    }

    public func close() {
        presenter.close()
    }
}

struct FailureCard: View {
    let title: String
    let description: String?
    let close: () -> Void

    var body: some View {
        Alert(title: title, description: description, type: .error, variant: .outlined, closable: true, onClose: close)
            .frame(width: 320)
            .fixedSize(horizontal: false, vertical: true)
            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.themed { $0.window.panel }))
            .shadow(color: Color.themed { $0.ink.black }.opacity(0.12), radius: 8, y: 4)
    }
}
