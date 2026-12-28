import Hugeicons
import SwiftUI
import ThemeKit

/// Where things are on the clock's face, and what a point of it stands for.
enum DateClockFace {
    static let side: CGFloat = 224
    static let outer: CGFloat = 88
    static let inner: CGFloat = 58

    static func position(_ angle: Double, _ radius: CGFloat) -> CGPoint {
        let turn = angle * .pi / 180
        return CGPoint(x: side / 2 + radius * sin(turn), y: side / 2 - radius * cos(turn))
    }

    /// The angle of a point from twelve o'clock, and how far it is from the middle.
    static func polar(_ point: CGPoint) -> (angle: Double, distance: CGFloat) {
        let x = point.x - side / 2, y = point.y - side / 2
        let angle = atan2(x, -y) * 180 / .pi
        return ((angle + 360).truncatingRemainder(dividingBy: 360), hypot(x, y))
    }

    /// The hour at a point. A 24-hour clock has the hours after noon, and midnight, on its inner ring.
    static func hour(at point: CGPoint, use12Hours: Bool, afternoon: Bool) -> Int {
        let (angle, distance) = polar(point)
        let step = Int((angle / 30).rounded()) % 12
        if use12Hours { return step + (afternoon ? 12 : 0) }
        if distance < (outer + inner) / 2 { return step == 0 ? 0 : step + 12 }
        return step == 0 ? 12 : step
    }

    /// The minute on offer nearest to a point, round past the hour.
    static func minute(at point: CGPoint, of values: [Int]) -> Int? {
        let target = Int((polar(point).angle / 6).rounded()) % 60
        return values.min { distance($0, target) < distance($1, target) }
    }

    private static func distance(_ a: Int, _ b: Int) -> Int {
        let apart = abs(a - b) % 60
        return min(apart, 60 - apart)
    }
}

/// The time on a clock face: the hour, then the minute, picked round the dial; seconds are stepped above it.
struct DateClock: View {
    let model: DatePickerModel
    let revision: Int

    @State private var wheel = InputWheelMonitor()

    var body: some View {
        VStack(spacing: 0) {
            header
                .frame(minHeight: 28)
                .padding(.top, 12)
                .padding(.bottom, 4)
                .padding(.horizontal, 12)
            DateClockDial(model: model, revision: revision)
                .id(model.clockUnit)
                .padding(.top, 8)
                .padding(.bottom, 14)
                .padding(.horizontal, 14)
        }
    }

    private var header: some View {
        let columns = model.setup.columns
        let time = model.timeOfDay
        return HStack(spacing: 2) {
            if columns.units.contains(.hour) {
                segment(.hour, time.map { DateTimeColumns.pad(columns.use12Hours ? ($0.hour + 11) % 12 + 1 : $0.hour) })
            }
            if columns.units.contains(.hour), columns.units.contains(.minute) { colon }
            if columns.units.contains(.minute) {
                segment(.minute, time.map { DateTimeColumns.pad($0.minute) })
            }
            if columns.units.contains(.second) {
                colon
                seconds(time)
            }
            if columns.use12Hours {
                VStack(spacing: 2) {
                    ForEach(model.options(.meridiem), id: \.value) { option in
                        DateClockSegment(
                            title: option.label, size: 11, weight: .medium, isOn: time?[.meridiem] == option.value
                        ) { model.pick(.meridiem, option.value) }
                            .disabled(option.disabled)
                            .opacity(option.disabled ? 0.4 : 1)
                    }
                }
                .padding(.leading, 6)
            }
        }
    }

    private func segment(_ unit: DatePickerTimeUnit, _ text: String?) -> some View {
        DateClockSegment(title: text ?? "--", size: 22, weight: .regular, isOn: model.clockUnit == unit) { model.clockUnit = unit }
            .accessibilityLabel(unit == .hour ? "Hours" : "Minutes")
            .accessibilityValue(text ?? "")
    }

    private var colon: some View {
        SwiftUI.Text(":").font(.app(size: 22)).foregroundStyle(.textQuaternary)
    }

    private func seconds(_ time: TimeOfDay?) -> some View {
        VStack(spacing: 0) {
            DateClockStep(icon: .chevronUp, name: "Next second") { model.step(.second, by: 1) }
            SwiftUI.Text(verbatim: time.map { DateTimeColumns.pad($0.second) } ?? "--")
                .font(.app(size: 15))
                .monospacedDigit()
                .foregroundStyle(.textSecondary)
                .frame(width: 24)
                .contentShape(Rectangle())
                .onHover { inside in
                    if inside { wheel.start { model.step(.second, by: $0) } } else { wheel.stop() }
                }
                .accessibilityLabel("Seconds")
            DateClockStep(icon: .chevronDown, name: "Previous second") { model.step(.second, by: -1) }
        }
        .onDisappear { wheel.stop() }
    }
}

private struct DateClockSegment: View {
    let title: String
    let size: CGFloat
    let weight: Font.Weight
    let isOn: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        SwiftUI.Button(action: action) {
            SwiftUI.Text(verbatim: title)
                .font(.app(size: size, weight: weight))
                .monospacedDigit()
                .foregroundStyle(isOn || isHovered ? Color.textPrimary : .textTertiary)
                .padding(.horizontal, 6)
                .padding(.vertical, size > 12 ? 2 : 1)
                .background(shape.fill(DateCardMetrics.wash).opacity(isOn ? 1 : 0))
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.15), value: isOn)
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

