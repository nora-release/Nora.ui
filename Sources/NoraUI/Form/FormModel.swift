import Observation
import SwiftUI

// After LobeHub UI's schema-first Form (MIT, see LICENSE).

/// A form's values, with what is wrong with them and whether they were changed. Keep one in
/// `@State` and hand it to a `Form`. Reading `form[\.name]` in a view redraws it as that field
/// changes; reading `form.values`, as any does.
@MainActor
@Observable
public final class FormModel<Values: Equatable> {
    /// Whether the values were changed and a submit is running, for a view that shows only that.
    @ObservationIgnored public let status = FormStatus()
    @ObservationIgnored public var schema: FormSchema<Values>
    @ObservationIgnored let validateOn: FormValidateOn
    @ObservationIgnored let valuesChangeDebounce: Duration
    @ObservationIgnored var onSubmit: (@MainActor (Values) async -> Void)?
    @ObservationIgnored var onValuesChange: (@MainActor (Set<PartialKeyPath<Values>>, Values) -> Void)?

    private var revision = 0
    @ObservationIgnored private var stored: Values
    @ObservationIgnored private var baseline: Values
    @ObservationIgnored private var cells: [PartialKeyPath<Values>: Cell] = [:]
    @ObservationIgnored private var rows: [PartialKeyPath<Values>: Rows] = [:]
    @ObservationIgnored private var touched: Set<PartialKeyPath<Values>> = []
    /// The fields the person changed, and how to copy what they put there.
    @ObservationIgnored private var edited: [PartialKeyPath<Values>: (Values, inout Values) -> Void] = [:]
    @ObservationIgnored private var fieldErrors: [PartialKeyPath<Values>: String] = [:]
    @ObservationIgnored private var schemaErrors: [PartialKeyPath<Values>: String] = [:]
    @ObservationIgnored private var givenErrors: [PartialKeyPath<Values>: String] = [:]
    @ObservationIgnored private var changes: Set<PartialKeyPath<Values>> = []
    @ObservationIgnored private var changesTask: Task<Void, Never>?
    @ObservationIgnored private var submission: Task<Void, Never>?
    @ObservationIgnored private var lastValidation = FormValidation<Values>(errors: [:])

    /// - Parameters:
    ///   - initialValues: The values it starts from. A reset goes back to them, or to the latest
    ///     set by code or submitted.
    ///   - schema: Rules for the whole form.
    ///   - validateOn: When its fields are checked, unless one says otherwise.
    ///   - valuesChangeDebounce: How long a pause ends a run of edits told to `onValuesChange` at once.
    public init(
        initialValues: Values,
        schema: FormSchema<Values> = [],
        validateOn: FormValidateOn = .auto,
        valuesChangeDebounce: Duration = .zero
    ) {
        stored = initialValues
        baseline = initialValues
        self.schema = schema
        self.validateOn = validateOn
        self.valuesChangeDebounce = valuesChangeDebounce
        status.submit = { [weak self] in Task { await self?.submit() } }
        status.reset = { [weak self] in self?.reset() }
    }

    // MARK: Values

    public var values: Values {
        _ = revision
        return stored
    }

    public subscript<Value>(path: KeyPath<Values, Value>) -> Value {
        if let cell = cells[path] { _ = cell.link.revision } else { _ = revision }
        return stored[keyPath: path]
    }

    /// Whether the values differ from those a reset goes back to.
    public var isDirty: Bool { status.isDirty }

    /// Sets a value from code. A reset then goes back to it, unless it is `asUser`, which counts as
    /// the person's own edit.
    public func setValue<Value: Equatable>(_ path: WritableKeyPath<Values, Value>, _ value: Value, asUser: Bool = false) {
        guard !asUser else {
            edit(FormPath(path), value)
            return
        }
        if cells[path]?.exists(baseline) != false { baseline[keyPath: path] = value }
        apply { $0[keyPath: path] = value }
    }

    /// Takes values kept elsewhere in, leaving the fields the person has changed as they are.
    public func sync(_ values: Values) {
        var next = values, base = values
        for copy in edited.values {
            copy(stored, &next)
            copy(baseline, &base)
        }
        baseline = base
        apply { $0 = next }
    }

    /// Goes back to `values`, or to where the form started, with no errors.
    public func reset(_ values: Values? = nil) {
        let next = values ?? baseline
        baseline = next
        forget()
        apply { $0 = next }
    }

