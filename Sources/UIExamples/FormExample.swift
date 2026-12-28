import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// Form, laid out as LobeHub UI documents it: groups checked by a schema, fields with their own
/// checks, a list, a form that saves itself and a floating footer, then the parameters.
struct FormExample: View {
    var body: some View {
        ExamplePage(title: "Form", summary: "Groups of labelled fields bound to one set of values, checked by a schema or field by field, that knows what was changed and draws only that again.") {
            FormSchemaDemo()
            FormAccountDemo()
            FormListDemo()
            FormAutosaveDemo()
            FormFloatDemo()
            FormPanelDemo()
            FormAPIs()
        }
    }
}

private struct Profile: Equatable {
    var name = "Ada"
    var bio = ""
    var beta = false
}

private struct FormSchemaDemo: View {
    @Environment(\.toast) private var toast
    @State private var variant = FormVariant.borderless
    @State private var layout = FormLayout.horizontal
    @State private var form = FormModel(initialValues: Profile(), schema: [
        .rule(\.name) { $0.isEmpty ? "Name is required" : nil },
        .rule(\.bio) { $0.count > 120 ? "Keep it under 120 characters" : nil },
    ])

    var body: some View {
        ExampleBlock(title: "Groups with a schema", code: FormCode.schema(variant: variant, layout: layout)) {
            ExampleControl(name: "variant", values: FormVariant.allCases, value: $variant)
            ExampleControl(name: "layout", values: FormLayout.allCases, value: $layout)
        } content: {
            NoraUI.Form(form, variant: variant, layout: layout, onSubmit: save) {
                FormGroup("Profile", icon: .settings01) {
                    FormField(\Profile.name, label: "Name", desc: "Shown to other members", required: true) {
                        Input(value: $0, placeholder: "Display name")
                    }
                    FormField(\Profile.bio, label: "Bio", divider: true) {
                        TextArea(value: $0, placeholder: "Introduce yourself").frame(maxWidth: 320)
                    }
                }
                FormGroup("Labs", icon: .sparkles) {
                    FormField(\Profile.beta, label: "Beta features", desc: "Enable experimental features", tag: "beta") {
                        Switch(isOn: $0)
                    }
                }
                FormSubmitFooter()
            }
        }
    }

    private func save(_ profile: Profile) async {
        try? await Task.sleep(for: .milliseconds(600))
        toast.success(ToastOptions(title: "Saved", description: "\(profile.name), beta \(profile.beta ? "on" : "off")"))
    }
}

private struct Account: Equatable {
    var email = ""
    var slug = ""
    var password = ""
    var confirm = ""
    var agree = false
}

private struct FormAccountDemo: View {
    @Environment(\.toast) private var toast
    @State private var form = FormModel(initialValues: Account())

    var body: some View {
        ExampleBlock(
            title: "Fields with their own checks",
            note: "The slug is checked elsewhere once you pause; the second password again whenever the first changes.",
            code: FormCode.account
        ) {
            NoraUI.Form(form, variant: .outlined, layout: .vertical) { account in
                _ = toast.success(ToastOptions(title: "Welcome, \(account.email)"))
            } content: {
                FormGroup("Create account") {
                    FormField(\Account.email, label: "Email", required: true) {
                        Input(value: $0, placeholder: "you@example.com")
                    }
                    FormField(\Account.slug, label: "Slug", validateDebounce: .milliseconds(300), validate: Self.checkSlug) {
                        Input(value: $0, placeholder: "try \"admin\"")
                    }
                    FormField(\Account.password, label: "Password", required: true) { InputPassword(value: $0) }
                    FormField(\Account.confirm, label: "Confirm password", deps: [\.password], validate: { confirm, account in
                        confirm == account.password ? nil : "Passwords do not match"
                    }) { InputPassword(value: $0) }
                    FormField(\Account.agree, bare: true) { Checkbox("I accept the terms", isOn: $0) }
                        .padding(.top, 8)
                        .padding(.bottom, 16)
                }
                FormSubmitFooter(submitDisabled: !form[\.agree])
            }
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
        }
    }

    private static func checkSlug(_ slug: String, _: Account) async -> String? {
        try? await Task.sleep(for: .milliseconds(300))
        return ["admin", "nora"].contains(slug) ? "This slug is taken" : nil
    }
}

private struct Variable: Equatable {
    var key = ""
    var value = ""
}

private struct Deployment: Equatable {
    var env = [Variable(key: "LOG_LEVEL", value: "info"), Variable(key: "PORT", value: "3210")]
}

