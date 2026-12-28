import CoreGraphics
import Foundation
import Testing
@testable import NoraUI

private let calendar = DatePickerLocale.enUS.calendar

private func day(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0, _ second: Int = 0) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second))!
}

struct DateMathTests {
    private let math = DateMath(calendar: calendar)

    @Test func aDatePageHasWholeWeeksAroundItsMonth() {
        let cells = math.cells(day(2026, 12, 22), .date)
        #expect(cells.count == 42)
        #expect(cells.first?.date == day(2026, 11, 29))
        #expect(cells.filter(\.inView).count == 31)
        // February 2026 is four whole weeks from a Sunday.
        #expect(math.cells(day(2026, 2, 10), .date, fixedWeeks: false).count == 28)
        #expect(math.cells(day(2026, 12, 1), .date, fixedWeeks: false).count == 35)
    }

    @Test func yearsAndDecadesHaveANeighbourAtEitherEnd() {
        let years = math.cells(day(2026, 12, 22), .year)
        #expect(years.map { math.year($0.date) } == Array(2019 ... 2030))
        #expect(years.first?.inView == false && years.last?.inView == false)
        let decades = math.cells(day(2026, 12, 22), .decade)
        #expect(decades.map { math.year($0.date) } == Array(stride(from: 1990, through: 2100, by: 10)))
        #expect(math.cells(day(2026, 12, 22), .quarter).map { calendar.component(.month, from: $0.date) } == [1, 4, 7, 10])
    }

    @Test func weeksStartWhereTheLocaleSays() {
        #expect(math.start(day(2026, 12, 22), .week) == day(2026, 12, 20))
        let iso = DateMath(calendar: DatePickerLocale(firstWeekday: 2, minimumDaysInFirstWeek: 4).calendar)
        #expect(iso.start(day(2026, 12, 22), .week) == day(2026, 12, 21))
        #expect(iso.week(day(2027, 1, 1)) == 53)
        #expect(math.week(day(2027, 1, 1)) == 1)
    }

    @Test func theLastDayOfAPeriodIsInIt() {
        #expect(math.lastDay(day(2026, 2, 10), .month) == day(2026, 2, 28))
        #expect(math.lastDay(day(2026, 5, 1), .quarter) == day(2026, 6, 30))
        #expect(math.lastDay(day(2026, 5, 1), .decade) == day(2029, 12, 31))
    }
}

@MainActor
struct DatePickerFormatTests {
    private let text = DateText(math: DateMath(calendar: calendar))

    @Test func eachPickerWritesAndReadsItsOwnFormat() {
        let date = day(2026, 12, 22)
        for (picker, written, read) in [
            (DatePickerMode.date, "2026-12-22", date), (.week, "2026-52nd", day(2026, 12, 20)), (.month, "2026-12", day(2026, 12, 1)),
            (.quarter, "2026-Q4", day(2026, 10, 1)), (.year, "2026", day(2026, 1, 1)),
        ] {
            let format = DatePickerFormat.standard(picker, time: false)
            #expect(text.write(date, format) == written)
            #expect(text.read(written, format, picker: picker, day: date) == read)
        }
    }

    @Test func onlyADateWrittenAsThePatternIsRead() {
        let format: DatePickerFormat = "yyyy-MM-dd"
        for typed in ["2026-12", "2026-2-3", "2026-02-30", "26-12-22", "tomorrow", ""] {
            #expect(text.read(typed, format, picker: .date, day: .now) == nil)
        }
        #expect(text.read("2026-60th", .standard(.week, time: false), picker: .week, day: .now) == nil)
    }

    @Test func eachOfSeveralPatternsIsTried() {
        let format: DatePickerFormat = ["dd/MM/yyyy", "dd/MM/yy", "dd-MM-yyyy"]
        #expect(text.write(day(2026, 10, 13), format) == "13/10/2026")
        #expect(text.read("13/10/26", format, picker: .date, day: .now) == day(2026, 10, 13))
        #expect(text.read("13-10-2026", format, picker: .date, day: .now) == day(2026, 10, 13))
    }

