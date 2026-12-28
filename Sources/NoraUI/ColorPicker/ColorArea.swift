import AppKit
import SwiftUI
import ThemeKit

/// The square of one hue: saturation across, brightness up. The arrow keys move through it by a
/// hundredth, with Shift by a tenth.
struct ColorArea: View {
    let model: ColorPickerModel

    @State private var usedKeys = false
    @FocusState private var focused: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        let colour = model.hsva
        GeometryReader { geometry in
            let size = geometry.size
            ZStack {
                LinearGradient(colors: [HSVA(h: 0, s: 0, v: 1).color, HSVA(h: colour.h, s: 1, v: 1).color], startPoint: .leading, endPoint: .trailing)
                LinearGradient(colors: [HSVA(h: 0, s: 0, v: 0, a: 0).color, HSVA(h: 0, s: 0, v: 0).color], startPoint: .top, endPoint: .bottom)
            }
            .clipShape(shape)
            .overlay(shape.strokeBorder(Color.themed { $0.content.controlHover }, lineWidth: 1))
            .overlay {
                ColorThumb(color: colour.opaque.color)
                    .position(x: size.width * colour.s, y: size.height * (1 - colour.v))
                    .allowsHitTesting(false)
            }
            .contentShape(shape)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { move(to: $0.location, in: size) }
                    .onEnded { drag in
                        move(to: drag.location, in: size)
                        model.commit()
                    }
            )
        }
        .frame(height: 150)
        .onHover { inside in
            if inside { NSCursor.crosshair.push() } else { NSCursor.pop() }
        }
        .overlay {
            shape.inset(by: -3).strokeBorder(Color.themed { $0.content.primary }.opacity(0.4), lineWidth: 2)
                .opacity(focused && usedKeys ? 1 : 0)
                .allowsHitTesting(false)
        }
        .focusable()
        .focused($focused)
        .focusEffectDisabled()
        .onChange(of: focused) { _, now in if !now { usedKeys = false } }
        .onAppear(perform: takeFocus)
        .onChange(of: model.openings) { _, _ in takeFocus() }
        .onKeyPress(keys: [.leftArrow, .rightArrow, .upArrow, .downArrow], action: press)
        .accessibilityElement()
        .accessibilityLabel("Saturation and brightness")
        .accessibilityValue("Saturation \(Int((colour.s * 100).rounded()))%, brightness \(Int((colour.v * 100).rounded()))%")
        .accessibilityAdjustableAction { nudge(s: $0 == .increment ? 0.01 : -0.01, v: 0) }
    }

    private func takeFocus() {
        DispatchQueue.main.async { focused = true }
    }

    private func press(_ press: KeyPress) -> KeyPress.Result {
        usedKeys = true
        let step = press.modifiers.contains(.shift) ? 0.1 : 0.01
        switch press.key {
        case .leftArrow: nudge(s: -step, v: 0)
        case .rightArrow: nudge(s: step, v: 0)
        case .upArrow: nudge(s: 0, v: step)
        default: nudge(s: 0, v: -step)
        }
        return .handled
    }

    private func nudge(s: Double, v: Double) {
        set(s: model.hsva.s + s, v: model.hsva.v + v)
        model.commit()
    }

    private func move(to point: CGPoint, in size: CGSize) {
        focused = true
        set(s: point.x / size.width, v: 1 - point.y / size.height)
    }

    private func set(s: Double, v: Double) {
        let hundredths = { (value: Double) in min(1, max(0, (value * 100).rounded() / 100)) }
        var next = model.hsva
        next.s = hundredths(s)
        next.v = hundredths(v)
        model.update(next)
    }
}
