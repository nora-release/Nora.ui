import SwiftUI
import ThemeKit
import NoraUI

/// DatePicker, laid out as LobeHub UI documents it: a playground, what can be picked, sizes,
/// ranges, several dates, formats, times, limits, views of your own, then the parameters.
struct DatePickerExample: View {
    var body: some View {
        ExamplePage(title: "DatePicker", summary: "Date, week, month, quarter, year and time picking with an input to type in, plus a range picker with two panels.") {
            DatePickerPlayground()
            DatePickerBasics()
            DatePickerTimes()
            DatePickerCustoms()
            DatePickerHosts()
            DatePickerAPIs()
        }
    }
}

/// A date in a fixed place, for the demos.
func exampleDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
    Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)) ?? .now
}

/// A demo's pickers under each other, at the left of a column in the middle.
struct DatePickerColumn<Content: View>: View {
    var width: CGFloat = 400
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .frame(maxWidth: width, alignment: .leading)
            .padding(16)
            .frame(maxWidth: .infinity)
    }
}

// MARK: Playground

private struct DatePickerPlayground: View {
    private enum Status: String, CaseIterable { case none, warning, error }

    private static let placements: [Placement] = [.bottomLeft, .bottomRight, .topLeft, .topRight]

    @State private var allowClear = true
    @State private var disabled = false
    @State private var inputReadOnly = false
    @State private var needConfirm = false
    @State private var picker = DatePickerMode.date
    @State private var placeholder = ""
    @State private var placement = Placement.bottomLeft
    @State private var range = false
    @State private var shadow = false
    @State private var showNow = false
    @State private var showTime = false
    @State private var showWeek = false
    @State private var size = InputSize.middle
    @State private var status = Status.none
    @State private var variant = DatePickerVariant.outlined

    private var pickerStatus: DatePickerStatus? {
        switch status {
        case .none: nil
        case .warning: .warning
        case .error: .error
        }
    }

    var body: some View {
        ExampleBlock(title: "Playground", code: DatePickerCode.playground(picker: picker, range: range, showTime: showTime, size: size, variant: variant)) {
            ExampleControl(name: "allowClear", value: $allowClear)
            ExampleControl(name: "disabled", value: $disabled)
            ExampleControl(name: "inputReadOnly", value: $inputReadOnly)
            ExampleControl(name: "needConfirm", value: $needConfirm)
            ExampleControl(name: "picker", values: DatePickerMode.allCases, value: $picker)
            ExampleTextControl(name: "placeholder", value: $placeholder)
            ExampleControl(name: "placement", values: Self.placements, value: $placement)
            ExampleControl(name: "range", value: $range)
            Group {
                ExampleControl(name: "shadow", value: $shadow)
                ExampleControl(name: "showNow", value: $showNow)
                ExampleControl(name: "showTime", value: $showTime)
                ExampleControl(name: "showWeek", value: $showWeek)
                ExampleControl(name: "size", values: InputSize.allCases, value: $size)
                ExampleControl(name: "status", values: Status.allCases, value: $status)
                ExampleControl(name: "variant", values: DatePickerVariant.allCases, value: $variant)
            }
        } content: {
            Group {
                if range {
                    DateRangePicker(
                        picker: picker, size: size, variant: variant, status: pickerStatus, shadow: shadow, placement: placement,
                        disabled: DateEnds(disabled, disabled), allowClear: allowClear, inputReadOnly: inputReadOnly,
                        showTime: DatePickerTime(showTime), needConfirm: needConfirm ? true : nil, showNow: showNow, showWeek: showWeek
                    )
                } else {
                    DatePicker(
                        picker: picker, placeholder: placeholder.isEmpty ? nil : placeholder, size: size, variant: variant,
                        status: pickerStatus, shadow: shadow, placement: placement, disabled: disabled, allowClear: allowClear,
                        inputReadOnly: inputReadOnly, showTime: DatePickerTime(showTime), needConfirm: needConfirm ? true : nil,
                        showNow: showNow, showWeek: showWeek
                    )
                }
            }
            .frame(maxWidth: .infinity, minHeight: 320)
        }
    }
}

// MARK: What is picked, sizes and placement, ranges, several

private struct DatePickerBasics: View {
    var body: some View {
        ExampleBlock(
            title: "Basic",
            note: "picker switches between date, week, month, quarter and year; each has its own format and placeholder. The year panel shows a decade, and its header drills up to a century of decades. The input can be typed in: a date in the format is read as you type, and taken on Return or once the field is left.",
            code: DatePickerCode.basic
        ) { DatePickerBasicDemo() }
        ExampleBlock(
            title: "Three Sizes",
            note: "The field is as wide as its date, so it does not squeeze what is beside it; block fills the width. The card keeps its own width.",
            code: DatePickerCode.size
        ) { DatePickerSizeDemo() }
        ExampleBlock(
            title: "Placement",
            note: "The card flips to the other side when there is no room, and shifts sideways to stay on screen.",
            code: DatePickerCode.placement
        ) { DatePickerPlacementDemo() }
        ExampleBlock(
            title: "Range Picker",
            note: "Takes and gives a DateRange. week, month, quarter and year show two panels in a row too; showTime picks a time at each end. onFocus, onBlur and onCalendarChange tell which end they are about: focus or pick in the first picker to see it.",
            code: DatePickerCode.range
        ) { DatePickerRangeDemo() }
        ExampleBlock(
            title: "Multiple",
            note: "values picks several dates on any picker. A click on a picked cell takes it out again, as does a tag's button. Each click calls onCalendarChange, and onChange is called once with the whole list as the card closes. maxTagCount .responsive fits as many tags as the width allows and folds the rest.",
            code: DatePickerCode.multiple
        ) {
            DatePickerColumn(width: 268) {
                ForEach(InputSize.allCases, id: \.self) { size in
                    DatePicker(
                        values: nil, defaultValues: [exampleDate(2000, 1, 1), exampleDate(2000, 1, 3), exampleDate(2000, 1, 5)],
                        maxTagCount: .responsive, size: size
                    )
                }
            }
        }
        ExampleBlock(
            title: "Date Format",
            note: "A pattern writes the date and reads what is typed; of several, the first writes and each is tried in turn. A closure only writes; give it patterns to read with, and typing works beside it.",
            code: DatePickerCode.format
        ) { DatePickerFormatDemo() }
    }
}

