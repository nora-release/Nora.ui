import AppKit
import MarkdownKit

public extension MarkdownPopups {
    /// Has Markdown views open their menus, errors and pictures as UI's.
    static func useUI() {
        guard presenter == nil else { return }
        presenter = MarkdownPopupPresenter()
    }
}

@MainActor
final class MarkdownPopupPresenter: MarkdownPopupPresenting {
    private let menu = MenuPopup()
    private let failure = FailurePopup()
    private let tooltip = TooltipPopup()
    private let preview = ImagePreview()

    func toggleMenu(_ items: [MarkdownMenuItem], under view: NSView) {
        menu.toggle(items.map(DropdownMenuItem.init), under: view)
    }

    func openMenu(_ items: [MarkdownMenuItem], at event: NSEvent, in view: NSView) {
        menu.open(items.map(DropdownMenuItem.init), at: event, in: view)
    }

    func setTooltip(_ text: String?, for view: NSView) {
        tooltip.set(text, for: view)
    }

    func showFailure(_ title: String, error: any Error, beside view: NSView) {
        failure.show(title, description: error.localizedDescription, beside: view)
    }

    func openPicture(_ picture: MarkdownPicture) {
        preview.open([ImagePreviewItem(picture)])
    }
}

public extension ImagePreviewItem {
    /// A picture in Markdown, growing from the view that shows it.
    @MainActor
    init(_ picture: MarkdownPicture) {
        self.init(
            .provided(ImageProvider(id: picture.id, name: picture.name, data: picture.data)), alt: picture.name,
            thumbnail: picture.view, standIn: picture.view.availableImage,
            objectFit: picture.view.cropsImageToFill ? .cover : .contain
        )
    }
}

extension DropdownMenuItem {
    init(_ item: MarkdownMenuItem) {
        switch item.kind {
        case .action:
            self.init(key: item.id, label: item.title, icon: item.icon, disabled: !item.isEnabled, action: item.perform)
        case .divider:
            self = .divider(item.id)
        case let .submenu(children):
            self = .submenu(key: item.id, label: item.title, icon: item.icon, disabled: !item.isEnabled, children: children.map(Self.init))
        case let .choice(isChosen):
            let perform = item.perform
            self = .checkbox(
                key: item.id, label: item.title, icon: item.icon, checked: isChosen,
                disabled: !item.isEnabled, closeOnClick: true
            ) { _ in perform() }
        }
    }
}
