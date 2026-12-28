import SwiftUI
import Testing
@testable import NoraUI

private struct Env: Equatable {
    var key = ""
    var value = ""
}

private struct Values: Equatable {
    struct Agent: Equatable { var model = "luna" }

    var name = "Ada"
    var bio = ""
    var password = ""
    var confirm = ""
    var seed: Double?
    var agent = Agent()
    var env = [Env(key: "A", value: "1"), Env(key: "B", value: "2"), Env(key: "C", value: "3")]
}

@MainActor
struct FormTests {
    /// A field as if it were on screen, with a control that has a focus.
    @discardableResult
    private func field<Value>(
        _ form: FormModel<Values>, _ path: FormPath<Values, Value>, on: FormValidateOn? = nil, debounce: Duration = .zero,
        deps: Set<PartialKeyPath<Values>> = [], validate: (@MainActor (Values) async -> String?)? = nil
    ) -> FormModel<Values>.Cell {
        let cell = form.cell(for: path)
        cell.validate = validate
        cell.validateOn = on
        cell.debounce = debounce
        cell.deps = deps
        cell.link.tracksFocus = true
        form.mount(cell)
        return cell
    }

    private func settle(_ wait: Duration = .milliseconds(20)) async {
        try? await Task.sleep(for: wait)
    }

    /// Waits for what a pause leads to, however late a busy machine gets to it, then a little for
    /// anything that should not follow.
    private func settle(until done: () -> Bool) async {
        let deadline = ContinuousClock.now + .seconds(5)
        while !done(), ContinuousClock.now < deadline { await settle() }
        await settle(.milliseconds(60))
    }

    private let name = FormPath(\Values.name)
    private let needsName: @MainActor (Values) async -> String? = { $0.name.isEmpty ? "Name?" : nil }

    // MARK: Values

    @Test func onlyThePersonsEditsMakeItDirty() {
        let form = FormModel(initialValues: Values())
        form.setValue(\.name, "Grace")
        #expect(form[\.name] == "Grace" && !form.isDirty && !form.isTouched(\.name))
        form.edit(name, "Joan")
        #expect(form.isDirty && form.isTouched(\.name) && !form.isTouched(\.bio))
        form.edit(name, "Grace")
        #expect(!form.isDirty)
        form.edit(name, "Joan")
        form.reset()
        #expect(form[\.name] == "Grace" && !form.isDirty && !form.isTouched(\.name))
    }

    @Test func aNestedValueAndAFieldReset() {
        let form = FormModel(initialValues: Values())
        form.edit(FormPath(\.agent.model), "opus")
        form.edit(name, "Joan")
        form.resetField(\.agent.model)
        #expect(form.values.agent.model == "luna" && form[\.name] == "Joan" && form.isDirty)
    }

    @Test func onlyTheChangedFieldIsDrawnAgain() {
        let form = FormModel(initialValues: Values())
        let first = field(form, name), other = field(form, FormPath(\.bio))
        form.edit(name, "Joan")
        #expect(first.link.revision == 1 && other.link.revision == 0)
        form.edit(name, "Joan")
        #expect(first.link.revision == 1)
    }

    @Test func syncLeavesWhatThePersonChanged() {
        let form = FormModel(initialValues: Values())
        form.edit(name, "Joan")
        form.edit(FormPath(list: \.env, index: 1, field: \.value), "20")
        form.sync(Values(name: "Server", bio: "From the server", env: []))
        #expect(form[\.name] == "Joan" && form[\.bio] == "From the server" && form[\.env][1].value == "20")
        form.reset()
        #expect(form[\.name] == "Ada" && form[\.bio] == "From the server" && form[\.env].count == 3)
    }

    @Test func tellsOfThePersonsEditsOnly() async {
        let form = FormModel(initialValues: Values(), valuesChangeDebounce: .milliseconds(30))
        var told: [Set<PartialKeyPath<Values>>] = []
        form.onValuesChange = { changed, _ in told.append(changed) }
        form.setValue(\.bio, "code")
        form.edit(name, "J")
        form.edit(name, "Jo")
        form.setValue(\.bio, "as the person", asUser: true)
        #expect(told.isEmpty)
        await settle { !told.isEmpty }
        #expect(told == [[\Values.name, \Values.bio]])
    }

