import AppKit

/// Whether the pointer is over a view, for the views of the timeline that change as it is.
///
/// A tracker keeps its view's tracking area, takes the enter and exit events the view forwards to
/// it, and also reads the pointer's position: AppKit sends no exit to a view that scrolls out from under a still pointer,
/// or that the table takes away for reuse while the pointer is over it, so a view that only counted
/// events kept its hover and showed it wherever it appeared next. The tracker reads the pointer
/// whenever its view updates its tracking areas, and `refresh(within:)` reads it for every tracker
/// in a view once scrolling stops.
@MainActor
public final class MarkdownHoverTracker {
    /// The part of the view the pointer hovers.
    public enum Region {
        /// What can be seen of the view.
        case visible
        /// A rect of the view's own choosing, read again each time the tracking areas update.
        case rect(@MainActor (NSView) -> NSRect)
    }

    public private(set) var isHovered = false
    private weak var view: NSView?
    private let region: Region
    private let activeAlways: Bool
    private let updatesCursor: Bool
    /// Called with the new hover state, and whether a pointer event changed it rather than a read
    /// of where the pointer is, which views show without animation.
    private let onChange: (_ isHovered: Bool, _ animated: Bool) -> Void
    private var area: NSTrackingArea?

    private static let live = NSHashTable<MarkdownHoverTracker>.weakObjects()

    /// - Parameters:
    ///   - activeAlways: Tracks in any window, not only the key one, as a panel's controls do.
    ///   - updatesCursor: Sends the view `cursorUpdate(with:)`, for a view that sets its own cursor.
    public init(view: NSView, region: Region = .visible, activeAlways: Bool = false, updatesCursor: Bool = false,
         onChange: @escaping (_ isHovered: Bool, _ animated: Bool) -> Void)
    {
        self.view = view
        self.region = region
        self.activeAlways = activeAlways
        self.updatesCursor = updatesCursor
        self.onChange = onChange
        Self.live.add(self)
    }

    /// Replaces the view's tracking area and reads the pointer; call it from the view's
    /// `updateTrackingAreas`.
    public func updateTrackingArea() {
        guard let view else { return }
        if let area { view.removeTrackingArea(area) }
        var options: NSTrackingArea.Options = [.mouseEnteredAndExited, activeAlways ? .activeAlways : .activeInKeyWindow]
        if updatesCursor { options.insert(.cursorUpdate) }
        let rect: NSRect
        switch region {
        case .visible:
            options.insert(.inVisibleRect)
            rect = .zero
        case let .rect(provide):
            rect = provide(view)
        }
        let area = NSTrackingArea(rect: rect, options: options, owner: view)
        view.addTrackingArea(area)
        self.area = area
        readPointer()
    }

    /// Takes the hover state from where the pointer is now.
    func readPointer() {
        set(isPointerInside, animated: false)
    }

    /// Clears the hover, as when the view leaves its window.
    public func reset() {
        set(false, animated: false)
    }

    /// Has every tracker of a view inside `root` read the pointer.
    public static func refresh(within root: NSView) {
        for tracker in live.allObjects {
            guard let view = tracker.view, view.window != nil, view.isDescendant(of: root) else { continue }
            tracker.readPointer()
        }
    }

    /// The pointer entered the view; call it from the view's `mouseEntered(with:)`.
    public func mouseEntered() { set(true, animated: true) }

    /// The pointer left the view; call it from the view's `mouseExited(with:)`.
    public func mouseExited() { set(false, animated: true) }

    private var isPointerInside: Bool {
        guard let view, let window = view.window, activeAlways || window.isKeyWindow, !view.isHiddenOrHasHiddenAncestor else {
            return false
        }
        let point = view.convert(window.mouseLocationOutsideOfEventStream, from: nil)
        switch region {
        case .visible: return view.visibleRect.contains(point)
        case let .rect(provide): return provide(view).contains(point)
        }
    }

    private func set(_ hovered: Bool, animated: Bool) {
        guard hovered != isHovered else { return }
        isHovered = hovered
        onChange(hovered, animated)
    }
}
