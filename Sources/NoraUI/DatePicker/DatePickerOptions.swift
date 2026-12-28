import Foundation
import SwiftUI

// After LobeHub UI's DatePicker (MIT, see LICENSE), which runs on a fork of
// @rc-component/picker (MIT).

/// What a date picker picks.
public enum DatePickerMode: String, CaseIterable, Sendable {
    case date, week, month, quarter, year, time

    var panel: DatePanelMode {
        switch self {
        case .date: .date
        case .week: .week
        case .month: .month
        case .quarter: .quarter
        case .year: .year
        case .time: .time
        }
    }
}

/// A panel of the picker's card: the one that picks, or a step on the way to it, as the years are to a date.
public enum DatePanelMode: String, CaseIterable, Sendable {
    case time, date, week, month, quarter, year, decade
}

/// How a date picker's field is drawn. Left nil, it is `filled` in a dark appearance and `outlined` in a light one.
public enum DatePickerVariant: String, CaseIterable, Sendable {
    case outlined, filled, borderless, underlined
}

/// A field marked as wrong or doubtful.
public enum DatePickerStatus: String, CaseIterable, Sendable {
    case error, warning
}

/// One value for each end of a range; `true` or `false` is both ends.
public struct DateEnds<Value> {
    public var start: Value
    public var end: Value

    public init(_ start: Value, _ end: Value) {
        self.start = start
        self.end = end
    }

    var list: [Value] { [start, end] }
}

extension DateEnds: Equatable where Value: Equatable {}
extension DateEnds: Hashable where Value: Hashable {}
extension DateEnds: Sendable where Value: Sendable {}

extension DateEnds: ExpressibleByBooleanLiteral where Value == Bool {
    public init(booleanLiteral value: Bool) {
        self.init(value, value)
    }
}

/// Which end of a range something is about.
public enum DateRangeEnd: String, Sendable {
    case start, end
}

/// The two ends of a range, either of which may still be open.
public struct DateRange: Hashable, Sendable {
    public var start: Date?
    public var end: Date?

    public init(_ start: Date? = nil, _ end: Date? = nil) {
        self.start = start
        self.end = end
    }

    public var isEmpty: Bool { start == nil && end == nil }
}

/// A quick pick beside the calendar. Its date is worked out each time it is pointed at or picked,
/// so one relative to now stays right.
public struct DatePreset {
    let label: String
    let value: () -> Date

    public init(_ label: String, _ value: @autoclosure @escaping () -> Date) {
        self.label = label
        self.value = value
    }
}

/// A quick pick of a whole range.
public struct DateRangePreset {
    let label: String
    let value: () -> DateRange

    public init(_ label: String, _ value: @autoclosure @escaping () -> DateRange) {
        self.label = label
        self.value = value
    }
}

/// What a `disabledDate` rule is told besides the date.
public struct DisabledDateInfo: Sendable {
    /// In a range, the end already picked.
    public let from: Date?
    /// The panel the date is on.
    public let panel: DatePanelMode
}

/// The times of a day that cannot be picked.
public struct DisabledTimes {
    var hours: [Int]
    var minutes: (_ hour: Int) -> [Int]
    var seconds: (_ hour: Int, _ minute: Int) -> [Int]

    public init(
        hours: [Int] = [],
        minutes: @escaping (_ hour: Int) -> [Int] = { _ in [] },
        seconds: @escaping (_ hour: Int, _ minute: Int) -> [Int] = { _, _ in [] }
    ) {
        self.hours = hours
        self.minutes = minutes
        self.seconds = seconds
    }
}

/// How the time is picked: in columns, or on a clock face.
public enum DatePickerTimePanel: String, CaseIterable, Sendable {
    case columns, clock
}

/// Whether a time is picked with the date, and how. `true` and `false` turn it on and off.
public struct DatePickerTime: ExpressibleByBooleanLiteral, Sendable {
    var isOn: Bool
    var format: String?
    var showHour: Bool?
    var showMinute: Bool?
    var showSecond: Bool?
    var use12Hours: Bool
    var hourStep: Int
    var minuteStep: Int
    var secondStep: Int
    var hideDisabledOptions: Bool
    var defaultOpenValue: DateEnds<Date>?
    var changeOnScroll: Bool
    var panel: DatePickerTimePanel

    public init(booleanLiteral value: Bool) {
        self.init(value)
    }

    public init(_ isOn: Bool) {
        self.init()
        self.isOn = isOn
    }

    /// - Parameters:
    ///   - format: How the time is written, which says the columns shown: `HH:mm` has no seconds.
    ///   - showHour: Shows or hides a column whatever the format says.
    ///   - use12Hours: A 12-hour clock with AM and PM.
    ///   - hourStep: How far apart the hours offered are.
    ///   - hideDisabledOptions: Leaves out the times that cannot be picked in place of greying them.
    ///   - defaultOpenValue: The time a date picked has before a time is; for a range, one for each end.
    ///   - changeOnScroll: Picks what a column is scrolled to.
    ///   - panel: Columns to scroll, or a clock face.
    public init(
        format: String? = nil,
        showHour: Bool? = nil,
        showMinute: Bool? = nil,
        showSecond: Bool? = nil,
        use12Hours: Bool = false,
        hourStep: Int = 1,
        minuteStep: Int = 1,
        secondStep: Int = 1,
        hideDisabledOptions: Bool = false,
        defaultOpenValue: DateEnds<Date>? = nil,
        changeOnScroll: Bool = false,
        panel: DatePickerTimePanel = .columns
    ) {
        isOn = true
        self.format = format
        self.showHour = showHour
        self.showMinute = showMinute
        self.showSecond = showSecond
        self.use12Hours = use12Hours
        self.hourStep = hourStep
        self.minuteStep = minuteStep
        self.secondStep = secondStep
        self.hideDisabledOptions = hideDisabledOptions
        self.defaultOpenValue = defaultOpenValue
        self.changeOnScroll = changeOnScroll
        self.panel = panel
    }
}

/// How many of the dates picked show as tags; the rest are counted in one more.
public enum DateTagCount: Hashable, Sendable, ExpressibleByIntegerLiteral {
    case count(Int)
    /// As many as the width has room for.
    case responsive

    public init(integerLiteral value: Int) {
        self = .count(value)
    }
}

public enum DatePickerTimeUnit: String, Sendable {
    case hour, minute, second, meridiem
}

/// A cell of the card, for a view of your own in its place.
public struct DatePickerCell {
    public enum Value: Equatable, Sendable {
        case date(Date)
        /// An hour, a minute or a second; for AM and PM, 0 and 1.
        case time(DatePickerTimeUnit, Int)
    }

    public let value: Value
    public let panel: DatePanelMode
    public let isToday: Bool
    /// In a range, the end being picked.
    public let end: DateRangeEnd?
    /// The cell as it is drawn without a view of your own.
    public let origin: AnyView

    public var date: Date? {
        if case let .date(date) = value { date } else { nil }
    }
}

/// What a panel of your own works with.
public struct DatePickerPanelContext {
    public let value: Date?
    /// Shows a date in the field without picking it; nil shows the value again.
    public let onHover: (Date?) -> Void
    /// Picks a date, as a click on its cell does.
    public let onSelect: (Date) -> Void
}