private struct DatePickerBasicDemo: View {
    @State private var last: String?

    var body: some View {
        DatePickerColumn(width: 280) {
            ForEach([DatePickerMode.date, .week, .month, .quarter, .year], id: \.self) { picker in
                DatePicker(picker: picker, onChange: { last = $1 })
            }
            NoraUI.Text("onChange text: \(last.map { "\"\($0)\"" } ?? "nil")", type: .secondary)
        }
    }
}

private struct DatePickerSizeDemo: View {
    private let dates = [exampleDate(2026, 1, 1), exampleDate(2026, 1, 3), exampleDate(2026, 1, 5)]

    var body: some View {
        DatePickerColumn(width: 760) {
            NoraUI.Text("Sizes", type: .secondary)
            HStack(spacing: 8) {
                ForEach(InputSize.allCases, id: \.self) { DatePicker(size: $0) }
            }
            HStack(spacing: 8) {
                ForEach(InputSize.allCases, id: \.self) { DateRangePicker(size: $0) }
            }
            NoraUI.Text("Sized to its date: in a row it keeps its width", type: .secondary)
            HStack(spacing: 8) {
                DatePicker()
                Input(placeholder: "Sibling input")
            }
            HStack(spacing: 8) {
                DateRangePicker(showTime: true)
                Input(placeholder: "Sibling input")
            }
            HStack(spacing: 8) {
                DatePicker(values: nil, defaultValues: dates)
                Input(placeholder: "Sibling input")
            }
            NoraUI.Text("block fills the width; the card keeps its own", type: .secondary)
            DatePicker(block: true)
            DateRangePicker(block: true)
            DatePicker(values: nil, defaultValues: dates, maxTagCount: .responsive, block: true)
        }
    }
}

private struct DatePickerPlacementDemo: View {
    @State private var placement = Placement.bottomLeft

    var body: some View {
        DatePickerColumn(width: 760) {
            Segmented(
                options: [Placement.bottomLeft, .bottomRight, .topLeft, .topRight].map { SegmentedOption(value: $0, label: $0.rawValue) },
                value: $placement
            )
            HStack(spacing: 8) {
                DatePicker(placement: placement)
                Spacer(minLength: 0)
                DateRangePicker(placement: placement)
                Spacer(minLength: 0)
                DatePicker(placement: placement)
            }
        }
    }
}

private struct DatePickerRangeDemo: View {
    @State private var range = DateRange()
    @State private var last: DateEnds<String>?
    @State private var event = "—"

    var body: some View {
        DatePickerColumn {
            DateRangePicker(
                value: $range,
                onChange: { last = $1 },
                onCalendarChange: { event = "calendarChange \($2.rawValue): \(Self.written($1))" },
                onFocus: { event = "focus \($0.rawValue)" },
                onBlur: { event = "blur \($0.rawValue)" }
            )
            DateRangePicker(showTime: true, onChange: { last = $1 })
            ForEach([DatePickerMode.week, .month, .quarter, .year], id: \.self) { picker in
                DateRangePicker(picker: picker, onChange: { last = $1 })
            }
            NoraUI.Text("Last event (first picker): \(event)", type: .secondary)
            NoraUI.Text("onChange texts: \(last.map(Self.written) ?? "nil")", type: .secondary)
        }
    }

    static func written(_ ends: DateEnds<String>) -> String { "[\"\(ends.start)\", \"\(ends.end)\"]" }
}

private struct DatePickerFormatDemo: View {
    @State private var last: String?

    private static let weekFormat = DatePickerFormat { date in
        let calendar = Calendar(identifier: .gregorian)
        guard let week = calendar.dateInterval(of: .weekOfYear, for: date) else { return "" }
        let style = Date.FormatStyle().month(.twoDigits).day(.twoDigits)
        return "\(week.start.formatted(style)) ~ \(week.end.addingTimeInterval(-1).formatted(style))"
    }

    private static let customFormat = DatePickerFormat { "custom format: \($0.formatted(.iso8601.year().month().day().dateSeparator(.dash)))" }

    var body: some View {
        DatePickerColumn(width: 320) {
            DatePicker(defaultValue: exampleDate(2015, 1, 1), format: "yyyy/MM/dd", onChange: { last = $1 })
            DatePicker(
                defaultValue: exampleDate(2015, 1, 1), format: ["dd/MM/yyyy", "dd/MM/yy", "dd-MM-yyyy", "dd-MM-yy"], onChange: { last = $1 }
            )
            DatePicker(defaultValue: exampleDate(2015, 1, 1), picker: .month, format: "yyyy/MM", onChange: { last = $1 })
            DatePicker(defaultValue: .now, picker: .week, format: Self.weekFormat, onChange: { last = $1 })
            DateRangePicker(defaultValue: DateRange(exampleDate(2015, 1, 1), exampleDate(2015, 1, 1)), format: "yyyy/MM/dd")
            DatePicker(defaultValue: exampleDate(2015, 1, 1), format: Self.customFormat, onChange: { last = $1 })
            NoraUI.Text("onChange text: \(last.map { "\"\($0)\"" } ?? "nil")", type: .secondary)
        }
    }
}
