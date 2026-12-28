import Hugeicons
import SwiftUI
import ThemeKit

/// A calendar's agenda: days, each with its events under one another.
public struct Agenda: View {
    private let title: String?
    private let days: [AgendaDay]
    private let locale: Locale
    private let texts: AgendaTexts

    /// - Parameters:
    ///   - title: The card's heading.
    ///   - locale: Whose names of weekdays and months are used.
    ///   - texts: What it says of its own.
    public init(
        _ title: String? = nil,
        days: [AgendaDay],
        locale: Locale = Locale(identifier: "en_US"),
        texts: AgendaTexts = AgendaTexts()
    ) {
        self.title = title
        self.days = days
        self.locale = locale
        self.texts = texts
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            if let title {
                SwiftUI.Text(verbatim: title)
                    .font(.app(size: 14, weight: .medium))
                    .foregroundStyle(.textPrimary)
                    .lineLimit(1)
                    .frame(minHeight: 21)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .accessibilityAddTraits(.isHeader)
                line
            }
            ForEach(days.indices, id: \.self) { index in
                if index > 0 { line }
                AgendaDayRow(day: days[index], locale: locale, texts: texts)
            }
        }
        .padding(1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(shape.fill(Color.themed { $0.content.surface }))
        .overlay { shape.strokeBorder(Self.lineColor, lineWidth: 1).allowsHitTesting(false) }
    }

    private static let lineColor = Color.themed { $0.content.controlActive }

    private var line: some View { Rectangle().fill(Self.lineColor).frame(height: 1) }
}

/// The date at the start, and the day's events beside it.
private struct AgendaDayRow: View {
    let day: AgendaDay
    let locale: Locale
    let texts: AgendaTexts

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            date
            VStack(alignment: .leading, spacing: 6) {
                if day.events.isEmpty {
                    SwiftUI.Text(verbatim: texts.empty)
                        .font(.app(size: 14))
                        .foregroundStyle(.textTertiary)
                        .frame(minHeight: 22)
                        .padding(.vertical, 8)
                }
                ForEach(day.events.indices, id: \.self) { index in
                    AgendaEventRow(event: day.events[index], allDay: texts.allDay)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
    }

    private var date: some View {
        let names = AgendaDayNames(day, locale: locale)
        return VStack(spacing: 0) {
            if let weekday = names.weekday {
                SwiftUI.Text(verbatim: weekday).font(.app(size: 12)).foregroundStyle(.textSecondary)
            }
            SwiftUI.Text(verbatim: names.number)
                .font(.app(size: 24, weight: .medium).monospacedDigit())
                .foregroundStyle(.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .fixedSize(horizontal: false, vertical: true)
            if let month = names.month {
                SwiftUI.Text(verbatim: month).font(.app(size: 12)).foregroundStyle(.textTertiary)
            }
        }
        .multilineTextAlignment(.center)
        .frame(width: 48)
        .padding(.top, 2)
        .accessibilityElement(children: .combine)
    }
}

/// What a day's date column says.
struct AgendaDayNames: Equatable {
    let weekday: String?
    let number: String
    let month: String?

    init(_ day: AgendaDay, locale: Locale) {
        guard let date = day.date else {
            (weekday, number, month) = (day.label, day.text, nil)
            return
        }
        weekday = day.label ?? date.formatted(.dateTime.weekday(.abbreviated).locale(locale))
        number = "\(Calendar(identifier: .gregorian).component(.day, from: date))"
        month = date.formatted(.dateTime.month(.abbreviated).locale(locale))
    }
}

/// One event: its bar, its time, then what it is.
private struct AgendaEventRow: View {
    let event: AgendaEvent
    let allDay: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            SwiftUI.Text(verbatim: event.time ?? allDay)
                .font(.app(size: 12).monospacedDigit())
                .foregroundStyle(.textSecondary)
                .frame(width: 64, alignment: .leading)
                .frame(minHeight: 19)
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 0) {
                SwiftUI.Text(verbatim: event.title)
                    .font(.app(size: 14, weight: .medium))
                    .foregroundStyle(.textPrimary)
                    .lineLimit(1)
                    .frame(minHeight: 22)
                if let speaker = event.speaker { detail(speaker).lineLimit(1).frame(minHeight: 19) }
                if let description = event.description { detail(description).lineSpacing(2).lineLimit(2).fixedSize(horizontal: false, vertical: true) }
                if let location = event.location {
                    HStack(spacing: 4) {
                        Icon(.location01, size: 12, color: .textTertiary).accessibilityHidden(true)
                        detail(location).lineLimit(1)
                    }
                    .frame(minHeight: 19)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        // The bar is as tall as what it stands beside.
        .padding(.leading, 14)
        .overlay(alignment: .leading) {
            Capsule().fill(event.tone.color).frame(width: 2).accessibilityHidden(true)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.themed { $0.content.controlBackground }.opacity(0.5))
        )
        .accessibilityElement(children: .combine)
    }

    private func detail(_ text: String) -> some View {
        SwiftUI.Text(verbatim: text).font(.app(size: 12)).foregroundStyle(.textTertiary)
    }
}
