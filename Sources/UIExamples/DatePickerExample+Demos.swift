import SwiftUI
import ThemeKit
import NoraUI

// MARK: Times and limits

struct DatePickerTimes: View {
    var body: some View {
        ExampleBlock(
            title: "Choose Time",
            note: "showTime puts the time beside the days; picker .time picks a time alone. Its format decides which columns show, steps thin them, and changeOnScroll picks the row a column is scrolled to. Picking only fills the field: OK takes it.",
            code: DatePickerCode.time
        ) { DatePickerTimeDemo() }
        ExampleBlock(
            title: "Clock dial",
            note: "panel .clock shows a clock face in place of the columns: pick the hour, and the dial moves on to minutes. Drag around it or use the arrow keys. Seconds are a small stepper in the header; use12Hours adds AM and PM.",
            code: DatePickerCode.clock
        ) { DatePickerClockDemo() }
        ExampleBlock(title: "Limit Date Range", note: "minDate and maxDate turn off the cells outside them, and stop the header's buttons at them.", code: DatePickerCode.limits) {
            DatePickerColumn(width: 360) {
                DatePicker(defaultValue: exampleDate(2019, 9, 3), minDate: exampleDate(2019, 8, 1), maxDate: exampleDate(2020, 10, 31))
                DateRangePicker(
                    defaultValue: DateRange(exampleDate(2019, 9, 3), exampleDate(2019, 11, 22)),
                    minDate: exampleDate(2019, 8, 1), maxDate: exampleDate(2020, 10, 31)
                )
            }
        }
        ExampleBlock(
            title: "Disabled Date & Time",
            note: "disabledDate turns cells off on every panel; disabledTime the hours, minutes and seconds. In a range both are told the end already picked: the last picker keeps its end from being earlier than its start on the same day.",
            code: DatePickerCode.disabled
        ) { DatePickerDisabledDemo() }
        ExampleBlock(title: "Allow Empty", note: "The end may stay open: pick a start, then click outside.", code: DatePickerCode.allowEmpty) {
            DatePickerAllowEmptyDemo()
        }
        ExampleBlock(
            title: "Preset Ranges",
            note: "presets adds quick picks at the side. Each is worked out as it is pointed at or picked, so one relative to now stays right. Picking one takes it at once, even with a time.",
            code: DatePickerCode.presets
        ) { DatePickerPresetDemo() }
    }
}

private struct DatePickerTimeDemo: View {
    @State private var log = "—"

    var body: some View {
        DatePickerColumn {
            DatePicker(showTime: true, onChange: changed, onOk: { log = "onOk: \($0.formatted(.iso8601))" })
            DatePicker(format: "yyyy-MM-dd HH:mm", showTime: DatePickerTime(format: "HH:mm"), onChange: changed)
            DateRangePicker(format: "yyyy-MM-dd HH:mm", showTime: DatePickerTime(format: "HH:mm"), onChange: changed)
            DatePicker(picker: .time, onChange: changed)
            DatePicker(picker: .time, format: "h:mm a", showTime: DatePickerTime(use12Hours: true), onChange: changed)
            DatePicker(
                picker: .time, placeholder: "hourStep 2 · minuteStep 15 · secondStep 10",
                showTime: DatePickerTime(hourStep: 2, minuteStep: 15, secondStep: 10), onChange: changed
            )
            DatePicker(picker: .time, placeholder: "changeOnScroll", showTime: DatePickerTime(changeOnScroll: true), onChange: changed)
            DateRangePicker(picker: .time, onChange: changed)
            NoraUI.Text(log, type: .secondary)
        }
    }

    private func changed(_: Date?, _ text: String?) { log = "onChange: \(text.map { "\"\($0)\"" } ?? "nil")" }
    private func changed(_: DateRange, _ texts: DateEnds<String>) { log = "onChange: [\"\(texts.start)\", \"\(texts.end)\"]" }
}

private struct DatePickerClockDemo: View {
    @State private var log = "—"

    private let clock = DatePickerTime(panel: .clock)
    private let dayClock = DatePickerTime(format: "HH:mm", panel: .clock)

