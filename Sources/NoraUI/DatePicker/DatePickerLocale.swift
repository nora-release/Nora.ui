import Foundation

/// The words, names and week a date picker uses. It starts as English; change the parts you need.
public struct DatePickerLocale: Sendable {
    /// Whose names of months and weekdays are used, such as `en_US`.
    public var identifier: String
    /// The first day of a week: 1 is Sunday, 2 is Monday.
    public var firstWeekday: Int
    /// How many days of the new year its first week has at least; 4 gives ISO weeks.
    public var minimumDaysInFirstWeek: Int
    /// The weekdays over the calendar, from Sunday; else short names of the locale.
    public var shortWeekdays: [String]?
    /// The months from January; else short names of the locale.
    public var shortMonths: [String]?
    public var yearFormat: String
    public var monthBeforeYear: Bool
    public var today: String
    public var now: String
    public var ok: String
    public var am: String
    public var pm: String
    public var placeholders: [DatePickerMode: String]
    public var rangePlaceholders: [DatePickerMode: DateEnds<String>]

    public init(
        identifier: String = "en_US",
        firstWeekday: Int = 1,
        minimumDaysInFirstWeek: Int = 1,
        shortWeekdays: [String]? = nil,
        shortMonths: [String]? = nil,
        yearFormat: String = "yyyy",
        monthBeforeYear: Bool = true,
        today: String = "Today",
        now: String = "Now",
        ok: String = "OK",
        am: String = "AM",
        pm: String = "PM",
        placeholders: [DatePickerMode: String] = [:],
        rangePlaceholders: [DatePickerMode: DateEnds<String>] = [:]
    ) {
        self.identifier = identifier
        self.firstWeekday = firstWeekday
        self.minimumDaysInFirstWeek = minimumDaysInFirstWeek
        self.shortWeekdays = shortWeekdays
        self.shortMonths = shortMonths
        self.yearFormat = yearFormat
        self.monthBeforeYear = monthBeforeYear
        self.today = today
        self.now = now
        self.ok = ok
        self.am = am
        self.pm = pm
        self.placeholders = placeholders
        self.rangePlaceholders = rangePlaceholders
    }

    public static let enUS = DatePickerLocale()

    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: identifier)
        calendar.firstWeekday = firstWeekday
        calendar.minimumDaysInFirstWeek = minimumDaysInFirstWeek
        return calendar
    }

    func placeholder(_ picker: DatePickerMode) -> String {
        placeholders[picker] ?? "Select \(picker.rawValue)"
    }

    func rangePlaceholder(_ picker: DatePickerMode) -> DateEnds<String> {
        rangePlaceholders[picker] ?? DateEnds("Start \(picker.rawValue)", "End \(picker.rawValue)")
    }
}
