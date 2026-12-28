import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

/// The panel: the colour area, the hue and alpha sliders between the screen's colour picker and the
/// colour it opened with, the colour in numbers, and the swatches.
struct ColorPanel: View {
    let model: ColorPickerModel
    /// Picks a colour from the screen, leaving the panel up meanwhile.
    let pickFromScreen: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            ColorArea(model: model)
            HStack(spacing: 10) {
                EyeDropper(action: pickFromScreen)
                VStack(spacing: 10) {
                    hue
                    if model.alpha { alpha }
                }
                compare
            }
            ColorInputs(model: model)
            if model.shownTab != nil {
                ColorPanelSwatches(model: model)
            }
        }
        .frame(width: 240)
    }

    private var hue: some View {
        let stops = stride(from: 0.0, through: 360, by: 60).map { HSVA(h: $0, s: 1, v: 1).color }
        return Slider(
            value: Binding(get: { model.hsva.h }, set: { hue in change { $0.h = hue } }),
            max: 360, onChangeComplete: { _ in model.commit() }
        )
        .painted(thumb: HSVA(h: model.hsva.h, s: 1, v: 1).color) {
            LinearGradient(colors: stops, startPoint: .leading, endPoint: .trailing)
        }
        .accessibilityLabel("Hue")
    }

    private var alpha: some View {
        let colour = model.hsva.opaque
        return Slider(
            value: Binding(get: { (model.hsva.a * 100).rounded() }, set: { alpha in change { $0.a = alpha / 100 } }),
            onChangeComplete: { _ in model.commit() }
        )
        .painted(thumb: model.hsva.color) {
            LinearGradient(colors: [colour.color.opacity(0), colour.color], startPoint: .leading, endPoint: .trailing)
                .background(ColorChecker())
        }
        .accessibilityLabel("Alpha")
    }

    private func change(_ edit: (inout HSVA) -> Void) {
        var next = model.hsva
        edit(&next)
        model.update(next)
    }

    /// The colour it opened with over the one it is at; the first goes back to it.
    private var compare: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        return VStack(spacing: 0) {
            SwiftUI.Button { model.restore() } label: {
                half(model.original).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .focusable(false)
            .help("Restore original colour")
            .accessibilityLabel("Restore original colour")
            half(model.hex).accessibilityHidden(true)
        }
        .background(ColorChecker())
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color.themed { $0.content.controlHover }, lineWidth: 1).allowsHitTesting(false))
        .frame(width: 28, height: model.alpha ? 30 : 28)
    }

    private func half(_ hex: String) -> some View {
        Rectangle().fill(HSVA(hex: hex).color).opacity(hex.isEmpty ? 0 : 1)
    }
}

private struct EyeDropper: View {
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        SwiftUI.Button(action: action) {
            Icon(.colorPicker, size: 14, color: .textPrimary)
                .frame(width: 28, height: 28)
                .background(shape.fill(isHovered ? Color.themed { $0.content.controlHover } : .themed { $0.content.controlBackground }))
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { isHovered = $0 }
        .help("Pick from screen")
        .accessibilityLabel("Pick from screen")
    }
}

/// The presets and the recent colours, under tabs when there are both.
private struct ColorPanelSwatches: View {
    let model: ColorPickerModel

    var body: some View {
        let tabs = model.tabs
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 2) {
                if tabs.count > 1 {
                    ForEach(tabs, id: \.self, content: tab)
                } else if let only = tabs.first {
                    SwiftUI.Text(only.rawValue).foregroundStyle(.textTertiary).padding(.horizontal, 2)
                }
            }
            .font(.app(size: 11, weight: .medium))
            .frame(minHeight: 22)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 9), spacing: 5) {
                ForEach(model.swatches, id: \.self, content: swatch)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 12)
        .overlay(alignment: .top) {
            Rectangle().fill(Color.themed { $0.label.separator }).frame(height: 1)
        }
    }

    private func tab(_ tab: ColorPickerModel.Tab) -> some View {
        let isShown = model.shownTab == tab
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        return SwiftUI.Button { model.tab = tab } label: {
            SwiftUI.Text(tab.rawValue)
                .foregroundStyle(isShown ? .textPrimary : .textTertiary)
                .padding(.horizontal, 8)
                .frame(height: 22)
                .background(shape.fill(Color.themed { $0.content.controlBackground }).opacity(isShown ? 1 : 0))
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .accessibilityAddTraits(isShown ? .isSelected : [])
    }

    private func swatch(_ hex: String) -> some View {
        let isCurrent = model.isCurrent(hex)
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        return SwiftUI.Button { model.apply(HSVA(hex: hex, fallbackHue: model.hsva.h)) } label: {
            ColorSwatch(hex: hex, shape: shape)
                .aspectRatio(1, contentMode: .fit)
                .background {
                    shape.inset(by: -3.5).fill(HSVA(hex: hex).color).opacity(isCurrent ? 1 : 0)
                    shape.inset(by: -2).fill(Color.themed { $0.window.panel }).opacity(isCurrent ? 1 : 0)
                }
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .animation(.easeOut(duration: 0.12), value: isCurrent)
        .accessibilityLabel(hex)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}
