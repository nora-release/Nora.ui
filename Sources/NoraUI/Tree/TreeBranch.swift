import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

/// What every row of a tree needs of it.
struct TreeContext {
    let options: TreeOptions
    let expanded: Set<String>
    let selected: Set<String>
    let checked: Set<String>
    let half: Set<String>
    /// The row the focus ring is on, once the keys are used.
    let ringKey: String?
    let toggle: (TreeDataNode) -> Void
    let pick: (TreeDataNode) -> Void
    let check: (TreeDataNode) -> Void
    let rightClick: ((TreeDataNode) -> Void)?
}

/// A node's row, and under it, while it is open, those of its children.
struct TreeBranch<Title: View>: View {
    let node: TreeDataNode
    let depth: Int
    let isLast: Bool
    let trail: [Bool]
    let context: TreeContext
    let title: (TreeDataNode) -> Title

    @State private var isHovered = false
    @State private var isTitleHovered = false

    private var options: TreeOptions { context.options }
    private var isDisabled: Bool { options.disabled || node.disabled }
    private var isSelected: Bool { context.selected.contains(node.key) }
    private var isOpen: Bool { node.opens && context.expanded.contains(node.key) }
    private var picks: Bool { !isDisabled && node.selectable }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            row
            if node.opens {
                Collapsible(open: isOpen) {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(node.children.enumerated()), id: \.element.key) { index, child in
                            TreeBranch(
                                node: child, depth: depth + 1, isLast: index == node.children.count - 1,
                                trail: trail + [!isLast], context: context, title: title
                            )
                        }
                    }
                }
            }
        }
    }

    private var row: some View {
        HStack(spacing: 0) {
            TreeSwitcher(isOpen: isOpen) { context.toggle(node) }
                .opacity(node.opens ? 1 : 0)
                .allowsHitTesting(node.opens)
                .accessibilityHidden(!node.opens)
            if options.checkable, node.checkable {
                Checkbox(
                    isOn: Binding { context.checked.contains(node.key) } set: { _ in context.check(node) },
                    indeterminate: context.half.contains(node.key), disabled: isDisabled
                )
                .padding(.trailing, 8)
                .accessibilityLabel(node.title)
            }
            if options.showIcon {
                Icon(node.icon ?? (node.opens ? .folder01 : .file01), size: 16, color: isDisabled ? nil : .textSecondary)
                    .padding(.trailing, 6)
            }
            label
        }
        .padding(.leading, CGFloat(depth) * options.indent)
        .frame(maxWidth: .infinity, minHeight: options.size.rowHeight, maxHeight: options.size.rowHeight, alignment: .leading)
        .font(.app(size: 14))
        .foregroundStyle(isDisabled ? Color.themed { $0.content.disabledText } : .textPrimary)
        .background(alignment: .topLeading) {
            if options.showLine, depth > 0 {
                TreeGuide(depth: depth, isLast: isLast, isLeaf: !node.opens, trail: trail, indent: options.indent)
                    .stroke(Color.separatorLine, style: StrokeStyle(lineWidth: 1, lineCap: .round))
            }
        }
        .background { if options.blockNode { wash(lit: isHovered, radius: 8) } }
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.themed { $0.hue.blue }, lineWidth: 2)
                .opacity(context.ringKey == node.key ? 1 : 0)
                .allowsHitTesting(false)
        }
        .contentShape(Rectangle())
        .onHover { inside in
            isHovered = inside
            if options.blockNode { cursor(inside) }
        }
        .modifier(TreePick(isOn: options.blockNode) { context.pick(node) })
        .modifier(TreeRightClick(action: context.rightClick.map { rightClick in { rightClick(node) } }))
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var label: some View {
        title(node)
            .lineLimit(1)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .frame(maxWidth: options.blockNode ? .infinity : nil, alignment: .leading)
            .background { if !options.blockNode { wash(lit: isTitleHovered, radius: 6) } }
            .contentShape(Rectangle())
            .onHover { inside in
                guard !options.blockNode else { return }
                isTitleHovered = inside
                cursor(inside)
            }
            .modifier(TreePick(isOn: !options.blockNode) { context.pick(node) })
    }

    private func wash(lit: Bool, radius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return ZStack {
            shape.fill(Color.themed { $0.content.controlBackground }).opacity(lit && !isSelected && !isDisabled ? 1 : 0)
            shape.fill(Color.themed { $0.content.controlHover }).opacity(isSelected ? 1 : 0)
        }
        .animation(.easeOut(duration: 0.1), value: lit)
    }

    private func cursor(_ inside: Bool) {
        if inside { (picks ? NSCursor.pointingHand : NSCursor.operationNotAllowed).push() } else { NSCursor.pop() }
    }
}

/// The arrow that opens a node.
private struct TreeSwitcher: View {
    let isOpen: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        SwiftUI.Button(action: action) {
            Icon(.chevronRight, size: 14)
                .rotationEffect(.degrees(isOpen ? 90 : 0))
                .animation(CollapsibleMotion.ease, value: isOpen)
                .foregroundStyle(isHovered ? .textPrimary : .textSecondary)
                .frame(width: 24, height: 24)
                .background {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.themed { $0.content.controlHover }).opacity(isHovered ? 1 : 0)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { isHovered = $0 }
        .accessibilityLabel(isOpen ? "Collapse" : "Expand")
    }
}

private struct TreePick: ViewModifier {
    let isOn: Bool
    let action: () -> Void

    func body(content: Content) -> some View {
        if isOn { content.onTapGesture(perform: action) } else { content }
    }
}

private struct TreeRightClick: ViewModifier {
    let action: (() -> Void)?

    func body(content: Content) -> some View {
        if let action { ContextMenuTrigger(onContextMenu: action) { content } } else { content }
    }
}

/// The line that joins a node to its parent, with a rounded elbow, and those of the levels above
/// it that go on.
struct TreeGuide: Shape {
    let depth: Int
    let isLast: Bool
    let isLeaf: Bool
    let trail: [Bool]
    let indent: CGFloat

    func path(in rect: CGRect) -> Path {
        let arc: CGFloat = 6
        let center = { (level: Int) in rect.minX + CGFloat(level) * indent + 12 }
        var path = Path()
        for (level, goesOn) in trail.enumerated() where goesOn && level > 0 {
            path.move(to: CGPoint(x: center(level - 1), y: rect.minY))
            path.addLine(to: CGPoint(x: center(level - 1), y: rect.maxY))
        }
        let x = center(depth - 1)
        if !isLast {
            path.move(to: CGPoint(x: x, y: rect.minY))
            path.addLine(to: CGPoint(x: x, y: rect.maxY))
        }
        path.move(to: CGPoint(x: x, y: isLast ? rect.minY : rect.midY - arc))
        path.addLine(to: CGPoint(x: x, y: rect.midY - arc))
        path.addQuadCurve(to: CGPoint(x: x + arc, y: rect.midY), control: CGPoint(x: x, y: rect.midY))
        // Up to the arrow, or through where a leaf has none.
        path.addLine(to: CGPoint(x: x + indent - (isLeaf ? 2 : 9), y: rect.midY))
        return path
    }
}
