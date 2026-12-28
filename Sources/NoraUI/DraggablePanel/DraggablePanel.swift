import SwiftUI
import ThemeKit

// After LobeHub UI's DraggablePanel (MIT, see LICENSE). Its class names and
// styles props belong to the web. As there, a drag never makes the panel's content again: only the
// frame around it reads the size. The content is not shrunk 3% as it folds, which views AppKit
// draws, a scroll view among them, cannot follow.

/// A panel at the edge of a view that is resized by dragging its other edge, folded away with the
/// arrow on that edge, or moved with the keys while the edge has the keyboard.
///
/// Put it beside what it goes with, in an `HStack` for a left or right panel and a `VStack` for a
/// top or bottom one, both without spacing:
///
///     HStack(spacing: 0) {
///         DraggablePanel(size: $width, placement: .left, min: 220, max: 380) { sidebar }
///         content.frame(maxWidth: .infinity)
///     }
///
/// The size is the content's; the line at the edge takes a point more.
public struct DraggablePanel<Content: View>: View {
    private let binding: Binding<CGFloat>?
    private let defaultSize: CGFloat
    private let placement: DraggablePanelPlacement
    private let mode: DraggablePanelMode
    private let bounds: DraggablePanelBounds
    private let expand: Binding<Bool>?
    private let expandable: Bool
    private let collapseThreshold: CGFloat?
    private let backgroundColor: Color?
    private let showBorder: Bool
    private let showHandleWhenCollapsed: Bool
    private let showHandleWideArea: Bool
    private let handleLabel: String
    private let handleIdentifier: String?
    private let onExpandChange: ((Bool) -> Void)?
    private let onSizeChange: ((CGFloat, CGFloat) -> Void)?
    private let onSizeDragging: ((CGFloat, CGFloat) -> Void)?
    private let content: Content

    @State private var ownSize: CGFloat
    @State private var ownExpand: Bool
    @State private var model = DraggablePanelModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameters:
    ///   - size: Its width, or height at the top or bottom, when you keep it. A drag writes it as it goes.
    ///   - defaultSize: What a double click on the edge goes back to: 280 across, 180 at the top or bottom unless given.
    ///   - placement: The side it is anchored to; the edge across from it resizes it.
    ///   - mode: Whether it takes its own room or lies over what is beside it.
    ///   - min: The smallest it gets.
    ///   - max: The largest it gets.
    ///   - expand: Whether it is open, when you keep it.
    ///   - defaultExpand: Whether it starts open, when it keeps that itself.
    ///   - expandable: Shows the arrow that folds and unfolds it while it is pointed at.
    ///   - collapseThreshold: A drag below this shows it folded, and folds it when let go there.
    ///   - backgroundColor: What it is filled with: nothing, or the surface colour when it floats, unless given.
    ///   - showBorder: Draws a line at the edge.
    ///   - showHandleWhenCollapsed: Keeps the arrow in sight while it is folded.
    ///   - showHandleWideArea: The edge can be taken hold of 8 points to each side rather than 4.
    ///   - handleLabel: The edge's name for VoiceOver.
    ///   - handleIdentifier: The edge's accessibility identifier.
    ///   - onExpandChange: Called when it folds or unfolds.
    ///   - onSizeChange: Called with the size, and by how much it changed, once a drag ends or a key moved the edge.
    ///   - onSizeDragging: Called with the same as the edge is dragged.
    ///   - content: What is in it.
    public init(
        size: Binding<CGFloat>,
        defaultSize: CGFloat? = nil,
        placement: DraggablePanelPlacement = .right,
        mode: DraggablePanelMode = .fixed,
        min: CGFloat? = nil,
        max: CGFloat? = nil,
        expand: Binding<Bool>? = nil,
        defaultExpand: Bool = true,
        expandable: Bool = true,
        collapseThreshold: CGFloat? = nil,
        backgroundColor: Color? = nil,
        showBorder: Bool = true,
        showHandleWhenCollapsed: Bool = false,
        showHandleWideArea: Bool = true,
        handleLabel: String = "Resize panel",
        handleIdentifier: String? = nil,
        onExpandChange: ((Bool) -> Void)? = nil,
        onSizeChange: ((CGFloat, CGFloat) -> Void)? = nil,
        onSizeDragging: ((CGFloat, CGFloat) -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            binding: size, defaultSize: defaultSize, placement: placement, mode: mode, min: min, max: max,
            expand: expand, defaultExpand: defaultExpand, expandable: expandable, collapseThreshold: collapseThreshold,
            backgroundColor: backgroundColor, showBorder: showBorder, showHandleWhenCollapsed: showHandleWhenCollapsed,
            showHandleWideArea: showHandleWideArea, handleLabel: handleLabel, handleIdentifier: handleIdentifier,
            onExpandChange: onExpandChange, onSizeChange: onSizeChange, onSizeDragging: onSizeDragging, content: content()
        )
    }

