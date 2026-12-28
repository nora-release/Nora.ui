import Foundation

/// One thing the host offers to do with an image, shown as a button over the
/// image on hover and as an item in its menu. What draws it knows only its look;
/// the host decides which images take it and what it does.
public struct ImageAction {
    /// The button's tooltip and the menu item's title.
    public var title: String
    /// SF Symbol for the button.
    public var symbol: String
    /// Shown in place of `title` once the action is done for an image.
    public var doneTitle: String
    /// Whether this image takes the action at all.
    public var isAvailable: @MainActor (MediaAttachment) -> Bool
    /// Whether the action is already done for this image.
    public var isDone: @MainActor (MediaAttachment) -> Bool
    /// Runs the action on the image's local file.
    public var perform: @MainActor (MediaAttachment, URL) async throws -> Void

    public init(
        title: String,
        symbol: String,
        doneTitle: String,
        isAvailable: @escaping @MainActor (MediaAttachment) -> Bool,
        isDone: @escaping @MainActor (MediaAttachment) -> Bool = { _ in false },
        perform: @escaping @MainActor (MediaAttachment, URL) async throws -> Void
    ) {
        self.title = title
        self.symbol = symbol
        self.doneTitle = doneTitle
        self.isAvailable = isAvailable
        self.isDone = isDone
        self.perform = perform
    }
}