    // MARK: Checks

    @Test func autoWaitsForTheFocusToGoThenFollowsEveryChange() async {
        let form = FormModel(initialValues: Values())
        let cell = field(form, name, validate: needsName)
        cell.link.blurred()
        form.setValue(\.name, "")
        cell.link.blurred()
        await settle()
        #expect(cell.link.error == nil)
        form.setValue(\.name, "Ada")
        form.edit(name, "")
        await settle()
        #expect(cell.link.error == nil)
        cell.link.blurred()
        await settle()
        #expect(cell.link.error == "Name?")
        form.edit(name, "J")
        await settle()
        #expect(cell.link.error == nil)
    }

    @Test func aControlWithNoFocusIsCheckedAsItChanges() async {
        let form = FormModel(initialValues: Values())
        let cell = field(form, name, validate: needsName)
        cell.link.tracksFocus = false
        form.edit(name, "")
        await settle()
        #expect(cell.link.error == "Name?")
    }

    @Test func onlyTheLatestCheckCounts() async {
        let form = FormModel(initialValues: Values())
        let cell = field(form, name, on: .change) { values in
            try? await Task.sleep(for: .milliseconds(values.name == "slow" ? 80 : 5))
            return values.name == "slow" ? "Slow" : nil
        }
        form.edit(name, "slow")
        #expect(cell.link.isValidating)
        await settle(.milliseconds(5))
        form.edit(name, "fast")
        await settle { !cell.link.isValidating }
        #expect(cell.link.error == nil && !cell.link.isValidating)
        // The slow check's answer, once it comes, changes nothing.
        await settle(.milliseconds(120))
        #expect(cell.link.error == nil && !cell.link.isValidating)
    }

    @Test func aPauseIsWaitedFor() async {
        let form = FormModel(initialValues: Values())
        var checks = 0
        field(form, name, on: .change, debounce: .milliseconds(40)) { _ in checks += 1; return nil }
        for text in ["a", "ab", "abc"] { form.edit(name, text) }
        await settle { checks > 0 }
        #expect(checks == 1)
    }

    @Test func aFieldIsCheckedAgainWithOneItDependsOn() async {
        let form = FormModel(initialValues: Values())
        let confirm = FormPath(\Values.confirm)
        let cell = field(form, confirm, deps: [\Values.password]) { $0.confirm == $0.password ? nil : "Differs" }
        field(form, FormPath(\.password))
        form.edit(FormPath(\.password), "a")
        await settle()
        #expect(cell.link.error == nil)
        form.edit(confirm, "a")
        form.edit(FormPath(\.password), "ab")
        await settle()
        #expect(cell.link.error == "Differs")
    }

    @Test func aFieldThatIsGoneIsNotChecked() async {
        let form = FormModel(initialValues: Values(name: ""))
        let cell = field(form, name, validate: needsName)
        #expect(await form.validate().errors == [\Values.name: "Name?"])
        form.unmount(cell)
        #expect(await form.validate().isValid && cell.link.error == nil)
    }

    @Test func aSchemaNamesTheFieldsOfRowsToo() async {
        let form = FormModel(initialValues: Values(), schema: [
            .rule(\.bio) { $0.isEmpty ? "Bio?" : nil },
            .rule(\.bio) { _ in "Never the second" },
            .rows(\.env, \.key) { $0 == "B" ? "Not B" : nil },
            .form { $0.password == $0.confirm ? [:] : [\.confirm: "Differs"] },
        ])
        let row = field(form, FormPath(list: \.env, index: 1, field: \.key))
        let errors = await form.validate().errors
        #expect(errors == [\Values.bio: "Bio?", \Values.env[1].key: "Not B"])
        #expect(row.link.error == "Not B")
    }