    @Test func aFunctionWritesAndItsPatternsRead() {
        let silent = DatePickerFormat { _ in "someday" }
        #expect(text.write(.now, silent) == "someday")
        #expect(text.read("someday", silent, picker: .date, day: .now) == nil)
        let read = DatePickerFormat(parsing: ["yyyy/MM/dd"]) { _ in "someday" }
        #expect(text.read("2026/12/22", read, picker: .date, day: .now) == day(2026, 12, 22))
    }

    @Test func aTimeTypedIsOnTheDayGiven() {
        #expect(text.read("3:05 pm", "h:mm a", picker: .time, day: day(2026, 12, 22)) == day(2026, 12, 22, 15, 5))
    }
}

struct DateTimeColumnsTests {
    private func columns(_ time: DatePickerTime, _ format: DatePickerFormat? = nil) -> DateTimeColumns {
        DateTimeColumns(time: time, format: format, locale: .enUS)
    }

    @Test func theFormatSaysTheColumns() {
        #expect(columns(true).units == [.hour, .minute, .second])
        #expect(columns(true, "yyyy-MM-dd").units == [.hour, .minute, .second])
        #expect(columns(DatePickerTime(format: "HH:mm")).units == [.hour, .minute])
        #expect(columns(true, "h:mm a").units == [.hour, .minute, .meridiem])
        #expect(columns(DatePickerTime(format: "HH:mm", showMinute: false)).units == [.hour])
        #expect(columns(true, "'at' HH").units == [.hour])
    }

    @Test func stepsAndDisabledTimesThinTheOptions() {
        let every15 = columns(DatePickerTime(minuteStep: 15, hideDisabledOptions: true))
        let off = DisabledTimes(minutes: { $0 == 9 ? [30] : [] })
        #expect(every15.options(.minute, at: TimeOfDay(hour: 9), disabled: off).map(\.value) == [0, 15, 45])
        #expect(every15.options(.minute, at: TimeOfDay(hour: 10), disabled: off).map(\.value) == [0, 15, 30, 45])
        #expect(every15.valid(TimeOfDay(hour: 9, minute: 44, second: 7), disabled: off) == TimeOfDay(hour: 9, minute: 15, second: 7))
    }

    @Test func a12HourClockHasTheHoursOfItsHalfOfTheDay() {
        let clock = columns(DatePickerTime(use12Hours: true))
        let hours = clock.options(.hour, at: TimeOfDay(hour: 15), disabled: DisabledTimes())
        #expect(hours.map(\.label).prefix(3) == ["12", "01", "02"])
        #expect(hours.map(\.value).prefix(3) == [12, 13, 14])
        let halves = clock.options(.meridiem, at: nil, disabled: DisabledTimes(hours: Array(12 ..< 24)))
        #expect(halves.map(\.disabled) == [false, true])
    }

    @Test func theDialReadsItsRings() {
        let twelve = CGPoint(x: 112, y: 24), threeInside = CGPoint(x: 170, y: 112)
        #expect(DateClockFace.hour(at: twelve, use12Hours: false, afternoon: false) == 12)
        #expect(DateClockFace.hour(at: twelve, use12Hours: true, afternoon: false) == 0)
        #expect(DateClockFace.hour(at: threeInside, use12Hours: false, afternoon: false) == 15)
        #expect(DateClockFace.hour(at: threeInside, use12Hours: true, afternoon: true) == 15)
        // 58 minutes is nearer to the hour than to a quarter to it.
        #expect(DateClockFace.minute(at: DateClockFace.position(348, 88), of: [0, 15, 30, 45]) == 0)
    }
}

@MainActor
struct DatePickerModelTests {
    private final class Log {
        var values: [[Date?]] = []
        var picks: [Int] = []
        var focused: [Int] = []
        var closes = 0
    }

