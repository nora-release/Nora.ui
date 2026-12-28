import SwiftUI
import ThemeKit
import NoraUI

/// Agenda, laid out as LobeHub UI documents it: its demo, then its parameters.
struct AgendaExample: View {
    var body: some View {
        ExamplePage(title: "Agenda", summary: "A calendar agenda that lists days with their timed events.") {
            ExampleBlock(
                title: "Usage",
                note: "Each day shows its weekday, or a label such as \"Today\", its number and month, then its events: a bar in the event's tone, the time, the title, and a speaker, description and location if it has them. A day without events reads \"Nothing scheduled\".",
                code: AgendaCode.basic
            ) {
                Agenda("This week", days: Self.week)
            }
            VStack(alignment: .leading, spacing: 10) {
                SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
                section("Agenda", [
                    .init(property: "title", description: "The card's heading", type: "String?", defaultValue: "-"),
                    .init(property: "days", description: "The days, in the order given", type: "[AgendaDay]", defaultValue: "-"),
                    .init(property: "locale", description: "Whose names of weekdays and months are used", type: "Locale", defaultValue: "en_US"),
                    .init(property: "texts", description: "What it says of its own: allDay and empty", type: "AgendaTexts", defaultValue: "AgendaTexts()"),
                ])
                section("AgendaDay", [
                    .init(property: "date", description: "The day; as text, YYYY-MM-DD where the person is, or a time in ISO 8601", type: "Date / String", defaultValue: "-"),
                    .init(property: "label", description: "Said in place of the weekday, such as \"Today\"", type: "String?", defaultValue: "-"),
                    .init(property: "events", description: "What is on that day", type: "[AgendaEvent]", defaultValue: "[]"),
                ])
                section("AgendaEvent", [
                    .init(property: "title", description: "What it is", type: "String", defaultValue: "-"),
                    .init(property: "time", description: "When it is; one without reads \"All day\"", type: "String?", defaultValue: "-"),
                    .init(property: "speaker", description: "Who speaks", type: "String?", defaultValue: "-"),
                    .init(property: "description", description: "More about it, up to two lines", type: "String?", defaultValue: "-"),
                    .init(property: "location", description: "Where it is", type: "String?", defaultValue: "-"),
                    .init(property: "tone", description: "The bar's colour: accent, default, info, negative, positive or warning", type: "AgendaTone", defaultValue: ".accent"),
                ])
            }
        }
    }

    @ViewBuilder private func section(_ title: String, _ rows: [APITable.Row]) -> some View {
        SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
        APITable(rows: rows)
    }

    private static let week = [
        AgendaDay("2026-10-15", label: "Today", events: [
            AgendaEvent("Design review: billing page", time: "9:30 AM", location: "Room 4B"),
            AgendaEvent("Lunch with Priya", time: "1:00 PM", location: "Tartine, Mission St", tone: .positive),
            AgendaEvent("Incident retro", time: "4:30 PM", location: "Zoom", tone: .warning),
        ]),
        AgendaDay("2026-10-16", events: [
            AgendaEvent("Q4 planning", time: "10:00 AM", location: "Main conference room", tone: .info),
            AgendaEvent("1:1 with Leo", time: "3:00 PM"),
        ]),
        AgendaDay("2026-10-17"),
    ]
}
