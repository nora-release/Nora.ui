import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

/// The picker after a row of swatches: the colour picked there, if it is the one chosen, and a
/// button to pick another. Alone, without swatches, it is one swatch that opens the picker.
public struct ColorSwatchesPicker: View {
    let context: ColorSwatchesPickerContext
    let label: String
    /// The colour chosen, when there are no swatches to show it.
    let alone: ColorSwatchesItem?

    public var body: some View {
        if let alone {
            picker(alone.color, presets: context.presets.filter { HSVA.normalized($0) != nil }) {
                ColorSwatchesFace(
                    paint: alone.color.isEmpty ? nil : alone.paint, isEmpty: alone.color.isEmpty, isActive: context.active,
                    shape: context.shape, size: context.size
                ) { _, _ in }
            }
            .accessibilityLabel(label)
            .tooltip(label)
        } else {
            Rectangle()
                .fill(Color.themed { $0.content.controlHover })
                .frame(width: 1, height: context.size * 0.75)
                .padding(.horizontal, 2)
                .accessibilityHidden(true)
            if let value = context.value {
                picker(value) { chip(value) }
                    .accessibilityLabel(value)
                    .accessibilityAddTraits(.isSelected)
            }
            picker(context.value ?? "") { add }
                .accessibilityLabel(label)
                .tooltip(label)
        }
    }

    private func picker(_ value: String, presets: [String] = [], @ViewBuilder label: () -> some View) -> some View {
        // A colour of the theme has no hex to start from.
        ColorPicker(value: .constant(HSVA.normalized(value) ?? ""), presets: presets, onChangeComplete: { context.onChange($0) }, label: label)
            .labelRadius(context.shape.radius(context.size))
    }

    /// A pencil takes the check's place while the pointer is on it: a click edits the colour.
    private func chip(_ value: String) -> some View {
        ColorSwatchesFace(paint: ColorSwatchesItem(value).paint, isActive: true, shape: context.shape, size: context.size) { ink, isHovered in
            ZStack {
                Icon(.tick02, size: .custom(size: 14, strokeWidth: 4), color: ink).opacity(isHovered ? 0 : 1)
                Icon(.pencil, size: .custom(size: 12, strokeWidth: 3), color: ink).opacity(isHovered ? 1 : 0)
            }
            .animation(.easeInOut(duration: 0.15), value: isHovered)
        }
    }

    private var add: some View {
        let hues: [Color] = [
            .hueRed, .hueVolcano, .hueOrange, .hueGold, .hueYellow, .hueLime, .hueGreen,
            .hueCyan, .hueBlue, .hueGeekblue, .huePurple, .hueMagenta, .hueRed,
        ]
        return ColorSwatchesFace(
            paint: AngularGradient(colors: hues, center: .center, angle: .degrees(-90)), isActive: false,
            shape: context.shape, size: context.size
        ) { _, _ in
            Icon(.plus, size: .custom(size: 12, strokeWidth: 3), color: .inkWhite)
        }
    }
}

extension ColorSwatchesShape {
    func radius(_ size: CGFloat) -> CGFloat {
        self == .circle ? size / 2 : min(8, size / 3)
    }
}

/// A swatch's look: its colour, or squares for one that cannot be seen, edged with a hairline, and
/// ringed while the pointer is on it. `mark` is given an ink that shows on the colour.
struct ColorSwatchesFace<Mark: View>: View {
    private let paint: AnyShapeStyle?
    private let ground: Color?
    private let isEmpty: Bool
    private let isActive: Bool
    private let shape: ColorSwatchesShape
    private let size: CGFloat
    private let mark: (Color, Bool) -> Mark

    @State private var isHovered = false
    @Environment(\.self) private var environment

    init(
        paint: Color?, isEmpty: Bool = false, isActive: Bool, shape: ColorSwatchesShape, size: CGFloat,
        @ViewBuilder mark: @escaping (Color, Bool) -> Mark
    ) {
        self.paint = paint.map(AnyShapeStyle.init)
        ground = paint
        self.isEmpty = isEmpty
        self.isActive = isActive
        self.shape = shape
        self.size = size
        self.mark = mark
    }

    init(
        paint: AngularGradient, isActive: Bool, shape: ColorSwatchesShape, size: CGFloat,
        @ViewBuilder mark: @escaping (Color, Bool) -> Mark
    ) {
        self.paint = AnyShapeStyle(paint)
        ground = nil
        isEmpty = false
        self.isActive = isActive
        self.shape = shape
        self.size = size
        self.mark = mark
    }

    var body: some View {
        let outline = RoundedRectangle(cornerRadius: shape.radius(size), style: shape == .circle ? .circular : .continuous)
        ZStack {
            if isEmpty {
                ColorSwatch(hex: "", shape: outline)
            } else {
                Rectangle().fill(Color.themed { $0.content.surface })
                ColorChecker(cell: size / 4)
                if let paint { Rectangle().fill(paint) }
            }
            mark(ink, isHovered)
        }
        .frame(width: size, height: size)
        .clipShape(outline)
        .overlay(outline.strokeBorder(isActive ? Color.themed { $0.content.controlActive } : .themed { $0.content.controlHover }, lineWidth: 1))
        .overlay(outline.inset(by: -2).strokeBorder(Color.textPrimary, lineWidth: 2).opacity(isHovered ? 1 : 0))
        .contentShape(outline)
        .onHover { isHovered = $0 }
    }

    private var ink: Color {
        (ground.map { TagReadable.text(on: $0, in: environment) } ?? .textPrimary).opacity(0.33)
    }
}
