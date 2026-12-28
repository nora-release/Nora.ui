import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's ColorSwatches (MIT, see LICENSE).

/// One colour of a row of swatches.
public struct ColorSwatchesItem: Hashable, Sendable {
    /// What choosing it gives: hex, or a name of your own with `fill`. Empty is the theme's own
    /// colour, and choosing it gives nil.
    public var color: String
    /// What it is drawn in, for a colour of the theme, which hex cannot follow.
    public var fill: Color?
    /// Its name, shown while the pointer is on it.
    public var title: String?

    public init(_ color: String, fill: Color? = nil, title: String? = nil) {
        self.color = color
        self.fill = fill
        self.title = title
    }

    /// What it is drawn in; nil for one that cannot be seen.
    var paint: Color? {
        if let fill { return fill }
        if color.isEmpty { return .themed { $0.content.primary } }
        let hsva = HSVA(hex: color)
        return hsva.a == 0 ? nil : hsva.color
    }
}

public enum ColorSwatchesShape: String, CaseIterable, Sendable {
    case circle, square
}

/// What a picker of your own in a row of swatches is told, and tells.
public struct ColorSwatchesPickerContext {
    /// Whether the colour chosen is none of the swatches.
    public let active: Bool
    /// That colour; nil while a swatch is chosen.
    public let value: String?
    /// The colour of every swatch.
    public let presets: [String]
    public let shape: ColorSwatchesShape
    public let size: CGFloat
    /// Chooses a colour, as the swatches do.
    public let onChange: (String?) -> Void
}

/// A row of colours to choose one from, and with `enableColorPicker` a picker after them for any
/// other. The colour picked there shows as a swatch of its own, which opens the picker again.
public struct ColorSwatches<Picker: View>: View {
    private let colors: [ColorSwatchesItem]
    private let value: Binding<String?>?
    private let enableColorPicker: Bool
    private let enableColorSwatches: Bool
    private let shape: ColorSwatchesShape
    private let size: CGFloat
    private let gap: CGFloat
    private let customText: String
    private let onChange: ((String?) -> Void)?
    private let renderPicker: (ColorSwatchesPickerContext, ColorSwatchesPicker) -> Picker

    @State private var own: String?

    /// - Parameters:
    ///   - colors: The swatches.
    ///   - value: The colour chosen, kept by you; else it starts at `defaultValue`.
    ///   - enableColorPicker: Shows a picker after the swatches.
    ///   - enableColorSwatches: Shows the swatches; without them the picker is one swatch that offers them.
    ///   - shape: Round or square.
    ///   - size: A swatch's side.
    ///   - gap: The room between them.
    ///   - customText: The picker's name.
    ///   - onChange: Called with the colour chosen.
    ///   - renderPicker: What stands for the picker: a view of your own, or one round the picker it is given.
    public init(
        colors: [ColorSwatchesItem],
        value: Binding<String?>? = nil,
        defaultValue: String? = nil,
        enableColorPicker: Bool = false,
        enableColorSwatches: Bool = true,
        shape: ColorSwatchesShape = .circle,
        size: CGFloat = 24,
        gap: CGFloat = 6,
        customText: String = "Custom",
        onChange: ((String?) -> Void)? = nil,
        @ViewBuilder renderPicker: @escaping (ColorSwatchesPickerContext, ColorSwatchesPicker) -> Picker
    ) {
        self.colors = colors
        self.value = value
        self.enableColorPicker = enableColorPicker
        self.enableColorSwatches = enableColorSwatches
        self.shape = shape
        self.size = size
        self.gap = gap
        self.customText = customText
        self.onChange = onChange
        self.renderPicker = renderPicker
        _own = State(initialValue: defaultValue)
    }

    public var body: some View {
        Flexbox(horizontal: true, align: .center, gap: gap, wrap: .wrap) {
            if enableColorSwatches {
                ForEach(Array(colors.enumerated()), id: \.offset) { _, item in
                    ColorSwatchesButton(
                        item: item, isActive: ColorSwatchesChoice.isActive(item, value: current), shape: shape, size: size
                    ) { choose(item.color) }
                }
            }
            if enableColorPicker {
                let context = context
                renderPicker(context, ColorSwatchesPicker(
                    context: context, label: customText,
                    alone: enableColorSwatches ? nil : colors.first { ColorSwatchesChoice.isActive($0, value: current) } ?? .init(current ?? "", fill: nil)
                ))
            }
        }
    }

    private var current: String? { value == nil ? own : value?.wrappedValue }

    private var context: ColorSwatchesPickerContext {
        let custom = ColorSwatchesChoice.custom(current, among: colors)
        return ColorSwatchesPickerContext(
            active: custom != nil, value: custom, presets: colors.map(\.color), shape: shape, size: size, onChange: choose
        )
    }

    private func choose(_ color: String?) {
        let color = color?.isEmpty == true ? nil : color
        guard color != current else { return }
        if let value { value.wrappedValue = color } else { own = color }
        onChange?(color)
    }
}

extension ColorSwatches where Picker == ColorSwatchesPicker {
    /// A row of swatches, with the built-in picker if there is one.
    public init(
        colors: [ColorSwatchesItem],
        value: Binding<String?>? = nil,
        defaultValue: String? = nil,
        enableColorPicker: Bool = false,
        enableColorSwatches: Bool = true,
        shape: ColorSwatchesShape = .circle,
        size: CGFloat = 24,
        gap: CGFloat = 6,
        customText: String = "Custom",
        onChange: ((String?) -> Void)? = nil
    ) {
        self.init(
            colors: colors, value: value, defaultValue: defaultValue, enableColorPicker: enableColorPicker,
            enableColorSwatches: enableColorSwatches, shape: shape, size: size, gap: gap, customText: customText,
            onChange: onChange, renderPicker: { _, picker in picker }
        )
    }
}

/// Which swatch a colour is, if any; hex is the same in capitals.
enum ColorSwatchesChoice {
    static func isActive(_ item: ColorSwatchesItem, value: String?) -> Bool {
        item.color.lowercased() == (value ?? "").lowercased()
    }

    static func custom(_ value: String?, among colors: [ColorSwatchesItem]) -> String? {
        guard let value, !value.isEmpty, !colors.contains(where: { isActive($0, value: value) }) else { return nil }
        return value
    }
}

/// A swatch to click, with a check while it is the colour chosen.
private struct ColorSwatchesButton: View {
    let item: ColorSwatchesItem
    let isActive: Bool
    let shape: ColorSwatchesShape
    let size: CGFloat
    let action: () -> Void

    var body: some View {
        SwiftUI.Button(action: action) {
            ColorSwatchesFace(paint: item.paint, isActive: isActive, shape: shape, size: size) { ink, _ in
                if isActive {
                    Icon(.tick02, size: .custom(size: 14, strokeWidth: 4), color: ink)
                }
            }
        }
        .buttonStyle(.plain)
        .tooltip(item.title)
        .accessibilityLabel(item.title ?? item.color)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}