    private func make(_ value: [Date?] = [nil], _ change: (inout DatePickerSetup) -> Void = { _ in }) -> (DatePickerModel, Log) {
        var setup = DatePickerSetup()
        change(&setup)
        if setup.isRange {
            if setup.disabled.count == 1 { setup.disabled = [false, false] }
            if setup.allowEmpty.count == 1 { setup.allowEmpty = [false, false] }
        }
        let model = DatePickerModel(setup: setup, value: value)
        let log = Log()
        model.now = { day(2026, 12, 22, 10, 30) }
        model.changed = { log.values.append($0) }
        model.calendarChanged = { log.picks.append($1) }
        model.focus = { log.focused.append($0) }
        model.close = { [unowned model] in
            log.closes += 1
            model.closed()
        }
        return (model, log)
    }

    // MARK: One date

    @Test func aClickTakesTheDateAndCloses() {
        let (model, log) = make()
        model.open(0)
        #expect(model.page(0) == day(2026, 12, 22, 10, 30))
        model.pick(cell: day(2026, 12, 25))
        #expect(log.values == [[day(2026, 12, 25)]])
        #expect(log.closes == 1 && !model.isOpen)
        #expect(model.texts == ["2026-12-25"])
    }

    @Test func aYearIsAStepOnTheWayToADate() {
        let (model, log) = make()
        model.open(0)
        model.setMode(.year)
        model.pick(cell: day(2024, 1, 1))
        #expect(model.mode == .month)
        model.pick(cell: day(2024, 2, 1))
        #expect(model.mode == .date)
        #expect(calendar.isDate(model.page(0), equalTo: day(2024, 2, 1), toGranularity: .month))
        #expect(log.values.isEmpty)
        model.closed()
        model.open(0)
        #expect(model.mode == .date)
    }

    @Test func typingADateTakesItOnReturnOrOnceTheCardCloses() {
        let (model, log) = make()
        model.open(0)
        model.type("2030-01-0", 0)
        #expect(!model.handleKey(0))
        #expect(model.handleKey(36))
        #expect(log.values.isEmpty)
        model.type("2030-01-02", 0)
        #expect(model.page(0) == day(2030, 1, 2))
        model.closed()
        #expect(log.values == [[day(2030, 1, 2)]])
        model.open(0)
        model.type("2031", 0)
        #expect(model.handleKey(36))
        model.closed()
        #expect(model.texts == ["2030-01-02"])
    }

    @Test func escapeUndoesWhatWasTyped() {
        let (model, log) = make([day(2026, 1, 1)])
        model.open(0)
        model.type("2030-01-02", 0)
        model.trigger(0, .escape)
        model.closed()
        #expect(log.values.isEmpty)
        #expect(model.texts == ["2026-01-01"])
    }

    @Test func withATimeOnlyOKTakesTheDate() {
        let (model, log) = make { $0.time = true }
        model.open(0)
        #expect(!model.canConfirm)
        model.pick(cell: day(2026, 12, 25))
        model.pick(.hour, 9)
        model.pick(.minute, 45)
        #expect(log.values.isEmpty && log.closes == 0)
        #expect(model.texts == ["2026-12-25 09:45:00"])
        model.closed()
        #expect(log.values.isEmpty && model.texts == [""])
        model.open(0)
        model.pick(cell: day(2026, 12, 25))
        model.confirm()
        #expect(log.values == [[day(2026, 12, 25)]] && log.closes == 1)
    }

    @Test func aTimeMovedOffWhatIsOnOfferGoesToTheNearest() {
        let (model, _) = make {
            $0.time = DatePickerTime(minuteStep: 15, defaultOpenValue: DateEnds(day(2000, 1, 1, 8, 50), day(2000, 1, 1)))
            $0.disabledTime = { _, _, _ in DisabledTimes(hours: Array(0 ..< 9)) }
        }
        model.open(0)
        model.pick(cell: day(2026, 12, 25))
        #expect(model.draft == [day(2026, 12, 25, 9, 45)])
    }

