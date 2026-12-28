import Foundation

/// An hour, a minute or a second on offer.
struct TimeOption: Hashable {
    let value: Int
    let label: String
    let disabled: Bool
}

/// The times on offer: which columns show, how far apart their options are and which cannot be picked.
struct DateTimeColumns {
    let units: [DatePickerTimeUnit]
    let use12Hours: Bool
    let time: DatePickerTime
    let am: String
    let pm: String

    /// The columns come from what `time` says of each, else from the letters of its format, else of the picker's own.
    init(time: DatePickerTime, format: DatePickerFormat?, locale: DatePickerLocale) {
        self.time = time
        am = locale.am
        pm = locale.pm
        let pattern = Self.bare(time.format ?? format?.patterns.first ?? "HH:mm:ss")
        let has = { (letters: String) in pattern.contains { letters.contains($0) } }
        use12Hours = time.use12Hours || has("a")
        // A format of the date alone says nothing of the time.
        let silent = !has("HhKkms")
        var units: [DatePickerTimeUnit] = []
        if time.showHour ?? (silent || has("HhKk")) { units.append(.hour) }
        if time.showMinute ?? (silent || has("m")) { units.append(.minute) }
        if time.showSecond ?? (silent || has("s")) { units.append(.second) }
        if use12Hours { units.append(.meridiem) }
        self.units = units
    }

    /// The pattern without the words quoted in it.
    private static func bare(_ pattern: String) -> String {
        pattern.split(separator: "'", omittingEmptySubsequences: false).enumerated()
            .filter { $0.offset.isMultiple(of: 2) }.map { String($0.element) }.joined()
    }

    func options(_ unit: DatePickerTimeUnit, at time: TimeOfDay?, disabled: DisabledTimes) -> [TimeOption] {
        switch unit {
        case .hour:
            let hours = list(24, step: self.time.hourStep, disabled: disabled.hours)
            guard use12Hours else { return hours }
            let afternoon = (time?.hour ?? 0) >= 12
            return hours.filter { ($0.value >= 12) == afternoon }
                .map { TimeOption(value: $0.value, label: Self.pad($0.value % 12 == 0 ? 12 : $0.value % 12), disabled: $0.disabled) }
        case .minute:
            return list(60, step: self.time.minuteStep, disabled: disabled.minutes(hour(time, disabled)))
        case .second:
            let hour = hour(time, disabled)
            let minute = time?.minute ?? first(options(.minute, at: time, disabled: disabled)) ?? 0
            return list(60, step: self.time.secondStep, disabled: disabled.seconds(hour, minute))
        case .meridiem:
            let hours = list(24, step: self.time.hourStep, disabled: disabled.hours)
            return [
                TimeOption(value: 0, label: am, disabled: hours.allSatisfy { $0.disabled || $0.value >= 12 }),
                TimeOption(value: 1, label: pm, disabled: hours.allSatisfy { $0.disabled || $0.value < 12 }),
            ]
        }
    }

    private func hour(_ time: TimeOfDay?, _ disabled: DisabledTimes) -> Int {
        time?.hour ?? first(list(24, step: self.time.hourStep, disabled: disabled.hours)) ?? 0
    }

    private func first(_ options: [TimeOption]) -> Int? {
        options.first { !$0.disabled }?.value
    }

    private func list(_ count: Int, step: Int, disabled: [Int]) -> [TimeOption] {
        let disabled = Set(disabled)
        return stride(from: 0, to: count, by: max(step, 1)).compactMap { value in
            let off = disabled.contains(value)
            return off && time.hideDisabledOptions ? nil : TimeOption(value: value, label: Self.pad(value), disabled: off)
        }
    }

    static func pad(_ value: Int) -> String { value < 10 ? "0\(value)" : "\(value)" }

    /// The nearest time that can be picked: each part as it is when it is on offer, else the one before it.
    func valid(_ time: TimeOfDay, disabled: DisabledTimes) -> TimeOfDay {
        var time = time
        time.hour = nearest(time.hour, list(24, step: self.time.hourStep, disabled: disabled.hours))
        time.minute = nearest(time.minute, list(60, step: self.time.minuteStep, disabled: disabled.minutes(time.hour)))
        time.second = nearest(time.second, list(60, step: self.time.secondStep, disabled: disabled.seconds(time.hour, time.minute)))
        return time
    }

    private func nearest(_ value: Int, _ options: [TimeOption]) -> Int {
        let open = options.filter { !$0.disabled }
        return (open.last { $0.value <= value } ?? open.first)?.value ?? value
    }
}
