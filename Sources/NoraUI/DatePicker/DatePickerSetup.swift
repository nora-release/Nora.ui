import Hugeicons
import SwiftUI

/// All a picker was given, of a single date, of several and of a range alike.
struct DatePickerSetup {
    enum Kind { case single, multiple, range }

    var kind = Kind.single
    var picker = DatePickerMode.date
    var format: DatePickerFormat?
    var time: DatePickerTime = false
    var locale = DatePickerLocale.enUS
    var needConfirm: Bool?
    var showNow = false
    var showWeek: Bool?
    var fixedWeeks = true
    var minDate: Date?
    var maxDate: Date?
    var disabledDate: ((Date, DisabledDateInfo) -> Bool)?
    var disabledTime: ((Date, DateRangeEnd, Date?) -> DisabledTimes)?
    var disabled = [false]
    var allowEmpty = [false]
    var order = true
    var presets: [(label: String, value: () -> [Date?])] = []
    var defaultPages: [Date?] = []
    var previewValue = true
    var preserveInvalidOnBlur = false

    // The field
    var placeholders: [String] = []
    var label: String?
    var size = InputSize.middle
    var variant: DatePickerVariant?
    var status: DatePickerStatus?
    var shadow = false
    var block = false
    var prefix: InputSlot?
    var suffixIcon: Hugeicon?
    var separator: InputSlot?
    var allowClear = true
    var inputReadOnly = false
    var maxTagCount: DateTagCount?
    var placement = Placement.bottomLeft

    // Views of the person's own
    var extraFooter: ((DatePanelMode) -> AnyView)?
    var panelRender: ((AnyView) -> AnyView)?
    var cellRender: ((DatePickerCell) -> AnyView?)?
    var tagRender: ((Date, String, @escaping () -> Void) -> AnyView)?
    var panels: [DatePanelMode: (DatePickerPanelContext) -> AnyView] = [:]
    var okButton: ((Bool, @escaping () -> Void) -> AnyView)?

    var isRange: Bool { kind == .range }
    var isMultiple: Bool { kind == .multiple }

    /// Whether a time is picked beside the date.
    var hasTime: Bool { picker == .date && time.isOn && !isMultiple }

    var confirms: Bool { needConfirm ?? (hasTime || picker == .time) }

    var math: DateMath { DateMath(calendar: locale.calendar) }

    @MainActor var text: DateText { DateText(math: math) }

    var writing: DatePickerFormat { format ?? .standard(picker, time: time) }

    var columns: DateTimeColumns { DateTimeColumns(time: time, format: writing, locale: locale) }

    /// Whether every field is off.
    var isOff: Bool { disabled.allSatisfy { $0 } }

    var rules: DateFieldTurn.Rules {
        DateFieldTurn.Rules(
            fieldCount: isRange ? disabled.count { !$0 } : 1,
            needConfirm: confirms,
            allowEmpty: isRange ? allowEmpty : [isMultiple]
        )
    }

    var weekNumbers: Bool { showWeek ?? (picker == .week) }

    func defaultTime(_ field: Int) -> Date? {
        time.defaultOpenValue?.list[field]
    }
}
