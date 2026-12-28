import Foundation
import Observation

/// What a picker's field and its card share: the value taken, the one being picked, and where the card is.
@MainActor
@Observable
final class DatePickerModel {
    /// Why the card shows another page.
    enum PageSource { case panel, reset }

    /// What the picker was given last. The card reads it anew as `revision` goes up; the field has its own.
    @ObservationIgnored private(set) var setup: DatePickerSetup
    private(set) var revision = 0
    private(set) var isOpen = false
    /// Counts the openings.
    private(set) var openings = 0

    /// The value taken: one date, both ends of a range, or each of several.
    private(set) var committed: [Date?]
    /// The value as it is being picked, before it is taken.
    private(set) var draft: [Date?]
    /// What each field is done with, of a range picked end by end.
    @ObservationIgnored private var pending: [Date?]
    @ObservationIgnored private var turn = DateFieldTurn()

    /// What the fields say, which typing changes before it is a date.
    private(set) var texts: [String] = []
    /// The field being picked: 1 is a range's end.
    private(set) var active = 0

    // The card
    var modes: [DatePanelMode]
    var pages: [Date]
    /// The date the pointer is on, which the field shows and a range reaches to.
    var hovered: Date?
    /// The value of the preset the pointer is on.
    private(set) var previewed: [Date?]?
    /// The tile the arrow keys are on.
    var keyCell: Date?
    /// What the clock face picks.
    var clockUnit = DatePickerTimeUnit.hour
    /// Whether the arrow keys turn the clock's hand, once it has been used.
    @ObservationIgnored var clockHasKeys = false
    /// Whether the mode or the page is kept outside, which opening then leaves alone.
    @ObservationIgnored var keepsMode = false
    @ObservationIgnored var keepsPage = false

    @ObservationIgnored var now: () -> Date = Date.init
    @ObservationIgnored var changed: ([Date?]) -> Void = { _ in }
    @ObservationIgnored var calendarChanged: ([Date?], Int) -> Void = { _, _ in }
    @ObservationIgnored var confirmed: ([Date?]) -> Void = { _ in }
    @ObservationIgnored var panelChanged: () -> Void = {}
    @ObservationIgnored var pageChanged: (PageSource) -> Void = { _ in }
    @ObservationIgnored var focus: (Int) -> Void = { _ in }
    @ObservationIgnored var close: () -> Void = {}

    init(setup: DatePickerSetup, value: [Date?] = []) {
        self.setup = setup
        let value = Self.shaped(value, setup)
        committed = value
        draft = value
        pending = value
        let count = setup.isRange ? 2 : 1
        modes = Array(repeating: setup.picker.panel, count: count)
        pages = Array(repeating: Date(), count: count)
        write()
    }

    /// A value with a place for each end of a range, for one date, or as many as there are of several.
    private static func shaped(_ value: [Date?], _ setup: DatePickerSetup) -> [Date?] {
        switch setup.kind {
        case .single: [value.first ?? nil]
        case .range: [value.first ?? nil, value.count > 1 ? value[1] : nil]
        case .multiple: setup.order ? value.compactMap { $0 }.sorted() : value.compactMap { $0 }
        }
    }

    // MARK: What it is given

    func take(_ setup: DatePickerSetup) {
        let picker = self.setup.picker
        self.setup = setup
        if picker != setup.picker { modes = modes.map { _ in setup.picker.panel } }
        // The format may be another; what is being typed stays.
        if !isOpen { write() }
        if isOpen { revision += 1 }
    }

    /// The value kept outside, which wins over one being picked.
    func take(_ value: [Date?]) {
        let value = Self.shaped(value, setup)
        guard value != committed else { return }
        committed = value
        reset()
    }

    // MARK: Picking

    /// Does what `source` at a field comes to, with the value it gives.
    func trigger(_ field: Int, _ source: DateFieldTurn.Source, _ value: [Date?]? = nil) {
        turn.begin(field, source)
        let at = turn.current ?? field
        let given = value ?? draft
        let isEmpty = setup.isMultiple ? given.isEmpty : given[at] == nil
        var closes = false
        switch turn.resolve(field, source, isEmpty: isEmpty, setup.rules) {
        case .modify:
            turn.modify(at)
            if let value { edit(value, at, typed: source == .input) }
        case .submitCurrent:
            turn.confirm(at)
            closes = submit(at)
        case .submitAndGoOn:
            if source == .pick || value != nil { turn.modify(at) }
            if let value { edit(value, at) }
            if source == .submit || source == .confirm { turn.confirm(at) }
            closes = goOn(from: at, to: field, source)
        case .finish:
            turn = DateFieldTurn()
        case .startOver:
            turn.forget(at)
            enter(field)
        case .resetCurrentAndGoOn:
            undo(at)
            if source == .enter {
                if turn.visited.contains(field) { turn = DateFieldTurn() }
                enter(field)
            } else {
                turn = DateFieldTurn()
            }
        case .resetAll:
            reset()
        case .none:
            // A field left before what was picked in it is confirmed keeps the focus.
            if source == .enter, field != at { focus(at) }
        }
        if closes { close() }
    }