    var body: some View {
        DatePickerColumn {
            DatePicker(defaultValue: exampleDate(2026, 10, 14, 9, 30), picker: .time, format: "HH:mm", showTime: clock, onChange: changed)
            DatePicker(picker: .time, placeholder: "HH:mm:ss · seconds stepper", showTime: clock, onChange: changed)
            DatePicker(
                picker: .time, format: "h:mm a", placeholder: "h:mm a", showTime: DatePickerTime(use12Hours: true, panel: .clock), onChange: changed
            )
            DatePicker(
                picker: .time, format: "HH:mm", placeholder: "minuteStep 15 · no hours before 8",
                showTime: DatePickerTime(minuteStep: 15, panel: .clock), disabledTime: { _ in DisabledTimes(hours: Array(0 ..< 8)) }
            )
            DatePicker(format: "yyyy-MM-dd HH:mm", showTime: dayClock)
            DateRangePicker(picker: .time, format: "HH:mm", showTime: clock)
            DateRangePicker(format: "yyyy-MM-dd HH:mm", showTime: dayClock)
            NoraUI.Text(log, type: .secondary)
        }
    }

    private func changed(_: Date?, _ text: String?) { log = "onChange: \(text.map { "\"\($0)\"" } ?? "nil")" }
}

private struct DatePickerDisabledDemo: View {
    /// Today and the days before it.
    private static func isPast(_ date: Date, _: DisabledDateInfo) -> Bool {
        date < Calendar.current.startOfDay(for: .now).addingTimeInterval(86400)
    }

    private let midnight = Calendar.current.startOfDay(for: .now)

    var body: some View {
        DatePickerColumn {
            DatePicker(
                disabledDate: Self.isPast,
                showTime: DatePickerTime(defaultOpenValue: DateEnds(midnight, midnight)),
                disabledTime: { _ in
                    DisabledTimes(hours: Array(4 ..< 24), minutes: { _ in Array(30 ..< 60) }, seconds: { _, _ in [55, 56] })
                }
            )
            DatePicker(picker: .month, disabledDate: Self.isPast)
            DateRangePicker(disabledDate: Self.isPast)
            DateRangePicker(
                disabledDate: Self.isPast,
                showTime: DatePickerTime(
                    hideDisabledOptions: true, defaultOpenValue: DateEnds(midnight, midnight.addingTimeInterval(12 * 3600 - 1))
                ),
                disabledTime: { _, end, _ in
                    end == .start
                        ? DisabledTimes(hours: Array(4 ..< 24), minutes: { _ in Array(30 ..< 60) }, seconds: { _, _ in [55, 56] })
                        : DisabledTimes(hours: Array(20 ..< 24), minutes: { _ in Array(0 ... 30) }, seconds: { _, _ in [55, 56] })
                }
            )
            DateRangePicker(
                format: "yyyy-MM-dd HH:mm",
                placeholder: DateEnds("Start (from)", "End"),
                showTime: DatePickerTime(format: "HH:mm"),
                disabledTime: { date, end, from in
                    let calendar = Calendar.current
                    guard end == .end, let from, calendar.isDate(date, inSameDayAs: from) else { return DisabledTimes() }
                    let hour = calendar.component(.hour, from: from), minute = calendar.component(.minute, from: from)
                    return DisabledTimes(hours: Array(0 ..< hour), minutes: { $0 == hour ? Array(0 ..< minute) : [] })
                }
            )
        }
    }
}

private struct DatePickerAllowEmptyDemo: View {
    @State private var last: DateEnds<String>?

    var body: some View {
        DatePickerColumn {
            DateRangePicker(placeholder: DateEnds("Start date", "Till Now"), allowEmpty: DateEnds(false, true), onChange: { last = $1 })
            NoraUI.Text("onChange texts: \(last.map { "[\"\($0.start)\", \"\($0.end)\"]" } ?? "nil")", type: .secondary)
        }
    }
}

private struct DatePickerPresetDemo: View {
    @State private var log = "—"

    private static func ago(_ days: Int) -> Date { Calendar.current.date(byAdding: .day, value: -days, to: .now) ?? .now }
    private static func month(_ offset: Int) -> Date { Calendar.current.date(byAdding: .month, value: offset, to: .now) ?? .now }
    private static var thisMonth: DateInterval { Calendar.current.dateInterval(of: .month, for: .now) ?? DateInterval(start: .now, duration: 0) }

    private static let ranges = [
        DateRangePreset("Last 7 Days", DateRange(ago(7), .now)),
        DateRangePreset("Last 14 Days", DateRange(ago(14), .now)),
        DateRangePreset("Last 30 Days", DateRange(ago(30), .now)),
        DateRangePreset("Last 90 Days", DateRange(ago(90), .now)),
        DateRangePreset("This month", DateRange(thisMonth.start, thisMonth.end.addingTimeInterval(-1))),
    ]