    @Test func knowsWhatIsEmpty() {
        #expect(isEmptyFormValue("") && isEmptyFormValue([Int]()) && isEmptyFormValue(Double?.none as Any))
        #expect(isEmptyFormValue(String?.some("") as Any))
        #expect(!isEmptyFormValue(false) && !isEmptyFormValue(0) && !isEmptyFormValue("a"))
    }

    // MARK: Submit

    @Test func submitsWhatWasCheckedOnceAndStartsAfresh() async {
        let form = FormModel(initialValues: Values())
        var submitted: [String] = [], wasSubmitting = false
        form.onSubmit = { [status = form.status] values in
            submitted.append(values.name)
            wasSubmitting = status.isSubmitting
            try? await Task.sleep(for: .milliseconds(20))
        }
        form.edit(name, "Joan")
        async let first = form.submit()
        async let second = form.submit()
        _ = await (first, second)
        #expect(submitted == ["Joan"] && wasSubmitting && !form.status.isSubmitting && !form.isDirty)
        form.edit(name, "x")
        form.reset()
        #expect(form[\.name] == "Joan")
    }

    @Test func anInvalidSubmitGoesNowhere() async {
        let form = FormModel(initialValues: Values(name: ""))
        let cell = field(form, name, validate: needsName)
        var submitted = false
        form.onSubmit = { _ in submitted = true }
        #expect(await !form.submit().isValid)
        #expect(!submitted && cell.link.error == "Name?" && form.status.submitCount == 1)
    }

    @Test func aServersErrorFailsTheSubmitAndGoesWithTheNextEdit() async {
        let form = FormModel(initialValues: Values())
        let cell = field(form, name)
        form.onSubmit = { [weak form] values in if values.name == "admin" { form?.setErrors([\.name: "Taken"]) } }
        form.edit(name, "admin")
        #expect(await form.submit().errors == [\Values.name: "Taken"])
        #expect(form.isDirty && cell.link.error == "Taken")
        form.edit(name, "joan")
        #expect(cell.link.error == nil)
        #expect(await form.submit().isValid)
    }

    @Test func aFieldIsFocusedByItsPath() {
        let form = FormModel(initialValues: Values())
        let cell = field(form, name)
        form.focus(\.name)
        #expect(cell.link.focusRequest == 1)
    }

    @Test func editsMadeWhileSubmittingStayUnsaved() async {
        let form = FormModel(initialValues: Values())
        form.onSubmit = { [weak form, name] _ in form?.edit(name, "Later") }
        form.edit(name, "Joan")
        await form.submit()
        #expect(form.isDirty && form[\.name] == "Later")
        form.reset()
        #expect(form[\.name] == "Joan")
    }

    // MARK: Lists

    @Test func rowsKeepTheirKeysAsOthersComeAndGo() {
        let form = FormModel(initialValues: Values())
        let rows = form.rowKeys(\Values.env)
        form.remove(\.env, at: 1)
        #expect(rows.keys == [0, 2] && form[\.env].map(\.key) == ["A", "C"] && form.isDirty)
        form.append(\.env, Env(key: "D"))
        form.move(\.env, from: 2, to: 0)
        #expect(rows.keys == [3, 0, 2] && form[\.env].map(\.key) == ["D", "A", "C"])
        form.reset()
        #expect(rows.keys.count == 3 && form[\.env].map(\.key) == ["A", "B", "C"])
        form.setValue(\.env, [])
        #expect(rows.keys.isEmpty)
    }

    @Test func aRowsErrorGoesOnceRowsMoveAndAGoneRowReadsAsNothing() async {
        let form = FormModel(initialValues: Values())
        let last = FormPath(list: \Values.env, index: 2, field: \.key)
        let cell = field(form, last) { _ in "Wrong" }
        await form.validate()
        #expect(cell.link.error == "Wrong")
        form.remove(\.env, at: 0)
        #expect(cell.link.error == nil && form.read(last) == nil)
        form.edit(last, "ignored")
        #expect(form[\.env].map(\.key) == ["B", "C"])
    }
}
