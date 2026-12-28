import Foundation

extension DatePickerModel {
    /// The value the time panel shows: the one picked, or for a time alone the one it starts from.
    var timeValue: Date? {
        draft[active] ?? (setup.picker == .time ? setup.defaultTime(active) : nil)
    }

    var timeOfDay: TimeOfDay? { timeValue.map(setup.math.time) }

    private func disabledTimes(_ date: Date) -> DisabledTimes {
        setup.disabledTime?(date, active == 1 ? .end : .start, from(active)) ?? DisabledTimes()
    }

    func options(_ unit: DatePickerTimeUnit) -> [TimeOption] {
        setup.columns.options(unit, at: timeOfDay, disabled: disabledTimes(timeValue ?? now()))
    }

    /// The nearest time that can be picked on the date's day.
    func validTime(_ date: Date) -> Date {
        let time = setup.columns.valid(setup.math.time(date), disabled: disabledTimes(date))
        return setup.math.set(date, hour: time.hour, minute: time.minute, second: time.second)
    }

    /// The value with one part of its time another; before a day is picked, on the page's.
    func date(_ unit: DatePickerTimeUnit, _ value: Int) -> Date {
        let math = setup.math
        let base = timeValue ?? math.fill(setup.picker == .time ? now() : pages[active], timeOf: setup.defaultTime(active))
        var time = math.time(base)
        time[unit] = value
        return validTime(math.set(base, hour: time.hour, minute: time.minute, second: time.second))
    }

    func pick(_ unit: DatePickerTimeUnit, _ value: Int) {
        guard timeValue.map({ setup.math.time($0)[unit] }) != value || draft[active] == nil else { return }
        choose(date(unit, value), whole: false)
    }

    func hover(_ unit: DatePickerTimeUnit, _ value: Int, _ inside: Bool) {
        let date = date(unit, value)
        if inside { hovered = date } else if hovered == date { hovered = nil }
    }

    /// Steps a part of the time to the next one on offer, round to the first after the last.
    func step(_ unit: DatePickerTimeUnit, by direction: Int) {
        let values = openValues(unit)
        guard let first = values.first, let last = values.last else { return }
        guard let current = timeOfDay?[unit] else { return pick(unit, direction > 0 ? first : last) }
        let next = direction > 0 ? values.first { $0 > current } ?? first : values.last { $0 < current } ?? last
        pick(unit, next)
    }

    /// The values that can be picked; for hours, of both halves of the day.
    func openValues(_ unit: DatePickerTimeUnit) -> [Int] {
        guard unit == .hour, setup.columns.use12Hours else { return options(unit).filter { !$0.disabled }.map(\.value) }
        let off = Set(disabledTimes(timeValue ?? now()).hours)
        return stride(from: 0, to: 24, by: max(setup.time.hourStep, 1)).filter { !off.contains($0) }
    }
}
