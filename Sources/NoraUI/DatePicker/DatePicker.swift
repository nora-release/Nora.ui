import Hugeicons
import SwiftUI

/// Picks a date, a week, a month, a quarter, a year or a time: typed into the field, or picked in
/// the card that opens under it. Given `values`, it picks several.
public struct DatePicker: View {
    private var setup: DatePickerSetup
    private let links: DatePickerLinks
    private let initial: [Date?]

    /// - Parameters:
    ///   - value: The date, kept by you; else it starts at `defaultValue`.
    ///   - picker: What is picked.
    ///   - format: How the date is written and read; each `picker` has its own.
    ///   - placeholder: What the field says while it is empty.
    ///   - label: Its name, above the field.
    ///   - block: Fills the width in place of fitting the date.
    ///   - prefix: What comes before the date.
    ///   - suffixIcon: The icon after it; a calendar or a clock otherwise.
    ///   - disabled: Greys it out and stops it.
    ///   - allowClear: Offers a button that empties it while it is pointed at.
    ///   - inputReadOnly: Leaves the picking to the card.
    ///   - preserveInvalidOnBlur: Keeps text that is no date once the field is left.
    ///   - minDate: The first date that can be picked, which the pages stop at.
    ///   - maxDate: The last one.
    ///   - disabledDate: Tells which dates cannot be picked, on every panel.
    ///   - showTime: Picks a time too; for `.time`, how it is picked.
    ///   - disabledTime: The times that cannot be picked on a date.
    ///   - needConfirm: Takes the date only once OK is clicked; so it is with a time.
    ///   - showNow: Offers today, or now.
    ///   - showWeek: Numbers the weeks.
    ///   - fixedWeeks: Always shows six weeks; else as many as the month spans.
    ///   - presets: Dates to pick at once.
    ///   - previewValue: Shows the date pointed at in the field.
    ///   - defaultPickerValue: The date whose page the card opens on.
    ///   - pickerValue: The date whose page shows, kept by you.
    ///   - mode: The panel that shows, kept by you.
    ///   - open: Whether the card is open, kept by you.
    ///   - onChange: Called with the date taken and how it is written; both nil once cleared.
    ///   - onCalendarChange: Called with each date picked, before it is taken.
    ///   - onOk: Called as OK is clicked.
    ///   - onPanelChange: Called with the page and the panel as either changes.
    public init(
        value: Binding<Date?>? = nil,
        defaultValue: Date? = nil,
        picker: DatePickerMode = .date,
        format: DatePickerFormat? = nil,
        placeholder: String? = nil,
        label: String? = nil,
        size: InputSize = .middle,
        variant: DatePickerVariant? = nil,
        status: DatePickerStatus? = nil,
        shadow: Bool = false,
        block: Bool = false,
        prefix: InputSlot? = nil,
        suffixIcon: Hugeicon? = nil,
        placement: Placement = .bottomLeft,
        disabled: Bool = false,
        allowClear: Bool = true,
        inputReadOnly: Bool = false,
        preserveInvalidOnBlur: Bool = false,
        minDate: Date? = nil,
        maxDate: Date? = nil,
        disabledDate: ((Date, DisabledDateInfo) -> Bool)? = nil,
        showTime: DatePickerTime = false,
        disabledTime: ((Date) -> DisabledTimes)? = nil,
        needConfirm: Bool? = nil,
        showNow: Bool = false,
        showWeek: Bool? = nil,
        fixedWeeks: Bool = true,
        presets: [DatePreset] = [],
        previewValue: Bool = true,
        locale: DatePickerLocale = .enUS,
        defaultPickerValue: Date? = nil,
        pickerValue: Binding<Date>? = nil,
        mode: Binding<DatePanelMode>? = nil,
        open: Binding<Bool>? = nil,
        defaultOpen: Bool = false,
        onChange: ((Date?, String?) -> Void)? = nil,
        onCalendarChange: ((Date?, String?) -> Void)? = nil,
        onOk: ((Date) -> Void)? = nil,
        onClear: (() -> Void)? = nil,
        onOpenChange: ((Bool) -> Void)? = nil,
        onPanelChange: ((Date, DatePanelMode) -> Void)? = nil,
        onFocus: (() -> Void)? = nil,
        onBlur: (() -> Void)? = nil
    ) {
        var setup = DatePickerSetup()
        setup.picker = picker
        setup.format = format
        setup.placeholders = [placeholder ?? locale.placeholder(picker)]
        setup.label = label
        setup.size = size
        setup.variant = variant
        setup.status = status
        setup.shadow = shadow
        setup.block = block
        setup.prefix = prefix
        setup.suffixIcon = suffixIcon
        setup.placement = placement
        setup.disabled = [disabled]
        setup.allowClear = allowClear
        setup.inputReadOnly = inputReadOnly
        setup.preserveInvalidOnBlur = preserveInvalidOnBlur
        setup.minDate = minDate
        setup.maxDate = maxDate
        setup.disabledDate = disabledDate
        setup.time = showTime
        setup.disabledTime = disabledTime.map { rule in { date, _, _ in rule(date) } }
        setup.needConfirm = needConfirm
        setup.showNow = showNow
        setup.showWeek = showWeek
        setup.fixedWeeks = fixedWeeks
        setup.presets = presets.map { preset in (preset.label, { [preset.value()] }) }
        setup.previewValue = previewValue
        setup.locale = locale
        setup.defaultPages = [defaultPickerValue]
        self.setup = setup

        let written = { (date: Date?) in date.map { setup.text.write($0, setup.writing) } }
        links = DatePickerLinks(
            value: value.map { value in Binding { [value.wrappedValue] } set: { value.wrappedValue = $0[0] } },
            open: open,
            defaultOpen: defaultOpen,
            mode: mode.map { mode in Binding { [mode.wrappedValue] } set: { mode.wrappedValue = $0[0] } },
            page: pickerValue.map { page in Binding { [page.wrappedValue] } set: { page.wrappedValue = $0[0] } },
            onChange: { onChange?($0[0], written($0[0])) },
            onCalendarChange: { dates, _ in onCalendarChange?(dates[0], written(dates[0])) },
            onOk: { dates in if let date = dates[0] { onOk?(date) } },
            onClear: { onClear?() },
            onOpenChange: { onOpenChange?($0) },
            onPanelChange: { onPanelChange?($0[0], $1[0]) },
            onFocus: { _ in onFocus?() },
            onBlur: { _ in onBlur?() }
        )
        initial = [defaultValue]
    }

