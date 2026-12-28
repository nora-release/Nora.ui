import Hugeicons
import SwiftUI
import ThemeKit

/// How a select's trigger is drawn: its value or tags, its prefix and suffix, and its fill.
extension Select {
    var trigger: some View {
        HStack(spacing: 8) {
            if let prefix = config.prefix {
                icon(prefix, ink: .textSecondary)
            }
            valueView
                .frame(maxWidth: .infinity, alignment: .leading)
            suffix
        }
        .font(.app(size: config.size.fontSize))
        .foregroundStyle(ink)
        .padding(.horizontal, config.size.paddingInline)
        .padding(.vertical, mode == nil ? config.size.paddingBlock : 3)
        .frame(minHeight: config.size.height)
        .background { background }
        .overlay(shape.strokeBorder(stroke, lineWidth: 1))
        .overlay(shape.strokeBorder(Color.themed { $0.status.error }, lineWidth: 1).opacity(formLink?.error == nil ? 0 : 1))
        .shadow(color: config.shadow ? Color.themed { $0.ink.black }.opacity(0.08) : .clear, radius: 3, y: 1)
        .background(SelectAnchor { popup.anchor = $0 })
        .contentShape(shape)
        .onTapGesture {
            guard isInteractive else { return }
            if mode == .tags { tagFieldFocused = true }
            toggle()
        }
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .animation(.easeOut(duration: 0.15), value: model.isOpen)
        .modifier(SelectSpoken(
            label: config.label ?? fieldLabel ?? config.placeholder ?? "", value: values.map(text(for:)).joined(separator: ", "),
            isTyped: mode == .tags, press: { if isInteractive { toggle() } }
        ))
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
    }

    // MARK: Value

    @ViewBuilder private var valueView: some View {
        if mode != nil {
            tags
        } else if let value = values.first {
            if let option = option(for: value), let render = config.labelRender {
                render(option)
            } else {
                SwiftUI.Text(text(for: value)).lineLimit(1).truncationMode(.tail)
            }
        } else {
            SwiftUI.Text(config.placeholder ?? "").lineLimit(1).foregroundStyle(.textPlaceholder)
        }
    }

    private var tags: some View {
        SelectWrapLayout(spacing: 4) {
            ForEach(values, id: \.self) { value in
                tag(value)
            }
            if mode == .tags {
                tagField
            } else if values.isEmpty {
                SwiftUI.Text(config.placeholder ?? "").lineLimit(1).foregroundStyle(.textPlaceholder)
                    .frame(height: 24)
            }
        }
    }

    private func tag(_ value: Value) -> some View {
        HStack(spacing: 4) {
            SwiftUI.Text(text(for: value)).lineLimit(1)
            if isInteractive {
                Icon(.cancel01, size: 10, color: Color.textSecondary)
                    .contentShape(Rectangle().inset(by: -3))
                    .onTapGesture { remove(value) }
            }
        }
        .font(.app(size: 12))
        .foregroundStyle(.textPrimary)
        .padding(.horizontal, 6)
        .frame(height: 22)
        .background(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(Color.themed { $0.content.controlHover })
        )
    }

    private var tagField: some View {
        TextField(
            "",
            text: $model.search,
            prompt: values.isEmpty ? SwiftUI.Text(config.placeholder ?? "").foregroundStyle(.textPlaceholder) : nil
        )
        .textFieldStyle(.plain)
        .font(.app(size: config.size.fontSize))
        .foregroundStyle(.textPrimary)
        .focused($tagFieldFocused)
        .disabled(!isInteractive)
        .frame(minWidth: values.isEmpty ? 160 : 48, minHeight: 24)
        .fixedSize()
        .onSubmit { addTag(model.search) }
        .submitScope()
        .onChange(of: model.search) { _, text in
            guard tagFieldFocused else { return }
            typed(text)
            config.onSearch?(model.search)
            if !model.search.isEmpty, !popup.isShown { show() }
            model.resetHighlight()
        }
    }

    // MARK: Suffix

    private var suffix: some View {
        HStack(spacing: 6) {
            if config.allowClear, isInteractive, !values.isEmpty {
                Icon(.cancelCircle, size: 14, color: Color.textTertiary)
                    .contentShape(Rectangle())
                    .opacity(isHovered ? 1 : 0)
                    .onTapGesture { clear() }
            }
            if config.loading {
                SelectSpinner()
            } else {
                icon(config.suffixIcon ?? .chevronDown, ink: .textSecondary)
                    .rotationEffect(.degrees(model.isOpen && config.suffixIcon == nil ? 180 : 0))
            }
        }
    }