    var body: some View {
        DatePickerColumn(width: 420) {
            DatePicker(
                placeholder: "Date presets",
                presets: [
                    DatePreset("Yesterday", Self.ago(1)),
                    DatePreset("Last Week", Self.ago(7)),
                    DatePreset("Last Month", Self.month(-1)),
                    DatePreset("Now", .now),
                    DatePreset("Start of month", Self.thisMonth.start),
                    DatePreset("Next Month", Self.month(1)),
                ],
                onChange: { log = "DatePicker: \($1 ?? "nil")" }
            )
            DateRangePicker(presets: Self.ranges, onChange: { log = "DateRangePicker: \($1.start) → \($1.end)" })
            DateRangePicker(
                format: "yyyy/MM/dd HH:mm:ss",
                showTime: true,
                presets: [
                    DateRangePreset("Now ~ EOD", DateRange(.now, Calendar.current.startOfDay(for: .now).addingTimeInterval(86399))),
                ] + Self.ranges,
                onChange: { log = "With a time: \($1.start) → \($1.end)" }
            )
            NoraUI.Text(log, type: .secondary)
        }
    }
}

// MARK: Views of your own

struct DatePickerCustoms: View {
    var body: some View {
        ExampleBlock(
            title: "Extra Footer",
            note: "extraFooter adds a view to the row under the panels, told which panel shows. The row is there only with it, showNow or something to confirm. The last picker puts an action in it.",
            code: DatePickerCode.footer
        ) { DatePickerFooterDemo() }
        ExampleBlock(title: "Customized panel render", note: "panelRender wraps the whole card, to put a heading or a note around the calendar.", code: DatePickerCode.panelRender) {
            DatePickerPanelRenderDemo()
        }
        ExampleBlock(
            title: "Customized Cell Rendering",
            note: "cellRender is given each cell of each panel with the look it would have; nil leaves it as it is. A time's cells tell their unit, and a range's which end is being picked.",
            code: DatePickerCode.cellRender
        ) { DatePickerCellDemo() }
        ExampleBlock(
            title: "Customize Panel",
            note: "panel puts a view of your own in place of one of the card's: onHover shows a date in the field, and onSelect picks it. okButton does the same for OK.",
            code: DatePickerCode.panel
        ) {
            DatePickerColumn {
                DatePicker(placeholder: "Pick by slider").panel(.date) { DatePickerSliderPanel(context: $0) }
                DatePicker(placeholder: "Your own OK", needConfirm: true).okButton { disabled, confirm in
                    NoraUI.Button("OK ✓", variant: .dashed, size: .small, disabled: disabled, action: confirm)
                }
            }
        }
        ExampleBlock(
            title: "Locale",
            note: "A DatePickerLocale holds the texts, the names of days and months, the placeholders and the day a week starts on. English is the only one built in; this one is made by the page.",
            code: DatePickerCode.locale
        ) { DatePickerLocaleDemo() }
        ExampleBlock(title: "Full width range picker", note: "Both inputs share the width.", code: DatePickerCode.fullWidth) {
            DateRangePicker(block: true).padding(16)
        }
    }
}

private struct DatePickerFooterDemo: View {
    @State private var expires: Date?

    var body: some View {
        DatePickerColumn {
            DatePicker().extraFooter { mode in SwiftUI.Text("extra footer · \(mode.rawValue) panel") }
            DatePicker(showTime: true).extraFooter { _ in SwiftUI.Text("extra footer") }
            DateRangePicker().extraFooter { _ in SwiftUI.Text("extra footer") }
            DateRangePicker(showTime: true).extraFooter { _ in SwiftUI.Text("extra footer") }
            DatePicker(picker: .month).extraFooter { _ in SwiftUI.Text("extra footer") }
            DatePicker(placeholder: "showNow", showNow: true)
            DateRangePicker(showNow: true)
            NoraUI.Text("The footer can hold actions too:", type: .secondary)
            DatePicker(value: $expires, placeholder: "Expiry date", minDate: .now)
                .extraFooter { _ in NoraUI.Button("Never expires", size: .small) { expires = nil } }
        }
    }
}

