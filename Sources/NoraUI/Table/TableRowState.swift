import Observation
import SwiftUI

/// What changes about a row, or a column, as the pointer moves: kept apart from the rows so that
/// only its own cells are drawn again.
@MainActor
@Observable
final class TableLineState {
    var isHovered = false
    /// How far it stands from its place while one is dragged.
    var shift: CGFloat = 0
    var isLifted = false
}

@MainActor
final class TableLineStates<ID: Hashable & SendableMetatype> {
    private var states: [ID: TableLineState] = [:]
    private(set) var hovered: ID?

    func state(_ id: ID) -> TableLineState {
        if let state = states[id] { return state }
        let state = TableLineState()
        states[id] = state
        return state
    }

    func hover(_ id: ID?) {
        guard id != hovered else { return }
        if let hovered { states[hovered]?.isHovered = false }
        if let id { state(id).isHovered = true }
        hovered = id
    }

    /// Moves the line at `from` by `distance`, the others making room for it, and says which one
    /// it is over.
    func drag(_ ids: [ID], frames: [CGRect], from: Int, by distance: CGFloat) -> Int {
        let to = SortableMath.over(middle: frames[from].midY + distance, frames: frames)
        let lifted = state(ids[from])
        if !lifted.isLifted { lifted.isLifted = true }
        lifted.shift = distance
        for index in ids.indices where index != from {
            let shift = SortableMath.shift(index, from: from, to: to, frames: frames, gap: 0)
            let state = state(ids[index])
            if state.shift != shift { withAnimation(SortableModel.makeRoom) { state.shift = shift } }
        }
        return to
    }

    /// Lets the dragged line go to the place it is over, then calls `done`.
    func drop(_ ids: [ID], frames: [CGRect], from: Int, to: Int, done: @escaping () -> Void) {
        withAnimation(SortableModel.settle) {
            state(ids[from]).shift = SortableMath.shift(from, from: from, to: to, frames: frames, gap: 0)
        } completion: {
            done()
            for id in ids {
                self.state(id).shift = 0
                self.state(id).isLifted = false
            }
        }
    }
}

/// How a handle in a row moves it.
struct TableRowDrag {
    let move: (CGFloat) -> Void
    let end: () -> Void
}

extension EnvironmentValues {
    @Entry var tableRowDrag: TableRowDrag?
}

/// A grip that moves the row it is in, for a table with `onReorder`.
public struct TableDragHandle: View {
    @Environment(\.tableRowDrag) private var drag

    public init() {}

    public var body: some View {
        Icon(.dragDropVertical, size: 16, color: .textTertiary)
            .frame(width: 24, height: 24)
            .contentShape(Rectangle())
            .onHover { inside in if inside { NSCursor.openHand.push() } else { NSCursor.pop() } }
            .gesture(
                DragGesture(minimumDistance: 2, coordinateSpace: .global)
                    .onChanged { drag?.move($0.translation.height) }
                    .onEnded { _ in drag?.end() }
            )
            .accessibilityLabel("Move row")
    }
}
