import Hugeicons
import SwiftUI
import ThemeKit

enum DateCardMetrics {
    static let radius: CGFloat = 16
    static let panelWidth: CGFloat = 288
    static let weekPanelWidth: CGFloat = 320
    static let headerHeight: CGFloat = 44
    static let tint = Color.themed { $0.content.controlHover }
    static let wash = Color.themed { $0.content.controlBackground }
    static let line = Color.themed { $0.label.separator }
    /// The ink of what is picked, and of the text on it.
    static let picked = Color.textPrimary
    static let onPicked = Color.themed { $0.content.surface }

    static var vertical: some View { Rectangle().fill(line).frame(width: 1) }
    static var horizontal: some View { Rectangle().fill(line).frame(height: 1) }
}

/// What opens under the field: the presets, one panel or two, the time and the buttons.
struct DatePickerCard: View {
    let model: DatePickerModel
    let card: PopupCardModel

    var body: some View {
        // Read here and handed down, so all of it is drawn anew with what the picker is given next.
        let revision = model.revision
        let setup = model.setup
        let content = HStack(spacing: 0) {
            if !setup.presets.isEmpty { DatePresetList(model: model, revision: revision) }
            VStack(spacing: 0) {
                DatePanels(model: model, revision: revision)
                DateCardFooter(model: model, revision: revision)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        let whole = setup.panelRender?(AnyView(content)) ?? AnyView(content)
        PopoverCard(
            content: whole.clipShape(RoundedRectangle(cornerRadius: DateCardMetrics.radius, style: .continuous)),
            arrow: false, model: card, padding: 0, radius: DateCardMetrics.radius
        )
        .font(.app(size: 14))
    }
}

/// The panels of the mode the card is in, or one of the person's own in its place.
private struct DatePanels: View {
    let model: DatePickerModel
    let revision: Int

    var body: some View {
        let setup = model.setup
        if let own = setup.panels[model.mode] {
            own(DatePickerPanelContext(
                value: model.draft.indices.contains(model.active) ? model.draft[model.active] : nil,
                onHover: { model.hovered = $0 },
                onSelect: { model.choose(model.mode == .time ? $0 : model.value(of: $0), whole: model.mode == setup.picker.panel && !setup.hasTime) }
            ))
        } else if model.mode == .time {
            DateTimePanel(model: model, revision: revision, isAlone: setup.picker == .time)
        } else {
            HStack(spacing: 0) {
                ForEach(0 ..< model.pageCount, id: \.self) { index in
                    if index > 0 { DateCardMetrics.vertical }
                    DatePanel(model: model, index: index, revision: revision)
                }
                if setup.hasTime, model.mode == .date {
                    DateCardMetrics.vertical
                    DateTimePanel(model: model, revision: revision, isAlone: false)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Quick picks beside the panels, as tall as they are.
private struct DatePresetList: View {
    let model: DatePickerModel
    let revision: Int

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let presets = model.setup.presets
        ScrollView(.vertical) {
            VStack(spacing: 2) {
                ForEach(presets.indices, id: \.self) { index in
                    DatePresetRow(label: presets[index].label, isCurrent: model.isCurrent(preset: index)) {
                        model.hover(preset: $0 ? index : nil)
                    } pick: {
                        model.pick(preset: index)
                    }
                }
            }
            .padding(6)
        }
        .scrollIndicators(.never)
        .frame(width: width(presets.map(\.label)))
        // No height of its own: the panels' is given to it.
        .frame(minHeight: 0, idealHeight: 0, maxHeight: .infinity)
        .background(tint)
        .overlay(alignment: .trailing) { DateCardMetrics.vertical }
    }

    private var tint: Color {
        colorScheme == .dark ? .themed { $0.ink.black }.opacity(0.12) : .themed { $0.content.controlBackground }.opacity(0.5)
    }

    private func width(_ labels: [String]) -> CGFloat {
        let font = NSFont.app(ofSize: 13, weight: .medium)
        let widest = labels.map { ($0 as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        return min(max(ceil(widest) + 30, 120), 200)
    }
}

private struct DatePresetRow: View {
    let label: String
    let isCurrent: Bool
    let hover: (Bool) -> Void
    let pick: () -> Void

    @State private var isHovered = false

    var body: some View {
        SwiftUI.Button(action: pick) {
            SwiftUI.Text(verbatim: label)
                .font(.app(size: 13, weight: isCurrent ? .medium : .regular))
                .foregroundStyle(.textPrimary)
                .lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: 20, alignment: .leading)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(shape.fill(DateCardMetrics.tint).opacity(isCurrent ? 1 : 0))
                .background(shape.fill(DateCardMetrics.wash).opacity(isHovered && !isCurrent ? 1 : 0))
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { inside in
            isHovered = inside
            hover(inside)
        }
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 6, style: .continuous) }
}

/// One row: what the person adds at its start, and Today or Now and OK at its end.
private struct DateCardFooter: View {
    let model: DatePickerModel
    let revision: Int

    var body: some View {
        let setup = model.setup
        let extra = setup.extraFooter?(model.mode)
        let showsNow = setup.showNow && !setup.isMultiple
        if extra != nil || showsNow || setup.confirms {
            VStack(spacing: 0) {
                DateCardMetrics.horizontal
                HStack(spacing: 8) {
                    if let extra {
                        extra
                            .font(.app(size: 13))
                            .foregroundStyle(.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if showsNow {
                        DateNowButton(title: setup.hasTime || setup.picker == .time ? setup.locale.now : setup.locale.today, isOn: model.canPickNow, action: model.pickNow)
                            .frame(maxWidth: extra == nil && !setup.confirms ? .infinity : nil)
                    }
                    if setup.confirms {
                        if extra == nil { Spacer(minLength: 0) }
                        if let own = setup.okButton {
                            own(!model.canConfirm, model.confirm)
                        } else {
                            NoraUI.Button(variant: .primary, size: .small, disabled: !model.canConfirm, action: model.confirm) {
                                SwiftUI.Text(verbatim: setup.locale.ok)
                            }
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
        }
    }
}

private struct DateNowButton: View {
    let title: String
    let isOn: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        SwiftUI.Button(action: action) {
            SwiftUI.Text(verbatim: title)
                .font(.app(size: 13))
                .foregroundStyle(isOn ? Color.textPrimary : .textQuaternary)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(shape.fill(DateCardMetrics.wash).opacity(isHovered && isOn ? 1 : 0))
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .disabled(!isOn)
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.15), value: isHovered)
    }
}