    /// Several dates, shown as tags. A click on one picked takes it out again; the whole list is
    /// taken as the card closes.
    ///
    /// - Parameters:
    ///   - values: The dates, kept by you; nil to start at `defaultValues`.
    ///   - maxTagCount: How many show as tags, or as many as fit on a line.
    ///   - order: Keeps them in order of date; else in that of picking.
    ///   - onChange: Called with the dates taken and how they are written.
    public init(
        values: Binding<[Date]>?,
        defaultValues: [Date] = [],
        picker: DatePickerMode = .date,
        format: DatePickerFormat? = nil,
        placeholder: String? = nil,
        label: String? = nil,
        maxTagCount: DateTagCount? = nil,
        order: Bool = true,
        size: InputSize = .middle,
        variant: DatePickerVariant? = nil,
        status: DatePickerStatus? = nil,
        shadow: Bool = false,
        block: Bool = false,
        prefix: InputSlot? = nil,
        suffixIcon: Hugeicon? = nil,
        placement: Placement = .bottomLeft,
        disabled: Bool = false,
        allowClear: Bool = true,
        minDate: Date? = nil,
        maxDate: Date? = nil,
        disabledDate: ((Date, DisabledDateInfo) -> Bool)? = nil,
        needConfirm: Bool = false,
        showWeek: Bool? = nil,
        fixedWeeks: Bool = true,
        locale: DatePickerLocale = .enUS,
        defaultPickerValue: Date? = nil,
        open: Binding<Bool>? = nil,
        defaultOpen: Bool = false,
        onChange: (([Date], [String]) -> Void)? = nil,
        onCalendarChange: (([Date], [String]) -> Void)? = nil,
        onOk: (([Date]) -> Void)? = nil,
        onClear: (() -> Void)? = nil,
        onOpenChange: ((Bool) -> Void)? = nil,
        onFocus: (() -> Void)? = nil,
        onBlur: (() -> Void)? = nil
    ) {
        var setup = DatePickerSetup()
        setup.kind = .multiple
        setup.picker = picker
        setup.format = format
        setup.placeholders = [placeholder ?? locale.placeholder(picker)]
        setup.label = label
        setup.maxTagCount = maxTagCount
        setup.order = order
        setup.size = size
        setup.variant = variant
        setup.status = status
        setup.shadow = shadow
        setup.block = block
        setup.prefix = prefix
        setup.suffixIcon = suffixIcon
        setup.placement = placement
        setup.disabled = [disabled]
        setup.allowClear = allowClear
        setup.minDate = minDate
        setup.maxDate = maxDate
        setup.disabledDate = disabledDate
        setup.needConfirm = needConfirm
        setup.showWeek = showWeek
        setup.fixedWeeks = fixedWeeks
        setup.locale = locale
        setup.defaultPages = [defaultPickerValue]
        self.setup = setup

        let written = { (dates: [Date?]) in dates.compactMap { $0 }.map { setup.text.write($0, setup.writing) } }
        links = DatePickerLinks(
            value: values.map { values in Binding { values.wrappedValue } set: { values.wrappedValue = $0.compactMap { $0 } } },
            open: open,
            defaultOpen: defaultOpen,
            onChange: { onChange?($0.compactMap { $0 }, written($0)) },
            onCalendarChange: { dates, _ in onCalendarChange?(dates.compactMap { $0 }, written(dates)) },
            onOk: { onOk?($0.compactMap { $0 }) },
            onClear: { onClear?() },
            onOpenChange: { onOpenChange?($0) },
            onFocus: { _ in onFocus?() },
            onBlur: { _ in onBlur?() }
        )
        initial = defaultValues
    }

