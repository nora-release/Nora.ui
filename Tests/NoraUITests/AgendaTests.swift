import Foundation
import Testing
@testable import NoraUI

struct AgendaTests {
    private let english = Locale(identifier: "en_US")

    @Test func aDayIsTheOneWrittenWhereThePersonIs() {
        let names = AgendaDayNames(AgendaDay("2026-10-16"), locale: english)
        #expect((names.weekday, names.number, names.month) == ("Fri", "16", "Oct"))
        #expect(AgendaDay.parse("2026-10-16") == Calendar.current.date(from: DateComponents(year: 2026, month: 10, day: 16)))
    }

    @Test func aLabelStandsForTheWeekday() {
        #expect(AgendaDayNames(AgendaDay("2026-10-15", label: "Today"), locale: english).weekday == "Today")
    }

    @Test func timesAreReadToo() {
        #expect(AgendaDay.parse("2026-10-16T09:30:00Z") != nil)
        #expect(AgendaDay.parse("2026-10-16T09:30:00.250+08:00") != nil)
    }

    @Test func textThatIsNoDateShowsAsItIs() {
        let names = AgendaDayNames(AgendaDay("Someday"), locale: english)
        #expect((names.weekday, names.number, names.month) == (nil, "Someday", nil))
        #expect(AgendaDay.parse("2026-13-40") == nil)
    }

    @Test func namesFollowTheLocale() {
        #expect(AgendaDayNames(AgendaDay("2026-10-16"), locale: Locale(identifier: "de_DE")).month == "Okt")
    }

    @Test func anEventIsInTheAccentUnlessTold() {
        #expect(AgendaEvent("Offsite").tone == .accent)
        #expect(AgendaTexts().allDay == "All day" && AgendaTexts(empty: "Free day").empty == "Free day")
    }
}