    /// Puts one field back.
    public func resetField<Value: Equatable>(_ path: WritableKeyPath<Values, Value>) {
        let under = [path] + cells.values.filter { $0.list == path }.map(\.path)
        for key in under {
            cells[key]?.cancel()
            touched.remove(key)
            edited[key] = nil
            clearErrors(at: key)
        }
        guard cells[path]?.exists(baseline) != false else { return }
        apply { $0[keyPath: path] = baseline[keyPath: path] }
    }

    /// Whether the person has been in a field, a row's counting for its list and the other way round.
    public func isTouched(_ path: PartialKeyPath<Values>) -> Bool {
        touched.contains { related($0, path) }
    }

    private func apply(_ change: (inout Values) -> Void) {
        let old = stored
        change(&stored)
        if old != stored {
            for cell in cells.values where cell.differs(old, stored) { cell.link.valueChanged() }
            for row in rows.values { row.refresh(stored) }
            revision += 1
        }
        refreshDirty()
    }

    private func refreshDirty() {
        let dirty = stored != baseline
        if status.isDirty != dirty { status.isDirty = dirty }
    }

    private func related(_ a: PartialKeyPath<Values>, _ b: PartialKeyPath<Values>) -> Bool {
        a == b || cells[a]?.list == b || cells[b]?.list == a
    }

    // MARK: Edits

    func read<Value>(_ path: FormPath<Values, Value>) -> Value? { path.read(stored) }

    func edit<Value>(_ path: FormPath<Values, Value>, _ value: Value) {
        // A text field also writes what it already shows.
        guard path.exists(stored), stored[keyPath: path.path] != value else { return }
        apply { $0[keyPath: path.path] = value }
        noteEdit(path.path, copy: path.copy)
        givenErrors[path.path] = nil
        refreshError(path.path)
        guard let cell = cells[path.path] else { return }
        schedule(cell, .change)
        if !cell.link.tracksFocus { schedule(cell, .blur) }
    }

    private func noteEdit(_ path: PartialKeyPath<Values>, copy: @escaping (Values, inout Values) -> Void) {
        edited[path] = copy
        touch(path)
        for cell in cells.values
            where cell.isMounted && cell.path != path && cell.deps.contains(path) && isTouched(cell.path)
        {
            start(cell, withSchema: true)
        }
        tellChange(path)
    }

    private func touch(_ path: PartialKeyPath<Values>) {
        touched.insert(path)
        for cell in cells.values where !cell.link.isTouched && related(cell.path, path) { cell.link.isTouched = true }
    }

    private func tellChange(_ path: PartialKeyPath<Values>) {
        guard onValuesChange != nil else { return }
        changes.insert(path)
        changesTask?.cancel()
        guard valuesChangeDebounce > .zero else {
            flushChanges()
            return
        }
        changesTask = Task { [weak self, valuesChangeDebounce] in
            try? await Task.sleep(for: valuesChangeDebounce)
            if !Task.isCancelled { self?.flushChanges() }
        }
    }

    private func flushChanges() {
        let changed = changes
        changes = []
        onValuesChange?(changed, stored)
    }

    // MARK: Lists

    /// Adds a row to the end of a list.
    public func append<Row: Equatable>(_ list: WritableKeyPath<Values, [Row]>, _ row: Row) {
        rowKeys(list).append()
        editRows(list) { $0.append(row) }
    }

    /// Takes a row out of a list.
    public func remove<Row: Equatable>(_ list: WritableKeyPath<Values, [Row]>, at index: Int) {
        guard stored[keyPath: list].indices.contains(index) else { return }
        rowKeys(list).remove(at: index)
        clearErrors(under: list)
        editRows(list) { $0.remove(at: index) }
    }

    /// Moves a row of a list to where another is.
    public func move<Row: Equatable>(_ list: WritableKeyPath<Values, [Row]>, from: Int, to: Int) {
        let indices = stored[keyPath: list].indices
        guard from != to, indices.contains(from), indices.contains(to) else { return }
        rowKeys(list).move(from: from, to: to)
        clearErrors(under: list)
        editRows(list) { $0.insert($0.remove(at: from), at: to) }
    }

    private func editRows<Row: Equatable>(_ list: WritableKeyPath<Values, [Row]>, _ change: (inout [Row]) -> Void) {
        apply { change(&$0[keyPath: list]) }
        noteEdit(list) { $1[keyPath: list] = $0[keyPath: list] }
        if let cell = cells[list] { schedule(cell, .change) }
    }

    func rowKeys<Row>(_ list: KeyPath<Values, [Row]>) -> Rows {
        if let known = rows[list] { return known }
        let new = Rows(count: stored[keyPath: list].count) { $0[keyPath: list].count }
        rows[list] = new
        return new
    }