    public var body: some View {
        DatePickerField(setup: setup, links: links, initial: initial)
            // Another kind of value is another field.
            .id(setup.picker)
    }
}

/// Picks a start and an end, on two pages side by side.
public struct DateRangePicker: View {
    private var setup: DatePickerSetup
    private let links: DatePickerLinks
    private let initial: [Date?]

    /// - Parameters:
    ///   - value: The range, kept by you; else it starts at `defaultValue`.
    ///   - placeholder: What each field says while it is empty.
    ///   - separator: What is between the two fields; an arrow otherwise.
    ///   - disabled: Greys it out, or one end of it.
    ///   - allowEmpty: Whether an end may stay open.
    ///   - disabledDate: Tells which dates cannot be picked; `info.from` is the end already picked.
    ///   - disabledTime: The times that cannot be picked at an end, given the other once it is picked.
    ///   - order: Swaps the ends when they are the wrong way round.
    ///   - presets: Ranges to pick at once.
    ///   - mode: The panels of the start and the end, kept by you.
    ///   - onChange: Called with the range taken and how its ends are written.
    ///   - onCalendarChange: Called with each end picked, before the range is taken.
    public init(
        value: Binding<DateRange>? = nil,
        defaultValue: DateRange = DateRange(),
        picker: DatePickerMode = .date,
        format: DatePickerFormat? = nil,
        placeholder: DateEnds<String>? = nil,
        label: String? = nil,
        separator: InputSlot? = nil,
        size: InputSize = .middle,
        variant: DatePickerVariant? = nil,
        status: DatePickerStatus? = nil,
        shadow: Bool = false,
        block: Bool = false,
        prefix: InputSlot? = nil,
        suffixIcon: Hugeicon? = nil,
        placement: Placement = .bottomLeft,
        disabled: DateEnds<Bool> = false,
        allowEmpty: DateEnds<Bool> = false,
        allowClear: Bool = true,
        inputReadOnly: Bool = false,
        preserveInvalidOnBlur: Bool = false,
        minDate: Date? = nil,
        maxDate: Date? = nil,
        disabledDate: ((Date, DisabledDateInfo) -> Bool)? = nil,
        showTime: DatePickerTime = false,
        disabledTime: ((_ date: Date, _ end: DateRangeEnd, _ from: Date?) -> DisabledTimes)? = nil,
        needConfirm: Bool? = nil,
        order: Bool = true,
        showNow: Bool = false,
        showWeek: Bool? = nil,
        fixedWeeks: Bool = true,
        presets: [DateRangePreset] = [],
        previewValue: Bool = true,
        locale: DatePickerLocale = .enUS,
        defaultPickerValue: DateEnds<Date>? = nil,
        pickerValue: Binding<DateEnds<Date>>? = nil,
        mode: Binding<DateEnds<DatePanelMode>>? = nil,
        open: Binding<Bool>? = nil,
        defaultOpen: Bool = false,
        onChange: ((DateRange, DateEnds<String>) -> Void)? = nil,
        onCalendarChange: ((DateRange, DateEnds<String>, DateRangeEnd) -> Void)? = nil,
        onOk: ((DateRange) -> Void)? = nil,
        onClear: (() -> Void)? = nil,
        onOpenChange: ((Bool) -> Void)? = nil,
        onPanelChange: ((DateEnds<Date>, DateEnds<DatePanelMode>) -> Void)? = nil,
        onFocus: ((DateRangeEnd) -> Void)? = nil,
        onBlur: ((DateRangeEnd) -> Void)? = nil
    ) {
        var setup = DatePickerSetup()
        setup.kind = .range
        setup.picker = picker
        setup.format = format
        setup.placeholders = (placeholder ?? locale.rangePlaceholder(picker)).list
        setup.label = label
        setup.separator = separator
        setup.size = size
        setup.variant = variant
        setup.status = status
        setup.shadow = shadow
        setup.block = block
        setup.prefix = prefix
        setup.suffixIcon = suffixIcon
        setup.placement = placement
        setup.disabled = disabled.list
        setup.allowEmpty = allowEmpty.list
        setup.allowClear = allowClear
        setup.inputReadOnly = inputReadOnly
        setup.preserveInvalidOnBlur = preserveInvalidOnBlur
        setup.minDate = minDate
        setup.maxDate = maxDate
        setup.disabledDate = disabledDate
        setup.time = showTime
        setup.disabledTime = disabledTime
        setup.needConfirm = needConfirm
        setup.order = order
        setup.showNow = showNow
        setup.showWeek = showWeek
        setup.fixedWeeks = fixedWeeks
        setup.presets = presets.map { preset in
            (preset.label, {
                let range = preset.value()
                return [range.start, range.end]
            })
        }
        setup.previewValue = previewValue
        setup.locale = locale
        setup.defaultPages = defaultPickerValue?.list ?? []
        self.setup = setup

        let range = { (dates: [Date?]) in DateRange(dates[0], dates[1]) }
        let written = { (dates: [Date?]) in
            let texts = dates.map { $0.map { setup.text.write($0, setup.writing) } ?? "" }
            return DateEnds(texts[0], texts[1])
        }
        let end = { (field: Int) in field == 1 ? DateRangeEnd.end : .start }
        links = DatePickerLinks(
            value: value.map { value in Binding { [value.wrappedValue.start, value.wrappedValue.end] } set: { value.wrappedValue = range($0) } },
            open: open,
            defaultOpen: defaultOpen,
            mode: mode.map { mode in Binding { mode.wrappedValue.list } set: { mode.wrappedValue = DateEnds($0[0], $0[1]) } },
            page: pickerValue.map { page in Binding { page.wrappedValue.list } set: { page.wrappedValue = DateEnds($0[0], $0[1]) } },
            onChange: { onChange?(range($0), written($0)) },
            onCalendarChange: { onCalendarChange?(range($0), written($0), end($1)) },
            onOk: { onOk?(range($0)) },
            onClear: { onClear?() },
            onOpenChange: { onOpenChange?($0) },
            onPanelChange: { onPanelChange?(DateEnds($0[0], $0[1]), DateEnds($1[0], $1[1])) },
            onFocus: { onFocus?(end($0)) },
            onBlur: { onBlur?(end($0)) }
        )
        initial = [defaultValue.start, defaultValue.end]
    }

