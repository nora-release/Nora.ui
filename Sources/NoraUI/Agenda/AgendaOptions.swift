import SwiftUI
import ThemeKit

// After LobeHub UI's Agenda (MIT, see LICENSE), itself adapted from
// CopilotKit's (MIT).

/// The colour of the bar at the start of an event.
public enum AgendaTone: String, CaseIterable, Sendable {
    case accent
    case `default`
    case info
    case negative
    case positive
    case warning

    var color: Color {
        switch self {
        case .accent: .themed { $0.content.primary }
        case .default: .textSecondary
        case .info: .hueBlue
        case .negative: .themed { $0.status.error }
        case .positive: .hueGreen
        case .warning: .themed { $0.status.warning }
        }
    }
}

/// Something on a day of an agenda.
public struct AgendaEvent: Sendable {
    let title: String
    let time: String?
    let speaker: String?
    let description: String?
    let location: String?
    let tone: AgendaTone

    /// - Parameters:
    ///   - time: When it is; one without a time reads "All day".
    ///   - description: Cut off after two lines.
    ///   - tone: The colour of its bar.
    public init(
        _ title: String,
        time: String? = nil,
        speaker: String? = nil,
        description: String? = nil,
        location: String? = nil,
        tone: AgendaTone = .accent
    ) {
        self.title = title
        self.time = time
        self.speaker = speaker
        self.description = description
        self.location = location
        self.tone = tone
    }
}

/// A day of an agenda and what is on it.
public struct AgendaDay: Sendable {
    /// Nil when the text it was made from is not a date, which then shows as it is.
    let date: Date?
    let text: String
    let label: String?
    let events: [AgendaEvent]

    /// - Parameter label: Said in place of the weekday, such as "Today".
    public init(_ date: Date, label: String? = nil, events: [AgendaEvent] = []) {
        self.date = date
        text = ""
        self.label = label
        self.events = events
    }

    /// - Parameter date: `YYYY-MM-DD`, a day where the person is, or a time in ISO 8601.
    public init(_ date: String, label: String? = nil, events: [AgendaEvent] = []) {
        self.date = Self.parse(date)
        text = date
        self.label = label
        self.events = events
    }

    static func parse(_ text: String) -> Date? {
        if let day = try? Date.ISO8601FormatStyle(timeZone: .current).year().month().day().parse(text), text.count == 10 {
            return day
        }
        return (try? Date.ISO8601FormatStyle().parse(text))
            ?? (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(text))
    }
}

/// What an agenda says of its own.
public struct AgendaTexts: Sendable {
    /// In place of an event's time when it has none.
    public var allDay: String
    /// On a day with no events.
    public var empty: String

    public init(allDay: String = "All day", empty: String = "Nothing scheduled") {
        self.allDay = allDay
        self.empty = empty
    }
}