private struct FormListDemo: View {
    @State private var form = FormModel(initialValues: Deployment())

    var body: some View {
        ExampleBlock(title: "FormList", code: FormCode.list) {
            NoraUI.Form(form, variant: .outlined, layout: .vertical) {
                FormGroup("Environment variables") {
                    FormList(
                        \Deployment.env,
                        columns: [
                            .init(\.key, title: "Key", required: true) { Input(value: $0, placeholder: "KEY") },
                            .init(\.value, title: "Value", flex: 1.4) { Input(value: $0, placeholder: "value") },
                        ],
                        newItem: Variable(),
                        addText: "Add variable",
                        emptyText: "No variables yet"
                    )
                }
            }
        }
    }
}

private struct ModelSettings: Equatable {
    var model: String? = "gpt-5.6-luna"
    var maxTokens: Double? = 4096
    var stream = true
}

private struct FormAutosaveDemo: View {
    private static let models: SelectOptions<String> = ["gpt-5.6-luna", "claude-opus-5-5", "gemini-3-pro"].map { .option($0, value: $0) }

    @State private var saved = ModelSettings()
    @State private var form = FormModel(initialValues: ModelSettings(), valuesChangeDebounce: .milliseconds(400))

    var body: some View {
        ExampleBlock(
            title: "Saves itself", note: "onValuesChange tells of a pause in the edits; sync takes in what is saved elsewhere.",
            code: FormCode.autosave
        ) {
            VStack(alignment: .leading, spacing: 16) {
                NoraUI.Form(form, onValuesChange: { _, settings in saved = settings }) {
                    FormGroup("Model") {
                        FormField(\ModelSettings.model, label: "Model") { Select(options: Self.models, value: $0) }
                        FormField(\ModelSettings.maxTokens, label: "Max output tokens") { InputNumber(value: $0, min: 1) }
                        FormField(\ModelSettings.stream, label: "Streaming", desc: "Render the reply as it arrives") {
                            Switch(isOn: $0)
                        }
                    }
                }
                .onChange(of: saved) { form.sync(saved) }
                ExampleCode("saved: \(saved.model ?? "none"), \(Int(saved.maxTokens ?? 0)) tokens, stream \(saved.stream)")
            }
        }
    }
}

private struct PageInfo: Equatable {
    var title = "Untitled"
    var slug = ""
}

private struct FormFloatDemo: View {
    @Environment(\.toast) private var toast
    @State private var form = FormModel(initialValues: PageInfo())

    var body: some View {
        ExampleBlock(title: "Floating footer", code: FormCode.float) {
            NoraUI.Form(form, variant: .filled, itemMinWidth: 280, onSubmit: save) {
                FormFlatGroup {
                    FormField(\PageInfo.title, label: "Title", desc: "Edit to reveal the floating footer") {
                        Input(value: $0, placeholder: "Title")
                    }
                    FormField(\PageInfo.slug, label: "Slug", divider: true) { Input(value: $0, placeholder: "Slug") }
                }
            }
            .padding(.bottom, 96)
            .overlay(alignment: .bottom) { FormSubmitFooter(form: form, float: true) }
        }
    }

    private func save(_ page: PageInfo) async {
        try? await Task.sleep(for: .milliseconds(800))
        toast.success(ToastOptions(title: "Saved", description: page.title))
    }
}

private struct FormPanelDemo: View {
    @State private var variant = FormVariant.filled
    @State private var streams = true
    @State private var layout: String? = "split"
    @State private var keeps: Double? = 6

    var body: some View {
        ExampleBlock(
            title: "FormPanel", note: "A page of settings: every control keeps its own value, and the rows are divided for you.",
            code: FormCode.panel(variant: variant)
        ) {
            ExampleControl(name: "variant", values: FormVariant.allCases, value: $variant)
        } content: {
            FormPanel(variant: variant) {
                FormGroup("Replies") {
                    FormField(label: "Stream responses") { Switch(isOn: $streams) }
                    if streams {
                        FormField(label: "Keep recent turns", tooltip: "Kept in full, 2 to 20.") {
                            InputNumber(value: $keeps, min: 2, max: 20, controls: false)
                        }
                    }
                    FormField(label: "Diff layout") {
                        Select(options: [.option("Split", value: "split"), .option("Unified", value: "unified")], value: $layout)
                    }
                }
                FormGroup {
                    FormRow { NoraUI.Button("Reset to default") }
                }
            }
        }
    }
}