    public var body: some View {
        DatePickerField(setup: setup, links: links, initial: initial)
            .id(setup.picker)
    }
}

/// Views of your own in the card, which both pickers take.
public protocol DatePickerCustomizable: View {
    func customized(_ change: (inout DatePickerCustomization) -> Void) -> Self
}

/// The views of your own a picker shows.
public struct DatePickerCustomization {
    var setup: DatePickerSetup
}

extension DatePicker: DatePickerCustomizable {
    public func customized(_ change: (inout DatePickerCustomization) -> Void) -> DatePicker {
        var picker = self
        picker.setup.customize(change)
        return picker
    }

    /// Draws each of several dates in place of its tag; the closure is given the date, how it is
    /// written, and what takes it out.
    public func tagRender(@ViewBuilder _ tag: @escaping (Date, String, @escaping () -> Void) -> some View) -> DatePicker {
        customized { $0.setup.tagRender = { AnyView(tag($0, $1, $2)) } }
    }
}

extension DateRangePicker: DatePickerCustomizable {
    public func customized(_ change: (inout DatePickerCustomization) -> Void) -> DateRangePicker {
        var picker = self
        picker.setup.customize(change)
        return picker
    }
}

private extension DatePickerSetup {
    mutating func customize(_ change: (inout DatePickerCustomization) -> Void) {
        var custom = DatePickerCustomization(setup: self)
        change(&custom)
        self = custom.setup
    }
}

