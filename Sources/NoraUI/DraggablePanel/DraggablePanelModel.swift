import SwiftUI

/// What a panel's edge does to it, for the views that draw it.
///
/// The size is here only for the edge to work with, and is not observed: it changes with every
/// frame of a drag, and each view that read it would be made again.
@MainActor
@Observable
final class DraggablePanelModel {
    private(set) var isDragging = false
    /// The drag has taken the edge below the threshold: the panel shows folded, and folds when let go.
    private(set) var isCollapsing = false
    /// The pointer is over the panel or its edge.
    var isPointed = false
    var isEdgePointed = false
    var isEdgeFocused = false

    @ObservationIgnored var sizing = DraggablePanelSizing(placement: .right, bounds: DraggablePanelBounds(min: nil, max: nil))
    @ObservationIgnored var size = Binding.constant(CGFloat(0))
    @ObservationIgnored var defaultSize: CGFloat = 0
    @ObservationIgnored var isExpanded = true
    @ObservationIgnored var expandable = true
    @ObservationIgnored var label = ""
    @ObservationIgnored var identifier: String?
    @ObservationIgnored var animates = true
    @ObservationIgnored var setExpanded: (Bool) -> Void = { _ in }
    @ObservationIgnored var onSizeChange: ((CGFloat, CGFloat) -> Void)?
    @ObservationIgnored var onSizeDragging: ((CGFloat, CGFloat) -> Void)?

    @ObservationIgnored private var dragStart: CGFloat = 0

    /// The size it has open, within its bounds.
    var openSize: CGFloat { sizing.bounds.clamp(size.wrappedValue) }

    // MARK: - Dragging

    func startDrag() {
        guard !isDragging else { return }
        dragStart = openSize
        isDragging = true
    }

    /// The edge is `offset` right of where it was taken hold of, or below it.
    func moveDrag(by offset: CGFloat) {
        guard isDragging else { return }
        let next = sizing.size(from: dragStart, draggedBy: offset)
        if isCollapsing != (next == nil) { isCollapsing = next == nil }
        write(next ?? dragStart)
        onSizeDragging?(size.wrappedValue, size.wrappedValue - dragStart)
    }

    func endDrag() {
        guard isDragging else { return }
        let collapses = isCollapsing
        if collapses { setExpanded(false) }
        stopDrag()
        onSizeChange?(size.wrappedValue, size.wrappedValue - dragStart)
    }

    /// Escape, or the panel leaving the window: the size goes back to what it was.
    func cancelDrag() {
        guard isDragging else { return }
        write(dragStart)
        stopDrag()
    }

    private func stopDrag() {
        isCollapsing = false
        isDragging = false
    }

    // MARK: - The rest

    func toggle() {
        guard expandable else { return }
        setExpanded(!isExpanded)
    }

    /// Back to the default size, open.
    func reset() {
        if !isExpanded { setExpanded(true) }
        change(to: sizing.bounds.clamp(defaultSize), animated: true)
    }

    func press(_ key: DraggablePanelKey, shift: Bool) -> Bool {
        guard let next = sizing.size(from: openSize, pressing: key, shift: shift) else { return false }
        change(to: next, animated: true)
        return true
    }

    func nudge(by amount: CGFloat) {
        change(to: sizing.bounds.clamp(openSize + amount), animated: false)
    }

    private func change(to next: CGFloat, animated: Bool) {
        let previous = openSize
        withAnimation(animated && animates ? DraggablePanelMotion.fold : nil) { write(next) }
        onSizeChange?(next, next - previous)
    }

    private func write(_ next: CGFloat) {
        guard next != size.wrappedValue else { return }
        size.wrappedValue = next
    }
}

extension EnvironmentValues {
    /// The panel a view is in, which its header folds.
    @Entry var draggablePanel: DraggablePanelModel?
}
