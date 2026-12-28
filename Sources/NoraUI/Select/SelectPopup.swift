import Hugeicons
import SwiftUI
import ThemeKit

/// The popup's card: the search field when it searches there, and the options.
struct SelectPopup<Value: Hashable & Sendable>: View {
    @Bindable var model: SelectModel<Value>
    /// Where the list starts scrolled, so the selected option sits where it should.
    let initialScroll: (value: Value, anchor: UnitPoint)?

    @State private var isShown = false
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            if model.searchInPopup {
                searchField
            }
            list
        }
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.themed { $0.window.toastBackground })
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.themed { $0.window.toastStroke }, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .shadow(color: Color.themed { $0.ink.black }.opacity(0.14), radius: 12, y: 6)
        .shadow(color: Color.themed { $0.ink.black }.opacity(0.06), radius: 2, y: 1)
        .opacity(isShown ? 1 : 0)
        .onAppear {
            withAnimation(.easeOut(duration: 0.15)) { isShown = true }
            searchFocused = model.searchInPopup
        }
    }

    private var searchField: some View {
        HStack(spacing: 4) {
            Icon(.search01, size: 14, color: Color.textTertiary)
            TextField("Search", text: $model.search)
                .textFieldStyle(.plain)
                .font(.app(size: 13))
                .foregroundStyle(.textPrimary)
                .focused($searchFocused)
                .padding(.horizontal, 4)
        }
        .padding(.horizontal, 12)
        .frame(height: SelectMetrics.searchHeight - 1)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.themed { $0.content.controlHover }).frame(height: 1)
        }
        .frame(height: SelectMetrics.searchHeight, alignment: .top)
        .onChange(of: model.search) { _, text in
            model.resetHighlight()
            model.searchChanged(text)
        }
    }

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    let rows = model.rows
                    if rows.isEmpty {
                        SwiftUI.Text("No results")
                            .font(.app(size: 13).italic())
                            .foregroundStyle(.textTertiary)
                            .padding(.horizontal, 12)
                            .frame(maxWidth: .infinity, minHeight: SelectMetrics.emptyHeight, alignment: .leading)
                    }
                    ForEach(rows) { row in
                        switch row {
                        case let .groupLabel(label, isFirst):
                            groupLabel(label, isFirst: isFirst)
                        case let .option(option, index):
                            SelectOptionRow(model: model, option: option, index: index)
                        }
                    }
                }
                .padding(.horizontal, SelectMetrics.popupPadding)
                .padding(.top, SelectMetrics.popupPadding + (model.searchInPopup ? SelectMetrics.gap : 0))
                .padding(.bottom, SelectMetrics.popupPadding)
            }
            .scrollIndicators(.automatic)
            .onAppear {
                guard let initialScroll else { return }
                DispatchQueue.main.async { proxy.scrollTo(AnyHashable(initialScroll.value), anchor: initialScroll.anchor) }
            }
            .onChange(of: model.keyboardTarget) { _, value in
                guard let value else { return }
                proxy.scrollTo(AnyHashable(value))
            }
        }
    }

    private func groupLabel(_ label: String, isFirst: Bool) -> some View {
        SwiftUI.Text(label.uppercased())
            .font(.app(size: 10, weight: .semibold))
            .tracking(0.6)
            .foregroundStyle(.textTertiary)
            .padding(.horizontal, 12)
            .padding(.top, isFirst ? 4 : 8)
            .padding(.bottom, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: isFirst ? SelectMetrics.firstGroupLabelHeight : SelectMetrics.groupLabelHeight, alignment: .bottom)
    }
}

/// One option in the popup. The check's slot is kept whether or not the option is selected, so
/// text after the label lines up either way.
private struct SelectOptionRow<Value: Hashable & Sendable>: View {
    let model: SelectModel<Value>
    let option: SelectOption<Value>
    let index: Int

    @State private var isPressed = false

    var body: some View {
        let isSelected = model.isSelected(option.value)
        let isHighlighted = model.highlighted == option.value && !option.disabled
        HStack(spacing: 0) {
            label(isSelected: isSelected)
                .frame(maxWidth: .infinity, alignment: .leading)
            if model.indicator == .check {
                Icon(.tick02, size: 14, color: Color.textPrimary)
                    .padding(.leading, 8)
                    .opacity(isSelected ? 1 : 0)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: SelectMetrics.optionHeight)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(fill(isHighlighted: isHighlighted))
        )
        .contentShape(Rectangle())
        .onHover { inside in
            if inside, !option.disabled { model.highlighted = option.value }
        }
        .onTapGesture {
            guard !option.disabled else { return }
            model.choose(option.value)
        }
        .animation(.easeOut(duration: 0.15), value: isHighlighted)
    }

    @ViewBuilder private func label(isSelected: Bool) -> some View {
        Group {
            if let render = model.optionRender {
                render(option, SelectOptionRenderInfo(index: index))
            } else if let content = option.content {
                content
            } else {
                SwiftUI.Text(option.label).lineLimit(1).truncationMode(.tail)
            }
        }
        .font(.app(size: 13, weight: model.indicator == .bold && isSelected ? .semibold : .regular))
        .foregroundStyle(option.disabled ? Color.themed { $0.content.disabledText } : .textPrimary)
    }

    private func fill(isHighlighted: Bool) -> Color {
        .themed { $0.content.controlBackground }.opacity(isHighlighted ? 1 : 0)
    }
}