    /// After a field is done: the other one is next, or the whole value is taken. Tells whether the card is done with.
    private func goOn(from field: Int, to entered: Int, _ source: DateFieldTurn.Source) -> Bool {
        let done = submit(field)
        switch source {
        case .enter:
            enter(entered)
            return false
        case .closed:
            if !done, !commit(pending) { reset() }
            turn = DateFieldTurn()
            return false
        default:
            guard !done else { return true }
            enter((field + 1) % 2)
            focus(active)
            return false
        }
    }

    /// Notes that a field is done, and takes the whole value once each is.
    private func submit(_ field: Int) -> Bool {
        if setup.isMultiple { pending = draft } else { pending[field] = draft[field] }
        guard turn.isDone(setup.rules) else { return false }
        commit(pending)
        turn = DateFieldTurn()
        return true
    }

    private func enter(_ field: Int) {
        turn.visit(field)
        activate(field)
    }

    /// Takes a value, when it is whole, in order, and all of it can be picked. nil clears it.
    @discardableResult
    private func commit(_ value: [Date?]?) -> Bool {
        var next = value ?? draft.indices.map { setup.isRange && setup.disabled[$0] ? committed[$0] : nil }
        if setup.isMultiple { next = Self.shaped(value ?? [], setup) }
        let ordered = setup.order && setup.isRange
        if ordered, !setup.disabled.contains(true), let start = next[0], let end = next[1], end < start { next.reverse() }
        setDraft(next)
        guard value == nil || canTake(next, ordered: ordered) else { return false }
        pending = next
        let isNew = next != committed
        committed = next
        write()
        if isNew { changed(next) }
        return true
    }

    private func canTake(_ value: [Date?], ordered: Bool) -> Bool {
        if setup.isRange {
            guard zip(value, setup.allowEmpty).allSatisfy({ $0 != nil || $1 }) else { return false }
            if ordered, let start = value[0], let end = value[1], end < start,
               !setup.math.isSame(start, end, setup.picker.panel) { return false }
        }
        return value.indices.allSatisfy { index in
            guard let date = value[index] else { return true }
            let field = setup.isRange ? index : 0
            return setup.isRange && setup.disabled[index] || isValid(date, field, from: index == 1 && setup.isRange ? value[0] : nil)
        }
    }

    /// Goes back to the value taken.
    private func reset() {
        turn = DateFieldTurn()
        pending = committed
        setDraft(committed)
        write()
    }

    private func undo(_ field: Int) {
        guard !setup.isMultiple else { return reset() }
        pending[field] = committed[field]
        var value = draft
        value[field] = committed[field]
        setDraft(value)
        write()
    }

    private func edit(_ value: [Date?], _ field: Int, typed: Bool = false) {
        setDraft(setup.isMultiple ? Self.shaped(value, setup) : value)
        if !typed { write() }
        guard let date = setup.isMultiple ? value.last ?? nil : draft[field] else { return }
        if typed || pageCount == 1 { show(date, .reset) }
    }

    private func setDraft(_ value: [Date?]) {
        guard value != draft else { return }
        let field = setup.isRange && draft[0] == value[0] ? 1 : 0
        draft = value
        calendarChanged(value, field)
    }

    /// The value with the date of a field another.
    private func with(_ date: Date, _ field: Int) -> [Date?] {
        guard !setup.isMultiple else {
            let rest = draft.filter { !setup.math.isSame($0, date, setup.picker.panel) }
            return rest.count < draft.count ? rest : draft + [date]
        }
        var value = draft
        value[field] = date
        return value
    }

    /// A date picked in the card, whole or still to have its time.
    func choose(_ date: Date, whole: Bool) {
        hovered = nil
        trigger(active, whole && !setup.isMultiple ? .pick : .step, with(date, active))
    }

    // MARK: Buttons

    /// What OK takes: the date picked, or the time a time picker shows before one is.
    private var confirmable: Date? {
        if setup.isMultiple { return draft.last ?? nil }
        return draft[active] ?? (setup.picker == .time ? setup.defaultTime(active) : nil)
    }

