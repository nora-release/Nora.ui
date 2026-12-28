import SwiftUI
import ThemeKit

struct DatePickerAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("Common", "Both DatePicker and DateRangePicker take these.", common)
            section("DatePicker", "onChange is given the date and how it is written, both nil once it is cleared. With values, both are lists.", single)
            section("DateRangePicker", "DateEnds holds one of something for each end; true and false stand for both.", range)
            section("DatePickerTime", "What showTime takes in place of true.", time)
            section("Views of your own", "Chained onto either picker.", views)
        }
    }

    @ViewBuilder private func section(_ title: String, _ note: String, _ rows: [APITable.Row]) -> some View {
        SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
        SwiftUI.Text(note).font(.app(size: 12)).foregroundStyle(.textTertiary).fixedSize(horizontal: false, vertical: true)
        APITable(rows: rows)
    }

    private let common: [APITable.Row] = [
        .init(property: "picker", description: "What is picked", type: "DatePickerMode", defaultValue: ".date"),
        .init(property: "format", description: "How dates are written and read: a pattern, several, or a closure", type: "DatePickerFormat?", defaultValue: "per picker"),
        .init(property: "label", description: "Its name, above the field", type: "String?", defaultValue: "-"),
        .init(property: "size", description: "The field's size", type: "InputSize", defaultValue: ".middle"),
        .init(property: "variant", description: "The field's look", type: "DatePickerVariant?", defaultValue: ".outlined (light) / .filled (dark)"),
        .init(property: "status", description: "Marks the field as wrong, or worth a look", type: "DatePickerStatus?", defaultValue: "-"),
        .init(property: "shadow", description: "Adds a shadow under the field", type: "Bool", defaultValue: "false"),
        .init(property: "block", description: "Fills the width in place of fitting the date", type: "Bool", defaultValue: "false"),
        .init(property: "prefix", description: "What comes before the date", type: "InputSlot?", defaultValue: "-"),
        .init(property: "suffixIcon", description: "The icon after it", type: "Hugeicon?", defaultValue: "a calendar, or a clock"),
        .init(property: "placement", description: "Where the card opens", type: "Placement", defaultValue: ".bottomLeft"),
        .init(property: "allowClear", description: "Shows a button that empties the field", type: "Bool", defaultValue: "true"),
        .init(property: "inputReadOnly", description: "Leaves the picking to the card", type: "Bool", defaultValue: "false"),
        .init(property: "preserveInvalidOnBlur", description: "Keeps text that is no date once the field is left", type: "Bool", defaultValue: "false"),
        .init(property: "minDate / maxDate", description: "The first and last date, which the pages stop at", type: "Date?", defaultValue: "-"),
        .init(property: "disabledDate", description: "Tells which dates are off, given the panel and the end of a range already picked", type: "(Date, DisabledDateInfo) -> Bool", defaultValue: "-"),
        .init(property: "showTime", description: "Picks a time too; for .time, how it is picked", type: "DatePickerTime", defaultValue: "false"),
        .init(property: "needConfirm", description: "Takes the date only once OK is clicked", type: "Bool?", defaultValue: "true with a time"),
        .init(property: "showNow", description: "Shows the Today or Now button", type: "Bool", defaultValue: "false"),
        .init(property: "showWeek", description: "Numbers the weeks", type: "Bool?", defaultValue: "true for .week"),
        .init(property: "fixedWeeks", description: "Always six rows of weeks; else as many as the month spans", type: "Bool", defaultValue: "true"),
        .init(property: "previewValue", description: "Shows the date pointed at in the field", type: "Bool", defaultValue: "true"),
        .init(property: "locale", description: "Texts, names, and the day a week starts on", type: "DatePickerLocale", defaultValue: ".enUS"),
        .init(property: "open / defaultOpen", description: "Whether the card is open (controlled / at first)", type: "Binding<Bool>? / Bool", defaultValue: "- / false"),
        .init(property: "onClear", description: "Called as the field is emptied with its button", type: "() -> Void", defaultValue: "-"),
        .init(property: "onOpenChange", description: "Called as the card opens or closes", type: "(Bool) -> Void", defaultValue: "-"),
    ]

    private let single: [APITable.Row] = [
        .init(property: "value / defaultValue", description: "The date (controlled / at first)", type: "Binding<Date?>? / Date?", defaultValue: "-"),
        .init(property: "values / defaultValues", description: "Several dates in place of one; not with a time", type: "Binding<[Date]>? / [Date]", defaultValue: "-"),
        .init(property: "maxTagCount", description: "With values: how many show as tags, or as many as fit", type: "DateTagCount?", defaultValue: "-"),
        .init(property: "order", description: "With values: keeps them in order of date", type: "Bool", defaultValue: "true"),
        .init(property: "placeholder", description: "What the field says while it is empty", type: "String?", defaultValue: "per picker"),
        .init(property: "disabled", description: "Greys it out and stops it", type: "Bool", defaultValue: "false"),
        .init(property: "disabledTime", description: "The times that are off on a date", type: "(Date) -> DisabledTimes", defaultValue: "-"),
        .init(property: "presets", description: "Dates to pick at once", type: "[DatePreset]", defaultValue: "[]"),
        .init(property: "defaultPickerValue", description: "The date whose page the card opens on", type: "Date?", defaultValue: "-"),
        .init(property: "pickerValue", description: "The date whose page shows (controlled)", type: "Binding<Date>?", defaultValue: "-"),
        .init(property: "mode", description: "The panel that shows (controlled)", type: "Binding<DatePanelMode>?", defaultValue: "-"),
        .init(property: "onChange", description: "Called with the date taken and how it is written", type: "(Date?, String?) -> Void", defaultValue: "-"),
        .init(property: "onCalendarChange", description: "Called with each date picked, before it is taken", type: "(Date?, String?) -> Void", defaultValue: "-"),
        .init(property: "onOk", description: "Called as OK is clicked", type: "(Date) -> Void", defaultValue: "-"),
        .init(property: "onPanelChange", description: "Called with the page and the panel as either changes", type: "(Date, DatePanelMode) -> Void", defaultValue: "-"),
        .init(property: "onFocus / onBlur", description: "Called as the field takes or leaves the keyboard", type: "() -> Void", defaultValue: "-"),
    ]

    private let range: [APITable.Row] = [
        .init(property: "value / defaultValue", description: "The range (controlled / at first)", type: "Binding<DateRange>? / DateRange", defaultValue: "- / empty"),
        .init(property: "placeholder", description: "What each input says while it is empty", type: "DateEnds<String>?", defaultValue: "per picker"),
        .init(property: "separator", description: "What is between the two inputs", type: "InputSlot?", defaultValue: "an arrow"),
        .init(property: "disabled", description: "Turns off the picker, or one end of it", type: "DateEnds<Bool>", defaultValue: "false"),
        .init(property: "allowEmpty", description: "Whether an end may stay open", type: "DateEnds<Bool>", defaultValue: "false"),
        .init(property: "order", description: "Swaps the ends when they are the wrong way round", type: "Bool", defaultValue: "true"),
        .init(property: "disabledTime", description: "The times that are off at an end, given the other once it is picked", type: "(Date, DateRangeEnd, Date?) -> DisabledTimes", defaultValue: "-"),
        .init(property: "presets", description: "Ranges to pick at once", type: "[DateRangePreset]", defaultValue: "[]"),
        .init(property: "defaultPickerValue", description: "The dates whose pages the card opens on", type: "DateEnds<Date>?", defaultValue: "-"),
        .init(property: "pickerValue", description: "The dates whose pages show (controlled)", type: "Binding<DateEnds<Date>>?", defaultValue: "-"),
        .init(property: "mode", description: "The panels of both ends (controlled)", type: "Binding<DateEnds<DatePanelMode>>?", defaultValue: "-"),
        .init(property: "onChange", description: "Called with the range taken and how its ends are written", type: "(DateRange, DateEnds<String>) -> Void", defaultValue: "-"),
        .init(property: "onCalendarChange", description: "Called with each end picked, before the range is taken", type: "(DateRange, DateEnds<String>, DateRangeEnd) -> Void", defaultValue: "-"),
        .init(property: "onOk", description: "Called as OK is clicked", type: "(DateRange) -> Void", defaultValue: "-"),
        .init(property: "onPanelChange", description: "Called with the pages and the panels as they change", type: "(DateEnds<Date>, DateEnds<DatePanelMode>) -> Void", defaultValue: "-"),
        .init(property: "onFocus / onBlur", description: "Called as an input takes or leaves the keyboard", type: "(DateRangeEnd) -> Void", defaultValue: "-"),
    ]

    private let time: [APITable.Row] = [
        .init(property: "format", description: "Decides which columns show", type: "String?", defaultValue: "HH:mm:ss"),
        .init(property: "showHour / showMinute / showSecond", description: "Shows or hides a column", type: "Bool?", defaultValue: "from format"),
        .init(property: "use12Hours", description: "A 12-hour clock with AM and PM", type: "Bool", defaultValue: "false"),
        .init(property: "hourStep / minuteStep / secondStep", description: "The step between options", type: "Int", defaultValue: "1"),
        .init(property: "hideDisabledOptions", description: "Leaves out the times that are off", type: "Bool", defaultValue: "false"),
        .init(property: "defaultOpenValue", description: "The time a date gets before one is picked, for each end", type: "DateEnds<Date>?", defaultValue: "-"),
        .init(property: "changeOnScroll", description: "Picks the row a column is scrolled to", type: "Bool", defaultValue: "false"),
        .init(property: "panel", description: "Columns to scroll, or a clock face", type: "DatePickerTimePanel", defaultValue: ".columns"),
    ]

    private let views: [APITable.Row] = [
        .init(property: "extraFooter", description: "Adds a view to the row under the panels", type: "(DatePanelMode) -> View", defaultValue: "-"),
        .init(property: "panelRender", description: "Wraps the whole card", type: "(AnyView) -> View", defaultValue: "-"),
        .init(property: "cellRender", description: "Draws a cell of any panel; nil leaves it as it is", type: "(DatePickerCell) -> View?", defaultValue: "-"),
        .init(property: "panel", description: "Puts a panel of your own in place of one", type: "(DatePanelMode, (DatePickerPanelContext) -> View)", defaultValue: "-"),
        .init(property: "okButton", description: "Puts a button of your own in place of OK", type: "(Bool, () -> Void) -> View", defaultValue: "-"),
        .init(property: "tagRender", description: "With values: draws each date's tag", type: "(Date, String, () -> Void) -> View", defaultValue: "-"),
    ]
}