    private func icon(_ icone: Hugeicon, ink: Color) -> some View {
        Icon(icone, size: 14, color: ink)
    }

    // MARK: Colours

    private var resolvedVariant: SelectVariant {
        config.variant ?? (colorScheme == .dark ? .filled : .outlined)
    }

    private var ink: Color {
        if isOff { return .themed { $0.content.disabledText } }
        if config.readOnly { return .textSecondary }
        return .textPrimary
    }

    @ViewBuilder private var background: some View {
        if resolvedVariant == .outlined, !isOff, !config.readOnly {
            CrossfadeFill(shape: shape, tint: .themed { $0.content.controlBackground }, showsTint: model.isOpen)
        } else {
            shape.fill(fill)
        }
    }

    private var fill: Color {
        let fillTertiary = Color.themed { $0.content.controlBackground }
        let fillSecondary = Color.themed { $0.content.controlHover }
        let lit = isInteractive && isHovered
        switch resolvedVariant {
        case .borderless:
            if isOff { return fillTertiary.opacity(0.55) }
            if config.readOnly { return fillTertiary.opacity(0.7) }
            return fillTertiary.opacity(model.isOpen || lit ? 1 : 0)
        case .filled:
            if isOff { return fillTertiary.opacity(0.55) }
            if config.readOnly { return fillTertiary.opacity(0.7) }
            return model.isOpen || lit ? fillSecondary : fillTertiary
        case .outlined:
            let surface = Color.themed { $0.content.surface }
            if isOff { return surface.opacity(0.6) }
            return config.readOnly ? surface.opacity(0.75) : surface
        }
    }

    private var stroke: Color {
        guard resolvedVariant == .outlined else { return .clear }
        return isInteractive && isHovered ? .themed { $0.content.controlActive } : .themed { $0.content.controlHover }
    }
}

extension SelectSize {
    var height: CGFloat {
        switch self {
        case .small: 24
        case .middle: 32
        case .large: 40
        }
    }

    var paddingInline: CGFloat {
        switch self {
        case .small: 8
        case .middle: 11
        case .large: 12
        }
    }

    var paddingBlock: CGFloat {
        switch self {
        case .small: 0
        case .middle: 4
        case .large: 6
        }
    }

    var fontSize: CGFloat {
        switch self {
        case .small: 12
        case .middle: 13
        case .large: 15
        }
    }
}

/// The loader that stands for the chevron while options load.
private struct SelectSpinner: View {
    @State private var isTurning = false

    var body: some View {
        Icon(.loaderCircle, size: 14, color: Color.textSecondary)
            .rotationEffect(.degrees(isTurning ? 360 : 0))
            .onAppear {
                withAnimation(.linear(duration: 1).repeatForever(autoreverses: false)) { isTurning = true }
            }
    }
}

/// Lays tags in rows, wrapping to the next when a row is full.
struct SelectWrapLayout: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let rows = arrange(subviews, width: proposal.width ?? .infinity)
        let width = rows.map(\.width).max() ?? 0
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        var y = bounds.minY
        for row in arrange(subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y + (row.height - size.height) / 2), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = []
        var row = Row()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let added = row.indices.isEmpty ? size.width : row.width + spacing + size.width
            if added > width, !row.indices.isEmpty {
                rows.append(row)
                row = Row()
            }
            row.width = row.indices.isEmpty ? size.width : row.width + spacing + size.width
            row.height = max(row.height, size.height)
            row.indices.append(index)
        }
        if !row.indices.isEmpty { rows.append(row) }
        return rows
    }
}

/// How a select reads out: a button with its name and what is chosen. One that is typed in keeps
/// its parts, the field among them.
private struct SelectSpoken: ViewModifier {
    let label: String
    let value: String
    let isTyped: Bool
    let press: () -> Void

    func body(content: Content) -> some View {
        if isTyped {
            content.accessibilityElement(children: .contain).accessibilityLabel(label)
        } else {
            content
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(label)
                .accessibilityValue(value)
                .accessibilityAction(.default, press)
        }
    }
}
