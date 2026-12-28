import Hugeicons
import SwiftUI
import ThemeKit

/// A page of days, weeks, months, quarters, years or decades, under its name and the arrows that turn it.
struct DatePanel: View {
    let model: DatePickerModel
    let index: Int
    let revision: Int

    var body: some View {
        let page = model.page(index)
        VStack(spacing: 0) {
            header(page)
            grid(page)
                .padding(.top, 4)
                .padding(.bottom, 12)
        }
        .frame(width: showsWeeks ? DateCardMetrics.weekPanelWidth : DateCardMetrics.panelWidth)
    }

    private var setup: DatePickerSetup { model.setup }
    private var isDates: Bool { model.mode == .date || model.mode == .week }
    private var showsWeeks: Bool { model.mode == .week || (model.mode == .date && setup.weekNumbers) }

    // MARK: Header

    private func header(_ page: Date) -> some View {
        let isFirst = index == 0, isLast = index == model.pageCount - 1
        return HStack(spacing: 2) {
            turn(-1, fast: true, icon: .arrowLeftDouble, name: "Previous \(isDates ? "year" : span)", isShown: isFirst)
            if isDates { turn(-1, fast: false, icon: .chevronLeft, name: "Previous month", isShown: isFirst) }
            HStack(spacing: 4) { title(page) }
                .font(.app(size: 14, weight: .semibold))
                .frame(maxWidth: .infinity)
            if isDates { turn(1, fast: false, icon: .chevronRight, name: "Next month", isShown: isLast) }
            turn(1, fast: true, icon: .arrowRightDouble, name: "Next \(isDates ? "year" : span)", isShown: isLast)
        }
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .padding(.bottom, 4)
    }

    private var span: String {
        switch model.mode {
        case .year: "decade"
        case .decade: "century"
        default: "year"
        }
    }

    private func turn(_ count: Int, fast: Bool, icon: Hugeicon, name: String, isShown: Bool) -> some View {
        DateTurnButton(icon: icon, isOn: model.canTurn(by: count, fast: fast)) { model.turn(by: count, fast: fast) }
            .opacity(isShown ? 1 : 0)
            .allowsHitTesting(isShown)
            .accessibilityHidden(!isShown)
            .accessibilityLabel(name)
    }

    @ViewBuilder private func title(_ page: Date) -> some View {
        let locale = setup.locale
        let year = DateTitleButton(title: setup.text.write(page, locale.yearFormat)) { model.setMode(.year) }
        switch model.mode {
        case .date, .week:
            let month = DateTitleButton(title: monthNames[setup.math.calendar.component(.month, from: page) - 1]) { model.setMode(.month) }
            if locale.monthBeforeYear {
                month
                year
            } else {
                year
                month
            }
        case .month, .quarter:
            year
        case .year:
            DateTitleButton(title: years(page, last: 9)) { model.setMode(.decade) }
        case .decade:
            SwiftUI.Text(verbatim: years(page, last: 99)).foregroundStyle(.textPrimary)
        case .time:
            EmptyView()
        }
    }

    private func years(_ page: Date, last: Int) -> String {
        let first = setup.math.page(page, model.mode)
        return [first, setup.math.add(last, .year, to: first)].map { setup.text.write($0, setup.locale.yearFormat) }.joined(separator: "-")
    }

    private var monthNames: [String] {
        setup.locale.shortMonths ?? setup.math.calendar.shortStandaloneMonthSymbols
    }

    private var weekdayNames: [String] {
        let calendar = setup.math.calendar
        let names = setup.locale.shortWeekdays ?? calendar.shortStandaloneWeekdaySymbols.map { String($0.prefix(2)) }
        let first = calendar.firstWeekday - 1
        return Array(names[first...] + names[..<first])
    }

    // MARK: Cells