extension DatePickerCustomizable {
    /// Adds a view to the row under the panels, given the panel that shows.
    public func extraFooter(@ViewBuilder _ footer: @escaping (DatePanelMode) -> some View) -> Self {
        customized { $0.setup.extraFooter = { AnyView(footer($0)) } }
    }

    /// Wraps the whole card, as to put a heading over it.
    public func panelRender(@ViewBuilder _ wrap: @escaping (AnyView) -> some View) -> Self {
        customized { $0.setup.panelRender = { AnyView(wrap($0)) } }
    }

    /// Draws a cell of any panel in place of its own look; nil leaves it as it is.
    public func cellRender(_ cell: @escaping (DatePickerCell) -> (some View)?) -> Self {
        customized { $0.setup.cellRender = { cell($0).map { AnyView($0) } } }
    }

    /// Puts a panel of your own in place of one of the card's.
    public func panel(_ mode: DatePanelMode, @ViewBuilder _ panel: @escaping (DatePickerPanelContext) -> some View) -> Self {
        customized { $0.setup.panels[mode] = { AnyView(panel($0)) } }
    }

    /// Puts a button of your own in place of OK, given whether it is off and what it does.
    public func okButton(@ViewBuilder _ button: @escaping (_ disabled: Bool, _ confirm: @escaping () -> Void) -> some View) -> Self {
        customized { $0.setup.okButton = { AnyView(button($0, $1)) } }
    }
}