    /// A panel that keeps its own size, starting at `defaultSize`.
    public init(
        defaultSize: CGFloat? = nil,
        placement: DraggablePanelPlacement = .right,
        mode: DraggablePanelMode = .fixed,
        min: CGFloat? = nil,
        max: CGFloat? = nil,
        expand: Binding<Bool>? = nil,
        defaultExpand: Bool = true,
        expandable: Bool = true,
        collapseThreshold: CGFloat? = nil,
        backgroundColor: Color? = nil,
        showBorder: Bool = true,
        showHandleWhenCollapsed: Bool = false,
        showHandleWideArea: Bool = true,
        handleLabel: String = "Resize panel",
        handleIdentifier: String? = nil,
        onExpandChange: ((Bool) -> Void)? = nil,
        onSizeChange: ((CGFloat, CGFloat) -> Void)? = nil,
        onSizeDragging: ((CGFloat, CGFloat) -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            binding: nil, defaultSize: defaultSize, placement: placement, mode: mode, min: min, max: max,
            expand: expand, defaultExpand: defaultExpand, expandable: expandable, collapseThreshold: collapseThreshold,
            backgroundColor: backgroundColor, showBorder: showBorder, showHandleWhenCollapsed: showHandleWhenCollapsed,
            showHandleWideArea: showHandleWideArea, handleLabel: handleLabel, handleIdentifier: handleIdentifier,
            onExpandChange: onExpandChange, onSizeChange: onSizeChange, onSizeDragging: onSizeDragging, content: content()
        )
    }

    private init(
        binding: Binding<CGFloat>?, defaultSize: CGFloat?, placement: DraggablePanelPlacement, mode: DraggablePanelMode,
        min: CGFloat?, max: CGFloat?, expand: Binding<Bool>?, defaultExpand: Bool, expandable: Bool, collapseThreshold: CGFloat?,
        backgroundColor: Color?, showBorder: Bool, showHandleWhenCollapsed: Bool, showHandleWideArea: Bool,
        handleLabel: String, handleIdentifier: String?, onExpandChange: ((Bool) -> Void)?,
        onSizeChange: ((CGFloat, CGFloat) -> Void)?, onSizeDragging: ((CGFloat, CGFloat) -> Void)?, content: Content
    ) {
        self.binding = binding
        self.defaultSize = defaultSize ?? DraggablePanelMetrics.defaultSize(placement)
        self.placement = placement
        self.mode = mode
        bounds = DraggablePanelBounds(min: min, max: max)
        self.expand = expand
        self.expandable = expandable
        self.collapseThreshold = collapseThreshold
        self.backgroundColor = backgroundColor
        self.showBorder = showBorder
        self.showHandleWhenCollapsed = showHandleWhenCollapsed
        self.showHandleWideArea = showHandleWideArea
        self.handleLabel = handleLabel
        self.handleIdentifier = handleIdentifier
        self.onExpandChange = onExpandChange
        self.onSizeChange = onSizeChange
        self.onSizeDragging = onSizeDragging
        self.content = content
        _ownSize = State(initialValue: self.defaultSize)
        _ownExpand = State(initialValue: defaultExpand)
    }

    public var body: some View {
        let _ = configure()
        content
            .environment(\.draggablePanel, model)
            .allowsHitTesting(isExpanded)
            .modifier(DraggablePanelFolding(
                model: model, size: size, bounds: bounds, placement: placement, isExpanded: isExpanded,
                background: backgroundColor ?? (mode == .float ? .themed { $0.content.surface } : .clear),
                line: showBorder ? 1 : 0, motion: reduceMotion ? nil : DraggablePanelMotion.fold
            ) {
                DraggablePanelEdge(
                    model: model, placement: placement, isExpanded: isExpanded, expandable: expandable,
                    showBorder: showBorder, showsArrowWhenFolded: showHandleWhenCollapsed,
                    reach: DraggablePanelMetrics.reach(wide: showHandleWideArea)
                )
            })
            .onHover { if expandable { model.isPointed = $0 } }
            // A floating panel asks for no room and spills out of it from its side.
            .frame(
                width: mode == .float && !placement.isVertical ? 0 : nil,
                height: mode == .float && placement.isVertical ? 0 : nil,
                alignment: placement.anchor
            )
            // Half of the edge lies over what is beside the panel, which would otherwise take the pointer.
            .zIndex(1)
    }