    var canConfirm: Bool {
        if setup.isMultiple { return draft.allSatisfy { $0.map { isValid($0, 0) } ?? true } }
        return confirmable.map { isValid($0, active) } ?? false
    }

    func confirm() {
        guard canConfirm else { return }
        if !setup.isMultiple, draft[active] == nil, let date = confirmable { edit(with(date, active), active) }
        confirmed(draft)
        trigger(active, .confirm)
    }

    var canPickNow: Bool { !isOff(now(), mode) }

    func pickNow() {
        guard canPickNow else { return }
        let date = setup.hasTime || setup.picker == .time ? validTime(now()) : setup.math.start(now(), .date)
        trigger(active, .confirm, with(date, active))
    }

    func hover(preset index: Int?) {
        previewed = index.map { Self.shaped(setup.presets[$0].value(), setup) }
    }

    func pick(preset index: Int) {
        previewed = nil
        guard commit(Self.shaped(setup.presets[index].value(), setup)) else { return reset() }
        turn = DateFieldTurn()
        close()
    }

    func isCurrent(preset index: Int) -> Bool {
        let value = Self.shaped(setup.presets[index].value(), setup)
        return value.count == committed.count && !committed.allSatisfy { $0 == nil }
            && zip(value, committed).allSatisfy { setup.math.isSame($0, $1, .date) }
    }

    func clear() {
        turn = DateFieldTurn()
        commit(nil)
        close()
    }

    /// Takes one of several dates out: at once, or with the rest once the open card closes.
    func remove(_ date: Date) {
        let rest = draft.filter { $0 != date }
        if isOpen { trigger(0, .step, rest) } else { commit(rest) }
    }

    // MARK: Typing

    func type(_ text: String, _ field: Int) {
        guard text != texts[field] else { return }
        texts[field] = text
        clockHasKeys = false
        hovered = nil
        let day = draft[field] ?? now()
        guard let date = setup.text.read(text, setup.writing, picker: setup.picker, day: day), isValid(date, field) else {
            return trigger(field, .input)
        }
        var value = draft
        value[field] = date
        trigger(field, .input, value)
    }

    /// Whether what a field says is its value, and not still being typed.
    private var isRead: Bool {
        guard !setup.isMultiple, let date = draft[active] else { return true }
        return setup.text.read(texts[active], setup.writing, picker: setup.picker, day: date) != nil
            || texts[active] == setup.text.write(date, setup.writing)
    }

    /// Return in the field.
    func enterKey() {
        guard isRead, setup.isMultiple || draft[active].map({ isValid($0, active) }) ?? true else { return }
        trigger(active, .submit)
    }

    private func write() {
        let written = setup.isMultiple ? [] : draft.map { $0.map { setup.text.write($0, setup.writing) } ?? "" }
        if written != texts { texts = written }
    }

    /// What a field shows while the pointer is on a cell or a preset.
    func preview(_ field: Int) -> String? {
        guard setup.previewValue, isOpen else { return nil }
        if let previewed { return previewed[field].map { setup.text.write($0, setup.writing) } }
        guard field == active, let hovered else { return nil }
        return setup.text.write(hovered, setup.writing)
    }

    // MARK: Opening

    func open(_ field: Int) {
        guard !isOpen else { return }
        isOpen = true
        openings += 1
        hovered = nil
        previewed = nil
        turn.begin(field, .enter)
        active = turn.current ?? field
        settle()
        show(openingPage(active), .reset)
    }

    func enterField(_ field: Int) {
        trigger(field, .enter)
    }

    func closed() {
        guard isOpen else { return }
        trigger(active, .closed)
        isOpen = false
        hovered = nil
        previewed = nil
        if !setup.preserveInvalidOnBlur { write() }
    }

    /// Goes to another field of the open card, which keeps its page.
    private func activate(_ field: Int) {
        guard field != active else { return }
        let page = pages[active]
        active = field
        settle()
        guard isOpen else { return }
        if setup.defaultPages.indices.contains(field), let page = setup.defaultPages[field] { return show(page, .reset) }
        show(page, .reset)
    }

    private func settle() {
        if !keepsMode { modes[active] = setup.picker.panel }
        keyCell = nil
        hovered = nil
        clockHasKeys = false
        clockUnit = setup.columns.units.contains(.hour) ? .hour : .minute
    }

    /// The date a field is about besides its own: the other end, once picked in this go.
    func from(_ field: Int) -> Date? {
        guard setup.isRange, turn.visited.contains(1 - field) else { return nil }
        return draft[1 - field]
    }
}