private struct DatePickerPanelRenderDemo: View {
    var body: some View {
        DatePickerColumn {
            DatePicker().panelRender { titled("Pick a due date", $0) }
            DatePicker(presets: [DatePreset("Tomorrow", .now.addingTimeInterval(86400))]).panelRender { panel in
                HStack(alignment: .top, spacing: 0) {
                    panel
                    VStack(alignment: .leading, spacing: 4) {
                        NoraUI.Text("Tips", strong: true)
                        NoraUI.Text("Weekends are fine. The deadline is end of day in your time zone.", type: .secondary, fontSize: 12)
                    }
                    .padding(12)
                    .frame(width: 140, alignment: .leading)
                }
            }
            DateRangePicker().panelRender { titled("Pick a stay", $0) }
        }
    }

    private func titled(_ title: String, _ panel: AnyView) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            NoraUI.Text(title, strong: true).padding(.top, 8).padding(.horizontal, 12)
            panel
        }
    }
}

private struct DatePickerCellDemo: View {
    var body: some View {
        DatePickerColumn {
            DatePicker().cellRender(firstRinged)
            DateRangePicker().cellRender(firstRinged)
            DatePicker(picker: .month).cellRender(marked)
            DateRangePicker(picker: .quarter).cellRender(marked)
            DateRangePicker(picker: .year).cellRender(marked)
            DatePicker(showTime: true).cellRender(hoursMarked)
        }
    }

    /// A ring around the first of each month.
    private func firstRinged(_ cell: DatePickerCell) -> (some View)? {
        guard cell.panel == .date, let date = cell.date, Calendar.current.component(.day, from: date) == 1 else { return nil as AnyView? }
        return AnyView(cell.origin.overlay(Circle().strokeBorder(Color.themed { $0.content.primary }, lineWidth: 1)))
    }

    /// The first month and quarter, every fifth year and every half century.
    private func marked(_ cell: DatePickerCell) -> (some View)? {
        guard let date = cell.date else { return nil as AnyView? }
        let parts = Calendar.current.dateComponents([.year, .month], from: date)
        let isMarked = switch cell.panel {
        case .month, .quarter: parts.month == 1
        case .year: (parts.year ?? 0) % 5 == 0
        case .decade: (parts.year ?? 0) % 50 == 0
        default: false
        }
        return isMarked ? AnyView(cell.origin.overlay(alignment: .bottom) { dot(cell.end == .end ? .hueOrange : .hueGreen) }) : nil
    }

    private func hoursMarked(_ cell: DatePickerCell) -> (some View)? {
        switch cell.value {
        case let .time(.hour, hour) where hour % 6 == 0: AnyView(cell.origin.overlay(alignment: .trailing) { dot(.hueBlue).padding(6) })
        case let .time(.minute, minute) where minute % 15 == 0: AnyView(cell.origin.overlay(alignment: .trailing) { dot(.hueGreen).padding(6) })
        default: nil as AnyView?
        }
    }

    private func dot(_ color: Color) -> some View {
        Circle().fill(color).frame(width: 4, height: 4).padding(.bottom, 3)
    }
}

private struct DatePickerSliderPanel: View {
    let context: DatePickerPanelContext

    private let today = Calendar.current.startOfDay(for: .now)
    @State private var days = 0.0

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            NoraUI.Text("In \(Int(days)) days", strong: true)
            NoraUI.Text(date(days).formatted(date: .complete, time: .omitted), type: .secondary)
            NoraUI.Slider(value: $days, max: 30, onChange: { context.onHover(date($0)) }, onChangeComplete: { context.onSelect(date($0)) })
            HStack(spacing: 8) {
                ForEach([1.0, 7, 14], id: \.self) { days in
                    NoraUI.Button("+\(Int(days))d", size: .small) { context.onSelect(date(days)) }
                }
            }
        }
        .padding(16)
        .frame(width: 280)
        .onAppear { days = Double(context.value.flatMap { Calendar.current.dateComponents([.day], from: today, to: $0).day } ?? 0) }
    }

    private func date(_ days: Double) -> Date { Calendar.current.date(byAdding: .day, value: Int(days), to: today) ?? today }
}

private struct DatePickerLocaleDemo: View {
    @State private var isChinese = true

    private static let chinese = DatePickerLocale(
        identifier: "zh_CN", firstWeekday: 2, minimumDaysInFirstWeek: 4,
        shortWeekdays: ["日", "一", "二", "三", "四", "五", "六"],
        shortMonths: (1 ... 12).map { "\($0)月" },
        yearFormat: "yyyy年", monthBeforeYear: false,
        today: "今天", now: "此刻", ok: "确定", am: "上午", pm: "下午",
        placeholders: [.date: "请选择日期", .week: "请选择周", .month: "请选择月份", .quarter: "请选择季度", .year: "请选择年份", .time: "请选择时间"],
        rangePlaceholders: [.date: DateEnds("开始日期", "结束日期"), .quarter: DateEnds("开始季度", "结束季度")]
    )

