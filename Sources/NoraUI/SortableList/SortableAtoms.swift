import Hugeicons
import SwiftUI

/// A row of a `SortableList`.
public struct SortableItem<Content: View>: View {
    private let variant: BlockVariant
    private let content: Content

    /// - Parameter variant: Filled, outlined, or nothing behind it.
    public init(variant: BlockVariant = .borderless, @ViewBuilder content: () -> Content) {
        self.variant = variant
        self.content = content()
    }

    public var body: some View {
        HStack(spacing: 4) { content }
            .padding(.vertical, variant == .borderless ? 0 : 4)
            .padding(.leading, variant == .borderless ? 0 : 4)
            .padding(.trailing, variant == .borderless ? 0 : 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .clipShape(RoundedRectangle(cornerRadius: BlockSurface.radius, style: .continuous))
            .background { BlockSurface(variant: variant, lit: false, hoverWash: false, glass: false, shadow: false) }
    }
}

/// Moves the row it is in: drag it, or with it focused press Space to pick the row up, the arrows
/// to move it, Space again to drop it and Escape to put it back.
public struct SortableDragHandle: View {
    private let icon: Hugeicon
    private let size: ActionIconSize

    @Environment(\.sortableTarget) private var target
    @GestureState private var isHeld = false
    /// This press has picked its row up. Once Escape puts that back, the rest of the drag does nothing.
    @State private var hasStarted = false
    @FocusState private var isFocused: Bool
    @State private var cursor = SortableCursor()

    public init(icon: Hugeicon = .dragDropVertical, size: ActionIconSize = .small) {
        self.icon = icon
        self.size = size
    }

    public var body: some View {
        ActionIcon(icon: icon, size: size)
            .focusable(false)
            // Over the button, whose press would take the drag.
            .overlay { Color.clear.contentShape(Rectangle()).gesture(drag).onHover { cursor.isInside = $0 } }
            .focusable(target != nil, interactions: .activate)
            .focused($isFocused)
            .onKeyPress(keys: [.space, .return]) { _ in
                guard let target else { return .ignored }
                target.model.toggleCarried(target.id)
                return .handled
            }
            .onKeyPress(.upArrow) { carry(-1) }
            .onKeyPress(.downArrow) { carry(1) }
            .onKeyPress(.escape) {
                guard let target, target.model.phase == .carriedByKeys else { return .ignored }
                target.model.cancel()
                return .handled
            }
            .onChange(of: isFocused) { _, isFocused in
                if !isFocused, let target, target.model.phase == .carriedByKeys, target.model.active == target.id { target.model.cancel() }
            }
            .onChange(of: isHeld) { _, isHeld in
                cursor.isHeld = isHeld
                if !isHeld { hasStarted = false }
                // A drag the system took away ends without saying so.
                if !isHeld, let target, target.model.phase == .dragging, target.model.active == target.id { target.model.cancel() }
            }
            .onDisappear { cursor.leave() }
            .accessibilityElement()
            .accessibilityLabel("Reorder")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(named: "Move up") { step(-1) }
            .accessibilityAction(named: "Move down") { step(1) }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 2, coordinateSpace: .named(SortableSpace.list))
            .updating($isHeld) { _, isHeld, _ in isHeld = true }
            .onChanged { value in
                guard let target, !hasStarted || (target.model.phase == .dragging && target.model.active == target.id) else { return }
                hasStarted = true
                target.model.drag(target.id, start: value.startLocation.y, y: value.location.y)
            }
            .onEnded { _ in
                if let target, target.model.phase == .dragging, target.model.active == target.id { target.model.drop() }
            }
    }

    private func carry(_ by: Int) -> KeyPress.Result {
        target?.model.carry(by: by) == true ? .handled : .ignored
    }

    private func step(_ by: Int) {
        guard let target, !target.model.isMoving else { return }
        target.model.toggleCarried(target.id)
        _ = target.model.carry(by: by)
        target.model.drop()
    }
}

/// The hand over a handle: open, and closed while it holds a row, wherever the pointer goes.
@MainActor
private final class SortableCursor {
    private var shown: NSCursor?

    var isInside = false { didSet { update() } }
    var isHeld = false { didSet { update() } }

    func leave() { (isInside, isHeld) = (false, false) }

    private func update() {
        let next: NSCursor? = isHeld ? .closedHand : isInside ? .openHand : nil
        guard next !== shown else { return }
        if shown != nil { NSCursor.pop() }
        next?.push()
        shown = next
    }
}
