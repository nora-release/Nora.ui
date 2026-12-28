import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

enum ComboboxMetrics {
    static let row: CGFloat = 34
    static let padding: CGFloat = 4
    static let maxListHeight: CGFloat = 288
    static let minWidth: CGFloat = 208
    static let gap: CGFloat = 4
    static let search: CGFloat = 32
    static let empty: CGFloat = 56

    static func listHeight(rows: Int) -> CGFloat {
        min(CGFloat(rows) * row + padding * 2, maxListHeight)
    }
}

/// The card: a search field over the choices that match it, as tall as they need.
struct ComboboxPopup: View {
    @Bindable var model: ComboboxModel
    @FocusState private var searching: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        VStack(spacing: 0) {
            search
                .padding([.horizontal, .top], ComboboxMetrics.padding)
            let visible = model.visible
            if visible.isEmpty {
                SwiftUI.Text(verbatim: model.texts.empty)
                    .font(.app(size: 12))
                    .foregroundStyle(.textTertiary)
                    .frame(height: ComboboxMetrics.empty)
            } else {
                list(visible)
            }
        }
        .padding(ComboboxMetrics.padding)
        .frame(width: model.width)
        .background(shape.fill(Color.themed { $0.window.toastBackground }))
        .overlay(shape.strokeBorder(Color.themed { $0.window.toastStroke }, lineWidth: 1))
        .clipShape(shape)
        .shadow(color: Color.themed { $0.ink.black }.opacity(0.14), radius: 12, y: 6)
        .shadow(color: Color.themed { $0.ink.black }.opacity(0.06), radius: 2, y: 1)
    }

    private var search: some View {
        HStack(spacing: 6) {
            Icon(.search01, size: 16, color: .textTertiary)
            TextField("", text: $model.query, prompt: inputPrompt(model.texts.search))
                .textFieldStyle(.plain)
                .labelsHidden()
                .font(.app(size: 14))
                .foregroundStyle(.textPrimary)
                .focused($searching)
                .accessibilityLabel(model.texts.search)
        }
        .padding(.horizontal, 8)
        .frame(height: ComboboxMetrics.search)
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.themed { $0.content.controlActive }, lineWidth: 1)
        }
        .contentShape(Rectangle())
        .onTapGesture { searching = true }
        .onAppear { DispatchQueue.main.async { searching = true } }
    }

    private func list(_ visible: [ComboboxOption]) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(visible) { ComboboxRow(model: model, option: $0) }
                }
                .padding(ComboboxMetrics.padding)
            }
            .onChange(of: model.keyboardTarget) { _, value in
                if let value { proxy.scrollTo(value) }
            }
        }
        .frame(height: ComboboxMetrics.listHeight(rows: visible.count))
    }
}

private struct ComboboxRow: View {
    let model: ComboboxModel
    let option: ComboboxOption

    var body: some View {
        let isPicked = model.current == option.value
        let isActive = model.active == option.value && !option.disabled
        HStack(spacing: 8) {
            ComboboxLabel(option: option).frame(maxWidth: .infinity, alignment: .leading)
            Icon(.tick02, size: 16).opacity(isPicked ? 1 : 0)
        }
        .font(.app(size: 14))
        .foregroundStyle(.textPrimary)
        .padding(.horizontal, 8)
        .frame(height: ComboboxMetrics.row)
        .background {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.themed { $0.content.controlBackground }.opacity(isActive ? 1 : 0))
        }
        .opacity(option.disabled ? 0.5 : 1)
        .contentShape(Rectangle())
        .onContinuousHover { phase in
            if case .active = phase { model.pointed(at: option, pointer: NSEvent.mouseLocation) }
        }
        .onTapGesture { if !option.disabled { model.pick(option) } }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isPicked ? [.isButton, .isSelected] : .isButton)
    }
}

struct ComboboxLabel: View {
    let option: ComboboxOption

    var body: some View {
        if let content = option.content {
            content
        } else {
            SwiftUI.Text(verbatim: option.label).lineLimit(1).truncationMode(.tail)
        }
    }
}