    // MARK: Checks

    /// Checks the fields named, or all of them.
    @discardableResult
    public func validate(_ paths: [PartialKeyPath<Values>]? = nil) async -> FormValidation<Values> {
        let found = await checkSchema(stored)
        let targets = paths.map(Set.init) ?? Set(cells.values.filter(\.isMounted).map(\.path)).union(found.keys)
        let runs = targets.compactMap { cells[$0] }.compactMap { start($0, withSchema: false) }
        for run in runs { await run.value }
        var errors: [PartialKeyPath<Values>: String] = [:]
        for path in targets {
            schemaErrors[path] = found[path]
            refreshError(path)
            errors[path] = error(at: path)
        }
        return FormValidation(errors: errors)
    }

    /// Shows errors found elsewhere, such as by a server; nil takes one away. Each goes as its field
    /// is edited, or at the next submit. Set while `onSubmit` runs, they fail that submit.
    public func setErrors(_ errors: [PartialKeyPath<Values>: String?]) {
        for (path, message) in errors {
            givenErrors[path] = message
            refreshError(path)
        }
    }

    /// Checks everything, and hands the values to the form's `onSubmit` when nothing is wrong; else
    /// focuses the first field that is. Asked again while it runs, it is the same submit.
    @discardableResult
    public func submit() async -> FormValidation<Values> {
        let running = submission ?? Task {
            lastValidation = await runSubmit()
            submission = nil
        }
        submission = running
        await running.value
        return lastValidation
    }

    private func runSubmit() async -> FormValidation<Values> {
        status.submitCount += 1
        for path in givenErrors.keys {
            givenErrors[path] = nil
            refreshError(path)
        }
        for cell in cells.values where cell.isMounted { touch(cell.path) }
        var checked: Values
        var result: FormValidation<Values>
        // What is handed on must be what was checked, though it was edited meanwhile.
        repeat {
            checked = stored
            result = await validate()
        } while checked != stored
        guard result.isValid else {
            focusFirstError()
            return result
        }
        status.isSubmitting = true
        defer { status.isSubmitting = false }
        await onSubmit?(checked)
        guard givenErrors.isEmpty else {
            focusFirstError()
            return FormValidation(errors: givenErrors)
        }
        baseline = checked
        if stored == checked { forget() }
        refreshDirty()
        return result
    }

    /// Focuses the control of one field, scrolling to it.
    public func focus(_ path: PartialKeyPath<Values>) {
        cells[path]?.link.requestFocus()
    }

    private func focusFirstError() {
        let wrong = cells.values.filter { $0.isMounted && $0.link.error != nil }
        let first = wrong.compactMap { cell in cell.link.top.map { ($0, cell.link) } }.min { $0.0 < $1.0 }
        first?.1.requestFocus()
    }

    private func checkSchema(_ values: Values) async -> [PartialKeyPath<Values>: String] {
        var errors: [PartialKeyPath<Values>: String] = [:]
        for rule in schema {
            for problem in await rule.check(values) where errors[problem.path] == nil {
                errors[problem.path] = problem.message
            }
        }
        return errors
    }

    private enum Trigger { case change, blur }

    private func schedule(_ cell: Cell, _ trigger: Trigger) {
        guard shouldCheck(cell, trigger) else { return }
        guard trigger == .change, cell.debounce > .zero else {
            start(cell, withSchema: true)
            return
        }
        cell.cancel()
        cell.wait = Task { [weak self, weak cell] in
            guard let cell else { return }
            try? await Task.sleep(for: cell.debounce)
            if !Task.isCancelled { self?.start(cell, withSchema: true) }
        }
    }

    private func shouldCheck(_ cell: Cell, _ trigger: Trigger) -> Bool {
        switch cell.validateOn ?? validateOn {
        case .change: true
        case .blur: trigger == .blur
        case .submit: false
        case .auto:
            error(at: cell.path) != nil
                || (trigger == .blur && (edited.keys.contains { related($0, cell.path) } || status.submitCount > 0))
        }
    }

    /// Checks one field. Only the latest check of a field counts.
    @discardableResult
    private func start(_ cell: Cell, withSchema: Bool) -> Task<Void, Never>? {
        cell.cancel()
        let schemaApplies = withSchema && !schema.isEmpty
        guard cell.isMounted, cell.validate != nil || schemaApplies else { return nil }
        let token = cell.token
        cell.link.isValidating = true
        return Task {
            let values = stored
            let fieldError = await cell.validate?(values)
            let schemaError = schemaApplies ? await checkSchema(values)[cell.path] : schemaErrors[cell.path]
            guard cell.token == token, cell.isMounted else { return }
            fieldErrors[cell.path] = fieldError
            schemaErrors[cell.path] = schemaError
            cell.link.isValidating = false
            refreshError(cell.path)
        }
    }