private struct DateClockStep: View {
    let icon: Hugeicon
    let name: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 4, style: .continuous)
        SwiftUI.Button(action: action) {
            Icon(icon, size: 12, color: isHovered ? .textPrimary : .textTertiary)
                .frame(width: 24, height: 14)
                .background(shape.fill(DateCardMetrics.wash).opacity(isHovered ? 1 : 0))
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { isHovered = $0 }
        .accessibilityLabel(name)
    }
}

/// The dial: its numbers, and a hand that follows the pointer.
private struct DateClockDial: View {
    let model: DatePickerModel
    let revision: Int

    @State private var isDragging = false

    private struct Number: Identifiable {
        let value: Int
        let label: String
        let angle: Double
        var isInner = false
        var id: Int { value }
    }

    var body: some View {
        let unit = model.clockUnit
        let selected = model.timeOfDay?[unit]
        let open = Set(model.openValues(unit))
        ZStack {
            Circle().fill(DateCardMetrics.wash).opacity(0.5)
            if let selected { hand(unit, selected) }
            ForEach(numbers(unit)) { number in
                SwiftUI.Text(verbatim: number.label)
                    .font(.app(size: number.isInner ? 11 : 13, weight: number.value == selected ? .semibold : .regular))
                    .monospacedDigit()
                    .foregroundStyle(ink(number, isPicked: number.value == selected, isOpen: open.contains(number.value)))
                    .position(DateClockFace.position(number.angle, number.isInner ? DateClockFace.inner : DateClockFace.outer))
            }
        }
        .frame(width: DateClockFace.side, height: DateClockFace.side)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { drag in
                    follow(drag.location, unit)
                    isDragging = drag.translation != .zero
                }
                .onEnded { drag in
                    follow(drag.location, unit)
                    isDragging = false
                    if unit == .hour, model.timeOfDay != nil, model.setup.columns.units.contains(.minute) { model.clockUnit = .minute }
                }
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(unit == .hour ? "Hours" : "Minutes")
        .accessibilityValue(selected.map(String.init) ?? "")
        .accessibilityAdjustableAction { model.step(unit, by: $0 == .increment ? 1 : -1) }
    }

    private func follow(_ point: CGPoint, _ unit: DatePickerTimeUnit) {
        model.clockHasKeys = true
        let values = model.openValues(unit)
        let value = unit == .hour
            ? DateClockFace.hour(at: point, use12Hours: model.setup.columns.use12Hours, afternoon: (model.timeOfDay?.hour ?? 0) >= 12)
            : DateClockFace.minute(at: point, of: values)
        guard let value, values.contains(value) else { return }
        model.pick(unit, value)
    }

    private func ink(_ number: Number, isPicked: Bool, isOpen: Bool) -> Color {
        if isPicked { return DateCardMetrics.onPicked }
        if !isOpen { return .textQuaternary }
        return number.isInner ? .textTertiary : .textPrimary
    }

    private func numbers(_ unit: DatePickerTimeUnit) -> [Number] {
        guard unit == .hour else {
            return (0 ..< 12).map { Number(value: $0 * 5, label: DateTimeColumns.pad($0 * 5), angle: Double($0) * 30) }
        }
        let afternoon = (model.timeOfDay?.hour ?? 0) >= 12
        return (0 ..< 12).flatMap { step in
            let outer = step == 0 ? 12 : step, angle = Double(step) * 30
            guard !model.setup.columns.use12Hours else {
                return [Number(value: step + (afternoon ? 12 : 0), label: String(outer), angle: angle)]
            }
            let inner = step == 0 ? 0 : step + 12
            return [
                Number(value: outer, label: String(outer), angle: angle),
                Number(value: inner, label: DateTimeColumns.pad(inner), angle: angle, isInner: true),
            ]
        }
    }

    private func hand(_ unit: DatePickerTimeUnit, _ value: Int) -> some View {
        let isInner = unit == .hour && !model.setup.columns.use12Hours && (value == 0 || value > 12)
        let angle = unit == .hour ? Double(value % 12) * 30 : Double(value) * 6
        let radius = isInner ? DateClockFace.inner : DateClockFace.outer
        let knob: CGFloat = isInner ? 26 : 30
        return ZStack {
            Rectangle().frame(width: 2, height: radius).offset(y: -radius / 2)
            Circle().frame(width: knob, height: knob)
                .overlay {
                    // Between two numbers the knob has a dot, as there is no number on it.
                    Circle().fill(DateCardMetrics.onPicked).frame(width: 6, height: 6)
                        .opacity(unit == .minute && !value.isMultiple(of: 5) ? 1 : 0)
                }
                .offset(y: -radius)
            Circle().frame(width: 6, height: 6)
        }
        .foregroundStyle(DateCardMetrics.picked)
        .rotationEffect(.degrees(angle))
        .animation(isDragging ? nil : .timingCurve(0.22, 1, 0.36, 1, duration: 0.22), value: value)
    }
}
