import AppKit
import Hugeicons

/// A row of a menu a Markdown view opens, such as an image's or a diagram's export formats.
public struct MarkdownMenuItem {
    public enum Kind {
        case action
        case divider
        case submenu([MarkdownMenuItem])
        /// One of several to choose from, with a check while it is the chosen one.
        case choice(isChosen: Bool)
    }

    public let id: String
    public let kind: Kind
    public let title: String
    public let icon: Hugeicon?
    public let isEnabled: Bool
    public let perform: @MainActor @Sendable () -> Void

    public init(
        id: String,
        kind: Kind = .action,
        title: String,
        icon: Hugeicon? = nil,
        isEnabled: Bool = true,
        perform: @escaping @MainActor @Sendable () -> Void = {}
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.icon = icon
        self.isEnabled = isEnabled
        self.perform = perform
    }

    static func divider(_ id: String) -> Self {
        Self(id: id, kind: .divider, title: "")
    }
}

/// A picture a Markdown view shows, for the viewer that opens it large.
public struct MarkdownPicture {
    public let id: String
    public let name: String
    /// The view it opens from.
    public let view: MarkdownMediaView
    public let data: @Sendable () async throws -> Data
}

/// Draws the menus, errors and picture viewer Markdown views open, which they cannot themselves: the UI library
/// that draws them is built on this one.
@MainActor
public protocol MarkdownPopupPresenting: AnyObject {
    /// Opens `items` under `view`, a button, or closes them when they are open there.
    func toggleMenu(_ items: [MarkdownMenuItem], under view: NSView)
    /// Opens `items` where `view` was right-clicked.
    func openMenu(_ items: [MarkdownMenuItem], at event: NSEvent, in view: NSView)
    /// Shows `text` beside `view` once the pointer has rested on it, or nothing once it has left.
    func setTooltip(_ text: String?, for view: NSView)
    /// Says beside `view` that what it was asked for failed.
    func showFailure(_ title: String, error: any Error, beside view: NSView)
    /// Shows `picture` large, over its window.
    func openPicture(_ picture: MarkdownPicture)
}

@MainActor
public enum MarkdownPopups {
    /// Set by the UI library before it, or a view built on it, shows Markdown.
    public static var presenter: (any MarkdownPopupPresenting)?
}

public extension NSEvent {
    /// A right-click, or a click with Control held, both of which ask for a context menu.
    var isContextClick: Bool {
        type == .rightMouseDown || (type == .leftMouseDown && modifierFlags.contains(.control))
    }
}
