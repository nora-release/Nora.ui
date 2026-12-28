import Foundation

/// A cell of a calendar panel: the date it stands for, and whether it is of the page shown or beside it.
struct DateCell: Hashable {
    let date: Date
    let inView: Bool
}

/// The dates of the panels: which cells a page has, how far a page is from the next, and what is the same day, week or year.
struct DateMath {
    let calendar: Calendar

    // MARK: Sameness and order

    /// The first moment of the day, week, month… `date` is in.
    func start(_ date: Date, _ mode: DatePanelMode) -> Date {
        switch mode {
        case .time: date
        case .date: calendar.startOfDay(for: date)
        case .week: calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? date
        case .month: calendar.dateInterval(of: .month, for: date)?.start ?? date
        case .quarter: month(year(date), (calendar.component(.month, from: date) - 1) / 3 * 3 + 1)
        case .year: month(year(date), 1)
        case .decade: month(floor(year(date), to: 10), 1)
        }
    }

    /// The last day of the week, month… `date` is in.
    func lastDay(_ date: Date, _ mode: DatePanelMode) -> Date {
        guard mode != .time, mode != .date else { return date }
        return add(-1, .day, to: next(start(date, mode), mode))
    }

    func isSame(_ a: Date?, _ b: Date?, _ mode: DatePanelMode) -> Bool {
        guard let a, let b else { return a == nil && b == nil }
        return start(a, mode) == start(b, mode)
    }

    /// The start of the day, week, month… after the one that starts at `start`.
    private func next(_ start: Date, _ mode: DatePanelMode) -> Date {
        switch mode {
        case .time: start
        case .date: add(1, .day, to: start)
        case .week: add(7, .day, to: start)
        case .month: add(1, .month, to: start)
        case .quarter: add(3, .month, to: start)
        case .year: add(1, .year, to: start)
        case .decade: add(10, .year, to: start)
        }
    }

    func add(_ count: Int, _ unit: Calendar.Component, to date: Date) -> Date {
        calendar.date(byAdding: unit, value: count, to: date) ?? date
    }

    func year(_ date: Date) -> Int { calendar.component(.year, from: date) }

    func week(_ date: Date) -> Int { calendar.component(.weekOfYear, from: date) }

    private func month(_ year: Int, _ month: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: 1)) ?? .distantPast
    }

    private func floor(_ value: Int, to step: Int) -> Int {
        Int((Double(value) / Double(step)).rounded(.down)) * step
    }

    // MARK: Pages

    /// The start of the page `date` is on: its month, its year, its decade or its century.
    func page(_ date: Date, _ mode: DatePanelMode) -> Date {
        switch mode {
        case .time, .date, .week: start(date, .month)
        case .month, .quarter: start(date, .year)
        case .year: start(date, .decade)
        case .decade: month(floor(year(date), to: 100), 1)
        }
    }

    /// The date `count` pages on, such as the same day of the next month.
    func turn(_ date: Date, by count: Int, _ mode: DatePanelMode) -> Date {
        switch mode {
        case .time, .date, .week: add(count, .month, to: date)
        case .month, .quarter: add(count, .year, to: date)
        case .year: add(count * 10, .year, to: date)
        case .decade: add(count * 100, .year, to: date)
        }
    }

    /// The cells of the page `date` is on. A date page has whole weeks: six, or as many as the month spans.
    func cells(_ date: Date, _ mode: DatePanelMode, fixedWeeks: Bool = true) -> [DateCell] {
        let page = page(date, mode)
        switch mode {
        case .time:
            return []
        case .date, .week:
            let first = start(page, .week)
            let days = calendar.dateComponents([.day], from: first, to: next(page, .month)).day ?? 42
            return (0 ..< (fixedWeeks ? 42 : (days + 6) / 7 * 7)).map { offset in
                let day = add(offset, .day, to: first)
                return DateCell(date: day, inView: isSame(day, page, .month))
            }
        case .month:
            return (0 ..< 12).map { DateCell(date: add($0, .month, to: page), inView: true) }
        case .quarter:
            return (0 ..< 4).map { DateCell(date: add($0 * 3, .month, to: page), inView: true) }
        case .year, .decade:
            let step = mode == .year ? 1 : 10
            return (-1 ... 10).map { DateCell(date: add($0 * step, .year, to: page), inView: (0 ..< 10).contains($0)) }
        }
    }

    // MARK: Times

    /// `date` at the time of day of `time`, or at midnight.
    func fill(_ date: Date, timeOf time: Date?) -> Date {
        let day = calendar.startOfDay(for: date)
        guard let time else { return day }
        let parts = calendar.dateComponents([.hour, .minute, .second], from: time)
        return set(day, hour: parts.hour ?? 0, minute: parts.minute ?? 0, second: parts.second ?? 0)
    }

    func set(_ date: Date, hour: Int, minute: Int, second: Int) -> Date {
        calendar.date(bySettingHour: hour, minute: minute, second: second, of: date) ?? date
    }

    func time(_ date: Date) -> TimeOfDay {
        let parts = calendar.dateComponents([.hour, .minute, .second], from: date)
        return TimeOfDay(hour: parts.hour ?? 0, minute: parts.minute ?? 0, second: parts.second ?? 0)
    }
}

struct TimeOfDay: Equatable {
    var hour = 0
    var minute = 0
    var second = 0

    subscript(unit: DatePickerTimeUnit) -> Int {
        get {
            switch unit {
            case .hour: hour
            case .minute: minute
            case .second: second
            case .meridiem: hour < 12 ? 0 : 1
            }
        }
        set {
            switch unit {
            case .hour: hour = newValue
            case .minute: minute = newValue
            case .second: second = newValue
            case .meridiem: hour = hour % 12 + newValue * 12
            }
        }
    }
}
