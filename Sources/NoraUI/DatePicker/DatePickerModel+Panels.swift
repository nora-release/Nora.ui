import Foundation

/// How a cell is painted: as picked, and with the band a range draws through it.
struct DateCellPaint: Equatable {
    enum Band { case none, through, fromMiddle, toMiddle }

    var isPicked = false
    var band = Band.none
}

extension DatePickerModel {
    var mode: DatePanelMode { modes[active] }

    /// A range of dates shows two pages side by side.
    var pageCount: Int {
        setup.isRange && mode == setup.picker.panel && setup.picker != .time && !setup.hasTime ? 2 : 1
    }

    /// The rows of the pages shown, which a calendar without six fixed ones changes with the month.
    var rows: Int {
        guard mode == .date || mode == .week, !setup.fixedWeeks else { return 6 }
        return (0 ..< pageCount).map { cells(page($0)).count / 7 }.max() ?? 6
    }

    /// The page at a place of the card, from the left.
    func page(_ index: Int) -> Date {
        index == 0 ? pages[active] : setup.math.turn(pages[active], by: index, mode)
    }

    func cells(_ page: Date) -> [DateCell] {
        setup.math.cells(page, mode, fixedWeeks: setup.fixedWeeks)
    }

    // MARK: Turning pages

    /// Shows the page of a date, kept inside what can be picked.
    func show(_ date: Date, _ source: PageSource) {
        if source == .reset, keepsPage { return }
        guard date != pages[active] else { return }
        let isNew = !setup.math.isSame(setup.math.page(date, mode), setup.math.page(pages[active], mode), .date)
        pages[active] = date
        if isNew { pageChanged(source) }
    }

    func turn(by count: Int, fast: Bool) {
        guard canTurn(by: count, fast: fast) else { return }
        keyCell = nil
        show(turned(pages[active], by: count, fast: fast), .panel)
        panelChanged()
    }

    /// Months turn by one, or by a year when fast; the other panels by a page.
    private func turned(_ page: Date, by count: Int, fast: Bool) -> Date {
        let months = mode == .date || mode == .week
        return setup.math.turn(page, by: fast && months ? count * 12 : count, mode)
    }

    func canTurn(by count: Int, fast: Bool) -> Bool {
        let math = setup.math
        if count < 0, let min = setup.minDate {
            let end = math.add(-1, .day, to: math.turn(math.page(turned(page(0), by: count, fast: fast), mode), by: 1, mode))
            return end >= math.start(min, .date)
        }
        if count > 0, let max = setup.maxDate {
            return math.page(turned(page(pageCount - 1), by: count, fast: fast), mode) <= max
        }
        return true
    }

    /// The page the card opens on for a field: its own value's, else the other end's, else this month's.
    func openingPage(_ field: Int) -> Date {
        if setup.defaultPages.indices.contains(field), let page = setup.defaultPages[field] { return page }
        let math = setup.math
        let panel = setup.picker.panel
        var page = setup.isMultiple ? draft.last ?? nil : draft[field]
        if field == 1, pageCount == 2, let start = draft[0], let end = page {
            // Both ends show when they fit; else the end is on the second page.
            let first = math.page(start, panel), last = math.page(end, panel)
            page = last == first || last == math.page(math.turn(first, by: 1, panel), panel) ? start : math.turn(end, by: -1, panel)
        }
        if page == nil, setup.isRange { page = draft[1 - field] }
        var date = page ?? now()
        if let min = setup.minDate, date < min { date = min }
        if let max = setup.maxDate, math.turn(date, by: pageCount - 1, panel) > max { date = math.turn(max, by: 1 - pageCount, panel) }
        return date
    }

    // MARK: Picking a cell

    func setMode(_ mode: DatePanelMode, at page: Date? = nil) {
        if let page, page != pages[active] {
            pages[active] = page
            pageChanged(.panel)
        }
        keyCell = nil
        modes[active] = mode
        panelChanged()
    }

    /// The steps down to what is picked, such as a decade, a year, a month and then a date.
    private var steps: [DatePanelMode] {
        switch setup.picker {
        case .date: [.decade, .year, .month, .date]
        case .week: [.decade, .year, .month, .week]
        case .quarter: [.decade, .year, .quarter]
        case .month: [.decade, .year, .month]
        case .year: [.decade, .year]
        case .time: [.time]
        }
    }

