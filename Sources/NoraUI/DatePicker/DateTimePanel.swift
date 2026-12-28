import Hugeicons
import SwiftUI
import ThemeKit

/// The time, alone or beside the days: columns to scroll, or a clock face.
struct DateTimePanel: View {
    let model: DatePickerModel
    let revision: Int
    let isAlone: Bool

    var body: some View {
        let units = model.setup.columns.units
        // A clock shows an hour and a minute; with neither there is nothing for its hand.
        if model.setup.time.panel == .clock, units.contains(.hour) || units.contains(.minute) {
            DateClock(model: model, revision: revision)
        } else {
            VStack(spacing: 0) {
                if !isAlone {
                    SwiftUI.Text(verbatim: written(units))
                        .font(.app(size: 14, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(.textPrimary)
                        .lineLimit(1)
                        .frame(height: 28)
                        .padding(.top, 12)
                        .padding(.bottom, 4)
                }
                columns(units)
            }
        }
    }

    private func written(_ units: [DatePickerTimeUnit]) -> String {
        guard let time = model.timeOfDay else { return " " }
        let is12 = model.setup.columns.use12Hours
        let parts = units.filter { $0 != .meridiem }.map { unit in
            DateTimeColumns.pad(unit == .hour && is12 ? (time.hour + 11) % 12 + 1 : time[unit])
        }
        return parts.joined(separator: ":") + (is12 ? " " + (time.hour < 12 ? model.setup.locale.am : model.setup.locale.pm) : "")
    }

    private func columns(_ units: [DatePickerTimeUnit]) -> some View {
        HStack(spacing: 0) {
            ForEach(units, id: \.self) { unit in
                if unit != units.first { DateCardMetrics.vertical }
                DateTimeColumn(
                    unit: unit, options: model.options(unit), selected: model.timeOfDay?[unit],
                    picksOnScroll: model.setup.time.changeOnScroll,
                    own: own(unit),
                    hover: { model.hover(unit, $0, $1) },
                    pick: { model.pick(unit, $0) }
                )
                // The card keeps its views between openings; a new column starts at the time picked.
                .id(model.openings)
            }
        }
        .padding(.top, 4)
        .padding(.bottom, 12)
        .padding(.horizontal, 4)
        .frame(minHeight: isAlone ? 224 : 0, idealHeight: isAlone ? 224 : 0, maxHeight: isAlone ? 224 : .infinity)
    }

    private func own(_ unit: DatePickerTimeUnit) -> ((Int, AnyView) -> AnyView?)? {
        guard let render = model.setup.cellRender else { return nil }
        return { value, origin in
            render(DatePickerCell(
                value: .time(unit, value), panel: .time, isToday: false,
                end: model.setup.isRange ? (model.active == 1 ? .end : .start) : nil, origin: origin
            ))
        }
    }
}

/// The hours, minutes or seconds, with the one picked at the top.
private struct DateTimeColumn: View {
    let unit: DatePickerTimeUnit
    let options: [TimeOption]
    let selected: Int?
    let picksOnScroll: Bool
    let own: ((Int, AnyView) -> AnyView?)?
    let hover: (Int, Bool) -> Void
    let pick: (Int) -> Void

    @State private var settling: Task<Void, Never>?

    private static let row: CGFloat = 28

    var body: some View {
        GeometryReader { room in
            ScrollView(.vertical) {
                VStack(spacing: 0) {
                    ForEach(options, id: \.value) { option in
                        DateTimeCell(
                            option: option, isPicked: option.value == selected,
                            own: own.flatMap { render in { render(option.value, $0) } },
                            hover: { hover(option.value, $0) }, pick: { pick(option.value) }
                        )
                    }
                }
                .background(DateColumnScroller(row: options.firstIndex { $0.value == selected }, rows: options.count, scrolled: scrolled(to:)))
                // Room for the last one to come up to the top.
                .padding(.bottom, max(room.size.height - Self.row, 0))
            }
            .scrollIndicators(.never)
        }
        .frame(width: 56)
        .onDisappear { settling?.cancel() }
    }

    /// Picks the row at the top once the column has come to rest there.
    private func scrolled(to index: Int) {
        guard picksOnScroll else { return }
        settling?.cancel()
        guard options.indices.contains(index), options[index].value != selected, !options[index].disabled else { return }
        let value = options[index].value
        settling = Task {
            try? await Task.sleep(for: .milliseconds(300))
            if !Task.isCancelled { pick(value) }
        }
    }
}

private struct DateTimeCell: View {
    let option: TimeOption
    let isPicked: Bool
    let own: ((AnyView) -> AnyView?)?
    let hover: (Bool) -> Void
    let pick: () -> Void

    @State private var isHovered = false

    var body: some View {
        Group {
            if let view = own?(AnyView(face)) { view } else { face }
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 1)
        .contentShape(Rectangle())
        .onHover { inside in
            isHovered = inside
            if !option.disabled { hover(inside) }
        }
        .onTapGesture { if !option.disabled { pick() } }
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(option.label)
        .accessibilityAddTraits(isPicked ? [.isButton, .isSelected] : .isButton)
    }

    private var face: some View {
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        return SwiftUI.Text(verbatim: option.label)
            .font(.app(size: 13, weight: isPicked ? .semibold : .regular))
            .monospacedDigit()
            .foregroundStyle(isPicked ? DateCardMetrics.onPicked : option.disabled ? .textQuaternary : .textPrimary)
            .frame(maxWidth: .infinity, minHeight: 26, maxHeight: 26)
            .background(shape.fill(DateCardMetrics.picked).opacity(isPicked ? 1 : 0))
            .background(shape.fill(DateCardMetrics.wash).opacity(isHovered && !isPicked && !option.disabled ? 1 : 0))
    }
}