    var body: some View {
        let locale = isChinese ? Self.chinese : .enUS
        DatePickerColumn {
            Segmented(options: [SegmentedOption(value: false, label: "English"), SegmentedOption(value: true, label: "简体中文")], value: $isChinese)
            DatePicker(showNow: true, locale: locale)
            DatePicker(picker: .week, locale: locale)
            DatePicker(defaultValue: exampleDate(2026, 10, 14, 9, 30), showTime: true, locale: locale)
            DateRangePicker(locale: locale)
            DateRangePicker(picker: .quarter, locale: locale)
            DatePicker(picker: .time, locale: locale)
        }
    }
}

// MARK: Inside others, and controlled

struct DatePickerHosts: View {
    var body: some View {
        ExampleBlock(title: "Inside Modal and Popover", note: "Picking a date neither closes what the picker is in nor takes the keyboard from it.", code: DatePickerCode.nested) {
            DatePickerNestedDemo()
        }
        ExampleBlock(
            title: "Controlled Panels",
            note: "mode is the panel that shows, kept by you. The first picker starts on months, the second opens on its time each time, and a range keeps the panels of both its ends.",
            code: DatePickerCode.mode
        ) { DatePickerModeDemo() }
        ExampleBlock(title: "Controlled open and panel date", note: "open is whether the card is up, and pickerValue the date whose page shows.", code: DatePickerCode.controlled) {
            DatePickerControlledDemo()
        }
    }
}

private struct DatePickerNestedDemo: View {
    @State private var open = false

    var body: some View {
        HStack(spacing: 8) {
            NoraUI.Button("Open Modal") { open = true }
            Popover(trigger: .click, placement: .bottom) {
                VStack(alignment: .leading, spacing: 12) {
                    DatePicker()
                    DateRangePicker()
                }
                .frame(width: 280, alignment: .leading)
            } label: {
                NoraUI.Button("Open Popover")
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        Modal(open: open, title: "Pick dates", noFooter: true, onCancel: { open = false }) {
            VStack(alignment: .leading, spacing: 12) {
                NoraUI.Text("Picking a date keeps the modal open.", type: .secondary)
                DatePicker()
                DateRangePicker()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct DatePickerModeDemo: View {
    @State private var mode = DatePanelMode.month
    @State private var timeMode = DatePanelMode.time
    @State private var modes = DateEnds(DatePanelMode.year, .year)

    var body: some View {
        DatePickerColumn(width: 360) {
            VStack(alignment: .leading, spacing: 4) {
                DatePicker(mode: $mode)
                NoraUI.Text("mode: \(mode.rawValue)", type: .secondary)
            }
            VStack(alignment: .leading, spacing: 4) {
                DatePicker(showTime: true, mode: $timeMode, onOpenChange: { if $0 { timeMode = .time } })
                NoraUI.Text("mode: \(timeMode.rawValue)", type: .secondary)
            }
            VStack(alignment: .leading, spacing: 4) {
                DateRangePicker(mode: $modes)
                NoraUI.Text("mode: [\(modes.start.rawValue), \(modes.end.rawValue)]", type: .secondary)
            }
        }
    }
}

private struct DatePickerControlledDemo: View {
    @State private var open = false
    @State private var page = Date.now
    @State private var events: [String] = []

    var body: some View {
        DatePickerColumn(width: 420) {
            HStack(spacing: 8) {
                NoraUI.Button(open ? "Close" : "Open") { open.toggle() }
                NoraUI.Button("Jump to next January") {
                    let year = Calendar.current.component(.year, from: .now)
                    page = exampleDate(year + 1, 1, 1)
                }
            }
            DatePicker(
                inputReadOnly: true, pickerValue: $page, open: $open,
                onOpenChange: { log("openChange \($0)") },
                onPanelChange: { log("panelChange \(Self.month($0)) \($1.rawValue)") },
                onFocus: { log("focus") },
                onBlur: { log("blur") }
            )
            NoraUI.Text("panel: \(Self.month(page))", type: .secondary)
            ExampleCode(events.isEmpty ? "no events yet" : events.joined(separator: " · "))
        }
    }

    private static func month(_ date: Date) -> String { date.formatted(.iso8601.year().month().dateSeparator(.dash)) }

    private func log(_ event: String) { events = Array(([event] + events).prefix(4)) }
}