    @ViewBuilder private func grid(_ page: Date) -> some View {
        let cells = model.cells(page)
        let columns = isDates ? 7 : model.mode == .quarter ? 4 : 3
        VStack(spacing: 0) {
            if isDates {
                HStack(spacing: 0) {
                    if showsWeeks { SwiftUI.Text("Week").hidden().frame(width: cellWidth) }
                    ForEach(Array(weekdayNames.enumerated()), id: \.offset) { _, name in
                        SwiftUI.Text(verbatim: name).frame(width: cellWidth, height: 28)
                    }
                }
                .font(.app(size: 12))
                .foregroundStyle(.textTertiary)
            }
            ForEach(Array(stride(from: 0, to: cells.count, by: columns)), id: \.self) { start in
                row(Array(cells[start ..< min(start + columns, cells.count)]))
            }
        }
        // Moving on one cell to the next leaves none between; past the grid none is pointed at.
        .onHover { if !$0 { model.hovered = nil } }
    }

    private var cellWidth: CGFloat {
        switch model.mode {
        case .date, .week: showsWeeks ? 37 : 38
        case .quarter: 66
        default: 88
        }
    }

    @ViewBuilder private func row(_ cells: [DateCell]) -> some View {
        let isWeek = model.mode == .week
        let weekPaint = isWeek ? model.paint(setup.math.start(cells[0].date, .week)) : DateCellPaint()
        let content = HStack(spacing: 0) {
            if showsWeeks {
                SwiftUI.Text(verbatim: String(setup.math.week(cells[0].date)))
                    .font(.app(size: 12))
                    .monospacedDigit()
                    .foregroundStyle(weekPaint.isPicked ? DateCardMetrics.onPicked : .textTertiary)
                    .frame(width: cellWidth, height: 36)
            }
            ForEach(cells, id: \.date) { cell in
                view(cell, weekPaint: isWeek ? weekPaint : nil)
            }
        }
        if isWeek {
            DateWeekRow(paint: weekPaint, isOn: !model.isOff(cells[0].date, .week)) { content }
        } else {
            content
        }
    }

    private func view(_ cell: DateCell, weekPaint: DateCellPaint?) -> some View {
        let isKey = model.keyCell.map { setup.math.isSame($0, cell.date, model.mode) } ?? false
        let isOff = model.isOff(cell.date, model.mode)
        let look = DateCellLook(
            text: label(cell.date), mode: model.mode, paint: weekPaint ?? model.paint(cell.date), inView: cell.inView, isOff: isOff,
            isToday: isDates && model.isToday(cell.date), isKey: isKey
        )
        return DateCellView(
            look: look, width: cellWidth, name: name(cell.date),
            own: setup.cellRender.flatMap { render in
                { origin in
                    render(DatePickerCell(
                        value: .date(cell.date), panel: model.mode, isToday: look.isToday,
                        end: setup.isRange ? (model.active == 1 ? .end : .start) : nil, origin: origin
                    ))
                }
            },
            hover: { model.hover(cell: $0 ? cell.date : nil, left: cell.date) },
            pick: {
                model.pick(cell: cell.date)
                if NSApp.currentEvent?.clickCount == 2, setup.confirms { model.confirm() }
            }
        )
    }

    private func label(_ date: Date) -> String {
        let calendar = setup.math.calendar
        switch model.mode {
        case .date, .week: return String(calendar.component(.day, from: date))
        case .month: return monthNames[calendar.component(.month, from: date) - 1]
        case .quarter: return "Q\((calendar.component(.month, from: date) - 1) / 3 + 1)"
        case .year: return setup.text.write(date, setup.locale.yearFormat)
        case .decade: return "\(setup.math.year(date))-\(setup.math.year(date) + 9)"
        case .time: return ""
        }
    }

    private func name(_ date: Date) -> String {
        isDates ? setup.text.write(date, "EEEE, MMMM d, yyyy") : label(date)
    }
}

/// A round arrow that turns the page.
private struct DateTurnButton: View {
    let icon: Hugeicon
    let isOn: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        SwiftUI.Button(action: action) {
            Icon(icon, size: 16, color: isHovered && isOn ? .textPrimary : .textSecondary)
                .frame(width: 28, height: 28)
                .background(Circle().fill(DateCardMetrics.wash).opacity(isHovered && isOn ? 1 : 0))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .disabled(!isOn)
        .opacity(isOn ? 1 : 0.3)
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.15), value: isHovered)
    }
}