    @Test func clearingAndPresetsAreTakenAtOnce() {
        let (model, log) = make([day(2026, 1, 1)]) {
            $0.time = true
            $0.presets = [("Later", { [day(2027, 1, 1, 8)] }), ("Never", { [day(1990, 1, 1)] })]
            $0.minDate = day(2000, 1, 1)
        }
        model.open(0)
        model.pick(preset: 1)
        #expect(log.values.isEmpty && log.closes == 0)
        model.pick(preset: 0)
        #expect(log.values == [[day(2027, 1, 1, 8)]])
        #expect(model.isCurrent(preset: 0))
        model.clear()
        #expect(log.values.last == [nil] && model.texts == [""])
    }

    @Test func pagesStopAtTheFirstAndLastDate() {
        let (model, _) = make([day(2019, 9, 3)]) {
            $0.minDate = day(2019, 8, 1)
            $0.maxDate = day(2020, 10, 31)
        }
        model.open(0)
        #expect(model.canTurn(by: -1, fast: false) && !model.canTurn(by: -1, fast: true))
        #expect(model.canTurn(by: 1, fast: true))
        model.turn(by: -1, fast: false)
        #expect(!model.canTurn(by: -1, fast: false))
        #expect(model.isOff(day(2019, 7, 31), .date) && !model.isOff(day(2019, 8, 1), .date))
        #expect(!model.isOff(day(2020, 1, 1), .year) && model.isOff(day(2021, 1, 1), .year))
    }

    @Test func aMonthIsOffOnlyWhenAllOfItIs() {
        let (model, _) = make { $0.picker = .month; $0.disabledDate = { date, _ in date < day(2026, 12, 23) } }
        #expect(!model.isOff(day(2026, 12, 1), .month))
        #expect(model.isOff(day(2026, 11, 1), .month))
    }

    @Test func theKeysMoveATileAndReturnPicksIt() {
        let (model, log) = make([day(2026, 11, 1)]) { $0.picker = .month }
        model.open(0)
        #expect(model.handleKey(125))
        #expect(model.keyCell == day(2027, 2, 1))
        #expect(calendar.component(.year, from: model.page(0)) == 2027)
        #expect(model.handleKey(36))
        #expect(log.values == [[day(2027, 2, 1)]])
        let (dates, _) = make()
        dates.open(0)
        #expect(!dates.handleKey(125))
    }

    // MARK: Several

    @Test func severalAreTakenTogetherAsTheCardCloses() {
        let (model, log) = make([day(2026, 1, 5)]) { $0.kind = .multiple }
        model.open(0)
        model.pick(cell: day(2026, 1, 9))
        model.pick(cell: day(2026, 1, 2))
        model.pick(cell: day(2026, 1, 9))
        #expect(log.values.isEmpty && log.closes == 0)
        model.closed()
        #expect(log.values == [[day(2026, 1, 2), day(2026, 1, 5)]])
        model.remove(day(2026, 1, 2))
        model.open(0)
        model.pick(cell: day(2026, 1, 5))
        model.closed()
        #expect(log.values.last == [])
    }

    // MARK: Ranges

    @Test func aRangeGoesFromItsStartToItsEnd() {
        let (model, log) = make { $0.kind = .range }
        model.open(0)
        #expect(model.pageCount == 2)
        model.pick(cell: day(2026, 12, 10))
        #expect(model.active == 1 && log.focused == [1] && log.closes == 0)
        model.enterField(1)
        model.hover(cell: day(2026, 12, 14))
        #expect(model.paint(day(2026, 12, 10)) == DateCellPaint(isPicked: true, band: .fromMiddle))
        #expect(model.paint(day(2026, 12, 12)) == DateCellPaint(band: .through))
        #expect(model.preview(1) == "2026-12-14" && model.preview(0) == nil)
        model.pick(cell: day(2026, 12, 15))
        #expect(log.values == [[day(2026, 12, 10), day(2026, 12, 15)]] && log.closes == 1)
        #expect(log.picks == [0, 1])
    }