    private func error(at path: PartialKeyPath<Values>) -> String? {
        givenErrors[path] ?? fieldErrors[path] ?? schemaErrors[path]
    }

    private func refreshError(_ path: PartialKeyPath<Values>) {
        guard let link = cells[path]?.link else { return }
        let error = error(at: path)
        if link.error != error { link.error = error }
    }

    private func clearErrors(at path: PartialKeyPath<Values>) {
        fieldErrors[path] = nil
        schemaErrors[path] = nil
        givenErrors[path] = nil
        refreshError(path)
    }

    /// Rows are known by where they are, so what was said of them no longer holds once they move.
    private func clearErrors(under list: PartialKeyPath<Values>) {
        for cell in cells.values where cell.list == list {
            cell.cancel()
            clearErrors(at: cell.path)
        }
    }

    private func forget() {
        fieldErrors = [:]
        schemaErrors = [:]
        givenErrors = [:]
        touched = []
        edited = [:]
        for cell in cells.values {
            cell.cancel()
            cell.link.isTouched = false
            refreshError(cell.path)
        }
    }

    // MARK: Fields

    /// The field at a path, made the first time it is asked for.
    func cell<Value>(for path: FormPath<Values, Value>) -> Cell {
        if let known = cells[path.path] { return known }
        let new = Cell(path: path.path, list: path.list, exists: path.exists, differs: path.differs)
        new.link.blurred = { [weak self, weak new] in
            guard let self, let new else { return }
            touch(new.path)
            schedule(new, .blur)
        }
        cells[path.path] = new
        new.link.error = error(at: path.path)
        new.link.isTouched = isTouched(path.path)
        return new
    }

    func mount(_ cell: Cell) { cell.mounts += 1 }

    /// A field that is gone is no longer checked.
    func unmount(_ cell: Cell) {
        cell.mounts -= 1
        guard cell.mounts == 0 else { return }
        cell.cancel()
        fieldErrors[cell.path] = nil
        refreshError(cell.path)
    }
}

extension FormModel {
    /// One field: how it is checked, and its link to the control on screen.
    @MainActor
    final class Cell {
        let path: PartialKeyPath<Values>
        let list: PartialKeyPath<Values>?
        let exists: (Values) -> Bool
        let differs: (Values, Values) -> Bool
        let link = FormLink()
        var validate: (@MainActor (Values) async -> String?)?
        var validateOn: FormValidateOn?
        var debounce: Duration = .zero
        var deps: Set<PartialKeyPath<Values>> = []
        var mounts = 0
        var wait: Task<Void, Never>?
        private(set) var token = 0

        var isMounted: Bool { mounts > 0 }

        init(
            path: PartialKeyPath<Values>, list: PartialKeyPath<Values>?,
            exists: @escaping (Values) -> Bool, differs: @escaping (Values, Values) -> Bool
        ) {
            self.path = path
            self.list = list
            self.exists = exists
            self.differs = differs
        }

        /// Drops a check that is waiting or running.
        func cancel() {
            token += 1
            wait?.cancel()
            wait = nil
            if link.isValidating { link.isValidating = false }
        }
    }

    /// A list's rows by a key that stays with each as others come and go.
    @MainActor
    @Observable
    final class Rows {
        private(set) var keys: [Int]
        @ObservationIgnored private var next: Int
        @ObservationIgnored private let count: (Values) -> Int

        init(count initial: Int, count: @escaping (Values) -> Int) {
            keys = Array(0 ..< initial)
            next = initial
            self.count = count
        }

        func append() {
            keys.append(next)
            next += 1
        }

        func remove(at index: Int) { keys.remove(at: index) }

        func move(from: Int, to: Int) { keys.insert(keys.remove(at: from), at: to) }

        func refresh(_ values: Values) {
            let count = count(values)
            if keys.count > count { keys.removeLast(keys.count - count) }
            while keys.count < count { append() }
        }
    }
}

/// Whether a form was changed and is being submitted, and the two things its footer does.
@MainActor
@Observable
public final class FormStatus {
    public internal(set) var isDirty = false
    public internal(set) var isSubmitting = false
    public internal(set) var submitCount = 0
    @ObservationIgnored var submit: () -> Void = {}
    @ObservationIgnored var reset: () -> Void = {}

    init() {}
}

extension EnvironmentValues {
    @Entry var formStatus: FormStatus?
}