/// The month or the year over the page, which opens the panel to choose it.
private struct DateTitleButton: View {
    let title: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        SwiftUI.Button(action: action) {
            SwiftUI.Text(verbatim: title)
                .foregroundStyle(isHovered ? Color.themed { $0.content.primary } : .textPrimary)
                .lineLimit(1)
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { isHovered = $0 }
    }
}

/// What a cell shows, given as values so only the cells that change are drawn again.
struct DateCellLook: Equatable {
    var text: String
    var mode: DatePanelMode
    var paint: DateCellPaint
    var inView: Bool
    var isOff: Bool
    var isToday: Bool
    var isKey: Bool

    var isTile: Bool { mode != .date && mode != .week }
    /// The days beside the month are never painted, though a whole week is.
    var isPicked: Bool { paint.isPicked && (inView || mode == .week) }

    var ink: Color {
        if isPicked { return DateCardMetrics.onPicked }
        return inView && !isOff ? .textPrimary : .textQuaternary
    }
}

private struct DateCellView: View {
    let look: DateCellLook
    let width: CGFloat
    let name: String
    let own: ((AnyView) -> AnyView?)?
    let hover: (Bool) -> Void
    let pick: () -> Void

    @State private var isHovered = false

    var body: some View {
        let height: CGFloat = look.isTile ? 36 : 32
        ZStack {
            if look.inView, look.mode != .week { band.frame(height: height) }
            if let view = own?(AnyView(pill(height))) { view } else { pill(height) }
        }
        .frame(width: width, height: look.isTile ? 52 : 36)
        .contentShape(Rectangle())
        .onHover { inside in
            isHovered = inside
            hover(inside)
            if inside { (look.isOff ? NSCursor.operationNotAllowed : .pointingHand).push() } else { NSCursor.pop() }
        }
        .onTapGesture(perform: pick)
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityAddTraits(look.isPicked ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, pick)
    }

    private func pill(_ height: CGFloat) -> some View {
        SwiftUI.Text(verbatim: look.text)
            .font(.app(size: look.isTile && look.mode != .decade ? 14 : 13, weight: isStrong ? .semibold : .regular))
            .monospacedDigit()
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(look.ink)
            .padding(.horizontal, look.isTile ? 6 : 0)
            .frame(minWidth: look.isTile ? 64 : 32, minHeight: height, maxHeight: height)
            .background(Capsule().fill(DateCardMetrics.picked).opacity(look.isPicked && look.mode != .week ? 1 : 0))
            .background(Capsule().fill(DateCardMetrics.wash).opacity(isWashed ? 1 : 0))
            .overlay {
                Capsule().inset(by: -2).strokeBorder(Color.themed { $0.content.primary }, lineWidth: 2)
                    .opacity(look.isKey && look.inView ? 1 : 0)
            }
    }

    private var isStrong: Bool { look.isPicked || (look.isToday && look.inView) }

    private var isWashed: Bool { isHovered && !look.isOff && !look.isPicked && look.mode != .week }

    /// The range's band: across the cell, or from its middle at either end.
    private var band: some View {
        HStack(spacing: 0) {
            Rectangle().opacity(look.paint.band == .through || look.paint.band == .toMiddle ? 1 : 0)
            Rectangle().opacity(look.paint.band == .through || look.paint.band == .fromMiddle ? 1 : 0)
        }
        .foregroundStyle(DateCardMetrics.tint)
    }
}

/// A week, picked and pointed at as one.
private struct DateWeekRow<Content: View>: View {
    let paint: DateCellPaint
    let isOn: Bool
    @ViewBuilder let content: Content

    @State private var isHovered = false

    var body: some View {
        content
            .background {
                ZStack {
                    Capsule().fill(DateCardMetrics.wash).opacity(isHovered && isOn && !paint.isPicked ? 1 : 0)
                    Capsule().fill(DateCardMetrics.tint).opacity(paint.band == .through ? 1 : 0)
                    Capsule().fill(DateCardMetrics.picked).opacity(paint.isPicked ? 1 : 0)
                }
                .frame(height: 32)
                .padding(.horizontal, 2)
            }
            .onHover { isHovered = $0 }
            .animation(.easeOut(duration: 0.15), value: isHovered)
    }
}
