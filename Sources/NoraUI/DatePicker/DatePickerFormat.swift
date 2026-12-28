import Foundation

/// How a picker writes its dates and reads what is typed. A string is a `DateFormatter` pattern
/// such as `yyyy/MM/dd`; of several, the first writes and each is tried in turn when reading.
public struct DatePickerFormat: ExpressibleByStringLiteral, ExpressibleByArrayLiteral {
    enum Writer {
        case pattern(String)
        case custom((Date) -> String)
        /// The year and the week's number, such as `2026-52nd`.
        case week
    }

    let writer: Writer
    let patterns: [String]

    public init(stringLiteral value: String) {
        self.init(value)
    }

    public init(arrayLiteral elements: String...) {
        self.init(elements)
    }

    public init(_ pattern: String) {
        self.init([pattern])
    }

    public init(_ patterns: [String]) {
        writer = .pattern(patterns.first ?? "yyyy-MM-dd")
        self.patterns = patterns
    }

    /// Writes dates with a function of your own. What is typed is read with `parsing`; with none,
    /// nothing typed is read.
    public init(parsing patterns: [String] = [], _ write: @escaping (Date) -> String) {
        writer = .custom(write)
        self.patterns = patterns
    }

    private init(writer: Writer) {
        self.writer = writer
        patterns = []
    }

    static func standard(_ picker: DatePickerMode, time: DatePickerTime) -> DatePickerFormat {
        let clock = time.format ?? (time.use12Hours ? "h:mm:ss a" : "HH:mm:ss")
        switch picker {
        case .date: return DatePickerFormat(time.isOn ? "yyyy-MM-dd \(clock)" : "yyyy-MM-dd")
        case .week: return DatePickerFormat(writer: .week)
        case .month: return "yyyy-MM"
        case .quarter: return "yyyy-'Q'Q"
        case .year: return "yyyy"
        case .time: return DatePickerFormat(clock)
        }
    }
}

/// Writes and reads dates in one calendar.
@MainActor
struct DateText {
    let math: DateMath
    private static var formatters: [String: DateFormatter] = [:]

    func write(_ date: Date, _ pattern: String) -> String {
        formatter(pattern).string(from: date)
    }

    func write(_ date: Date, _ format: DatePickerFormat) -> String {
        switch format.writer {
        case let .pattern(pattern): return write(date, pattern)
        case let .custom(write): return write(date)
        case .week:
            return "\(math.calendar.component(.yearForWeekOfYear, from: date))-\(Self.ordinal(math.week(date)))"
        }
    }

    /// The date typed, only when it is written just as a pattern writes it. A time alone is on the day of `day`.
    func read(_ text: String, _ format: DatePickerFormat, picker: DatePickerMode, day: Date) -> Date? {
        let text = text.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return nil }
        if case .week = format.writer { return week(text) }
        for pattern in format.patterns {
            let formatter = formatter(pattern)
            guard let date = formatter.date(from: text),
                  formatter.string(from: date).caseInsensitiveCompare(text) == .orderedSame else { continue }
            return picker == .time ? math.fill(day, timeOf: date) : date
        }
        return nil
    }

    private func week(_ text: String) -> Date? {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 2, parts[0].count == 4, let year = Int(parts[0]),
              let number = Int(parts[1].prefix(while: \.isNumber)),
              Self.ordinal(number) == parts[1].lowercased() || String(number) == parts[1] else { return nil }
        let calendar = math.calendar
        let date = calendar.date(from: DateComponents(weekday: calendar.firstWeekday, weekOfYear: number, yearForWeekOfYear: year))
        guard let date, math.week(date) == number, calendar.component(.yearForWeekOfYear, from: date) == year else { return nil }
        return date
    }

    static func ordinal(_ number: Int) -> String {
        let suffix = switch (number % 10, number % 100) {
        case (_, 11 ... 13): "th"
        case (1, _): "st"
        case (2, _): "nd"
        case (3, _): "rd"
        default: "th"
        }
        return "\(number)\(suffix)"
    }

    private func formatter(_ pattern: String) -> DateFormatter {
        let calendar = math.calendar
        let locale = calendar.locale?.identifier ?? "en_US"
        let key = [pattern, locale, calendar.timeZone.identifier, "\(calendar.firstWeekday)", "\(calendar.minimumDaysInFirstWeek)"]
            .joined(separator: "|")
        if let formatter = Self.formatters[key] { return formatter }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: locale)
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.isLenient = false
        formatter.dateFormat = pattern
        Self.formatters[key] = formatter
        return formatter
    }
}