    @Test func endsTheWrongWayRoundAreSwapped() {
        let (model, log) = make { $0.kind = .range }
        model.open(1)
        model.pick(cell: day(2026, 12, 10))
        #expect(model.active == 0)
        model.pick(cell: day(2026, 12, 20))
        #expect(log.values == [[day(2026, 12, 10), day(2026, 12, 20)]])
    }

    @Test func aRangeLeftHalfPickedIsUndone() {
        let (model, log) = make { $0.kind = .range }
        model.open(0)
        model.pick(cell: day(2026, 12, 10))
        model.closed()
        #expect(log.values.isEmpty && model.draft == [nil, nil])
        let (open, taken) = make { $0.kind = .range; $0.allowEmpty = [false, true] }
        open.open(0)
        open.pick(cell: day(2026, 12, 10))
        open.closed()
        #expect(taken.values == [[day(2026, 12, 10), nil]])
    }

    @Test func anEmptyStartLetsTheEndBePickedFirst() {
        let (model, log) = make { $0.kind = .range }
        model.open(0)
        model.enterField(1)
        #expect(model.active == 1)
        model.pick(cell: day(2026, 12, 20))
        #expect(model.active == 0)
        model.pick(cell: day(2026, 12, 10))
        #expect(log.values == [[day(2026, 12, 10), day(2026, 12, 20)]])
    }

    @Test func aRangeWithATimeIsConfirmedEndByEnd() {
        let (model, log) = make { $0.kind = .range; $0.time = true }
        model.open(0)
        #expect(model.pageCount == 1)
        model.pick(cell: day(2026, 12, 10))
        // Not left before it is confirmed.
        model.enterField(1)
        #expect(model.active == 0 && log.focused == [0])
        model.confirm()
        #expect(model.active == 1 && log.closes == 0)
        model.pick(cell: day(2026, 12, 11))
        model.confirm()
        #expect(log.values == [[day(2026, 12, 10), day(2026, 12, 11)]] && log.closes == 1)
    }

    @Test func oneEndCanBeChangedAlone() {
        let (model, log) = make([day(2026, 12, 10), day(2026, 12, 20)]) { $0.kind = .range }
        model.open(1)
        #expect(model.page(0) == day(2026, 12, 10))
        model.pick(cell: day(2026, 12, 25))
        #expect(log.values.isEmpty)
        model.closed()
        #expect(log.values == [[day(2026, 12, 10), day(2026, 12, 25)]])
    }

    @Test func anEndThatIsOffBoundsTheOther() {
        let (model, log) = make([day(2026, 12, 10), nil]) { $0.kind = .range; $0.disabled = [true, false] }
        model.open(1)
        #expect(model.isOff(day(2026, 12, 9), .date) && !model.isOff(day(2026, 12, 10), .date))
        model.pick(cell: day(2026, 12, 25))
        #expect(log.values == [[day(2026, 12, 10), day(2026, 12, 25)]])
        model.clear()
        #expect(log.values.last == [day(2026, 12, 10), nil])
    }

    @Test func theRulesAreToldTheEndAlreadyPicked() {
        let (model, _) = make {
            $0.kind = .range
            $0.disabledDate = { date, info in info.from.map { abs(date.timeIntervalSince($0)) > 7 * 86400 } ?? false }
        }
        model.open(0)
        #expect(!model.isOff(day(2026, 12, 31), .date))
        model.pick(cell: day(2026, 12, 10))
        #expect(model.isOff(day(2026, 12, 31), .date) && !model.isOff(day(2026, 12, 17), .date))
    }

    @Test func aValueKeptOutsideWins() {
        let (model, log) = make([day(2026, 1, 1)])
        model.take([day(2027, 2, 3)])
        #expect(model.texts == ["2027-02-03"] && log.values.isEmpty)
    }
}