    /// A click on a cell: it is the value, or the next step down starts from it.
    func pick(cell date: Date) {
        guard !isOff(date, mode) else { return }
        keyCell = nil
        guard mode != setup.picker.panel else { return choose(value(of: date), whole: !setup.hasTime) }
        guard let step = steps.firstIndex(of: mode), step + 1 < steps.count else { return }
        hovered = nil
        setMode(steps[step + 1], at: onPage(date))
    }

    /// `date` with the day of the page left, so a time picked before a day falls on it.
    private func onPage(_ date: Date) -> Date {
        let day = setup.math.calendar.component(.day, from: pages[active])
        let last = setup.math.lastDay(date, .month)
        return min(setup.math.add(day - 1, .day, to: setup.math.start(date, .month)), last)
    }

    /// What picking a cell gives: with a time, the one already picked or the one to start from.
    func value(of cell: Date) -> Date {
        guard setup.hasTime else { return setup.math.start(cell, .date) }
        return validTime(setup.math.fill(cell, timeOf: draft[active] ?? setup.defaultTime(active)))
    }

    func hover(cell date: Date?, left: Date? = nil) {
        if let date {
            hovered = isOff(date, mode) ? nil : value(of: date)
        } else if let left, hovered == value(of: left) {
            hovered = nil
        }
    }

    // MARK: What can be picked

    /// Whether a cell cannot be picked: for a month or a year, when neither its first day nor its last can.
    func isOff(_ date: Date, _ panel: DatePanelMode) -> Bool {
        switch panel {
        case .time, .date, .week: isBlocked(date, panel)
        case .month, .quarter, .year, .decade:
            isBlocked(setup.math.start(date, panel), panel) && isBlocked(setup.math.lastDay(date, panel), panel)
        }
    }

    private func isBlocked(_ date: Date, _ panel: DatePanelMode) -> Bool {
        let math = setup.math
        if let min = setup.minDate, date < min, !math.isSame(date, min, panel) { return true }
        if let max = setup.maxDate, date > max, !math.isSame(date, max, panel) { return true }
        if setup.isRange {
            // An end that cannot be changed bounds the other.
            if active == 1, setup.disabled[0], let start = draft[0], date < start, !math.isSame(date, start, panel) { return true }
            if active == 0, setup.disabled[1], let end = draft[1], date > end, !math.isSame(date, end, panel) { return true }
        }
        return setup.disabledDate?(date, DisabledDateInfo(from: from(active), panel: panel)) ?? false
    }

    /// Whether a whole value can be taken, with its time.
    func isValid(_ date: Date, _ field: Int, from: Date? = nil) -> Bool {
        if setup.picker != .time, isOff(date, setup.picker.panel) { return false }
        guard setup.hasTime || setup.picker == .time, let rule = setup.disabledTime else { return true }
        let off = rule(date, field == 1 ? .end : .start, from ?? self.from(field))
        let time = setup.math.time(date)
        return !off.hours.contains(time.hour) && !off.minutes(time.hour).contains(time.minute)
            && !off.seconds(time.hour, time.minute).contains(time.second)
    }

    // MARK: Painting

    /// The ends the range is drawn between: as picked so far, reaching to the date pointed at.
    private var drawnRange: (Date?, Date?) {
        var ends = draft
        if let hovered, mode == setup.picker.panel, ends[1 - active] != nil { ends[active] = hovered }
        if setup.order, let start = ends[0], let end = ends[1], end < start { ends.swapAt(0, 1) }
        return (ends[0], ends[1])
    }

    func paint(_ date: Date) -> DateCellPaint {
        let math = setup.math
        guard setup.isRange else {
            return DateCellPaint(isPicked: draft.contains { $0 != nil && math.isSame($0, date, mode) })
        }
        let (start, end) = drawnRange
        let isStart = start != nil && math.isSame(start, date, mode)
        let isEnd = end != nil && math.isSame(end, date, mode)
        guard let start, let end, !math.isSame(start, end, mode), start < end else {
            return DateCellPaint(isPicked: isStart || isEnd)
        }
        if isStart { return DateCellPaint(isPicked: true, band: .fromMiddle) }
        if isEnd { return DateCellPaint(isPicked: true, band: .toMiddle) }
        return DateCellPaint(band: date > start && date < end ? .through : .none)
    }

    func isToday(_ date: Date) -> Bool { setup.math.isSame(date, now(), .date) }
}