    private var size: Binding<CGFloat> { binding ?? $ownSize }

    private var isExpanded: Bool { expand?.wrappedValue ?? ownExpand }

    private func configure() {
        model.sizing = DraggablePanelSizing(placement: placement, bounds: bounds, collapseThreshold: collapseThreshold)
        model.size = size
        model.defaultSize = defaultSize
        model.isExpanded = isExpanded
        model.expandable = expandable
        model.label = handleLabel
        model.identifier = handleIdentifier
        model.animates = !reduceMotion
        model.onSizeChange = onSizeChange
        model.onSizeDragging = onSizeDragging
        model.setExpanded = { [expand, $ownExpand, onExpandChange] next in
            if let expand { expand.wrappedValue = next } else { $ownExpand.wrappedValue = next }
            onExpandChange?(next)
        }
    }
}

/// Gives the content the room it has: its size while the panel is open, none once it is folded.
/// The one view that reads the size.
private struct DraggablePanelFolding<Seam: View>: ViewModifier {
    let model: DraggablePanelModel
    let size: Binding<CGFloat>
    let bounds: DraggablePanelBounds
    let placement: DraggablePanelPlacement
    let isExpanded: Bool
    let background: Color
    let line: CGFloat
    let motion: Animation?
    @ViewBuilder let seam: Seam

    func body(content: Content) -> some View {
        let full = bounds.clamp(size.wrappedValue)
        content
            .modifier(DraggablePanelFold(
                extent: isExpanded && !model.isCollapsing ? full : 0,
                full: full, isExpanded: isExpanded, placement: placement, background: background, line: line, seam: seam
            ))
            .animation(motion, value: isExpanded)
    }
}

/// The panel part of the way folded. The content keeps its own size, held at the panel's side, so
/// folding covers it rather than squeezing it.
private struct DraggablePanelFold<Seam: View>: ViewModifier, Animatable {
    var extent: CGFloat
    let full: CGFloat
    let isExpanded: Bool
    let placement: DraggablePanelPlacement
    let background: Color
    let line: CGFloat
    let seam: Seam

    nonisolated var animatableData: CGFloat {
        get { extent }
        set { extent = newValue }
    }

    func body(content: Content) -> some View {
        let vertical = placement.isVertical
        let extent = max(extent, 0)
        let line = min(line, extent)
        content
            // Folded away, it takes neither the keyboard nor its shortcuts.
            .disabled(extent == 0)
            .frame(width: vertical ? nil : full, height: vertical ? full : nil, alignment: .topLeading)
            .frame(maxWidth: vertical ? .infinity : nil, maxHeight: vertical ? nil : .infinity, alignment: .topLeading)
            .background(background, ignoresSafeAreaEdges: [])
            // What reads the screen takes it for as large as the panel, not as what is in it.
            .contentShape(.accessibility, Rectangle())
            // Hiding it alone does not last: a page around it that says it is not hidden undoes that.
            .accessibilityElement(children: isExpanded ? .contain : .ignore)
            .accessibilityHidden(!isExpanded)
            .frame(width: vertical ? nil : extent, height: vertical ? extent : nil, alignment: placement.anchor)
            .clipShape(DraggablePanelClip(isOn: extent < full))
            .padding(placement.seamEdge, line)
            .overlay(alignment: placement.seam) {
                seam.frame(width: vertical ? nil : line, height: vertical ? line : nil)
            }
    }
}

/// Cuts the content off at the panel's bounds while it is folded or folding, and only then: open,
/// what is in it may reach outside.
private struct DraggablePanelClip: Shape {
    let isOn: Bool

    nonisolated func path(in rect: CGRect) -> Path {
        Path(isOn ? rect : rect.insetBy(dx: -10000, dy: -10000))
    }
}
