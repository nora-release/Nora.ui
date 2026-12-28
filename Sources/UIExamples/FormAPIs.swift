import SwiftUI
import ThemeKit

/// What a form and its parts take.
struct FormAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("Rules of thumb").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            note("• Changing one field draws only that field again, and the views that read it with form[\\.name].")
            note("• onValuesChange tells of the person's edits only; setValue(_:_:asUser: true) makes a change from code one.")
            note("• .auto checks a field as it loses the focus once edited, then at every change while it has an error. A field nobody touched says nothing. A submit checks everything and goes to the first error.")
            note("• Return in a text field submits the form.")
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary).padding(.top, 12)
            model
            form
            field
            group
            list
            footer
            panel
        }
    }

    @ViewBuilder private var model: some View {
        heading("FormModel")
        APITable(rows: [
            .init(property: "initialValues", description: "The values it starts from. A reset goes back to them, or to the latest set by code, synced or submitted", type: "Values", defaultValue: "-"),
            .init(property: "schema", description: "Rules for the whole form: .rule for a field, .rows for one of every row, .form for fields against each other", type: "FormSchema<Values>", defaultValue: "[]"),
            .init(property: "validateOn", description: "When its fields are checked", type: "FormValidateOn", defaultValue: ".auto"),
            .init(property: "valuesChangeDebounce", description: "How long a pause ends a run of edits told to onValuesChange", type: "Duration", defaultValue: ".zero"),
            .init(property: "form[\\.path]", description: "A value; a view reading it follows only that field", type: "Value", defaultValue: "-"),
            .init(property: "values / isDirty", description: "All the values, and whether they differ from those a reset goes back to", type: "Values / Bool", defaultValue: "-"),
            .init(property: "setValue(_:_:asUser:)", description: "Sets a value from code", type: "", defaultValue: "-"),
            .init(property: "sync(_:)", description: "Takes in values kept elsewhere, leaving what the person changed", type: "", defaultValue: "-"),
            .init(property: "validate(_:)", description: "Checks the fields named, or all", type: "async -> FormValidation", defaultValue: "-"),
            .init(property: "setErrors(_:)", description: "Shows errors found by a server. Set in onSubmit, they fail that submit", type: "", defaultValue: "-"),
            .init(property: "focus(_:)", description: "Focuses the control of one field", type: "", defaultValue: "-"),
            .init(property: "submit()", description: "Checks everything, then calls onSubmit", type: "async -> FormValidation", defaultValue: "-"),
            .init(property: "reset(_:) / resetField(_:)", description: "Puts the form, or one field, back", type: "", defaultValue: "-"),
            .init(property: "append / remove / move", description: "Changes the rows of a list", type: "", defaultValue: "-"),
        ])
    }

    @ViewBuilder private var form: some View {
        heading("Form")
        APITable(rows: [
            .init(property: "form", description: "The values, kept by you in @State", type: "FormModel<Values>", defaultValue: "-"),
            .init(property: "variant", description: "How its groups are drawn; plain is a bare column", type: "FormVariant", defaultValue: ".borderless"),
            .init(property: "layout", description: "Labels beside their controls, or above them", type: "FormLayout", defaultValue: ".horizontal"),
            .init(property: "gap", description: "The space between groups", type: "CGFloat?", defaultValue: "-"),
            .init(property: "itemMinWidth", description: "The width of the controls beside a label", type: "CGFloat?", defaultValue: "-"),
            .init(property: "onValuesChange", description: "Called after the person's edits with the fields changed and all values", type: "(Set<PartialKeyPath>, Values) -> Void", defaultValue: "-"),
            .init(property: "submitsOnReturn", description: "Whether Return in a text field submits it", type: "Bool", defaultValue: "true"),
            .init(property: "onSubmit", description: "Called with values that passed; the form is submitting until it returns", type: "(Values) async -> Void", defaultValue: "-"),
        ])
    }

    @ViewBuilder private var field: some View {
        heading("FormField")
        APITable(rows: [
            .init(property: "path", description: "The value it edits. Leave it out for a row whose control keeps its own state", type: "WritableKeyPath", defaultValue: "-"),
            .init(property: "label / desc / extra", description: "Its name, a line under the name, a line under the control", type: "String?", defaultValue: "-"),
            .init(property: "tooltip", description: "What it is for, while the pointer is on a question mark after the name", type: "String?", defaultValue: "-"),
            .init(property: "tag / avatar", description: "A tag after the name, a view before it", type: "String? / AnyView?", defaultValue: "-"),
            .init(property: "required", description: "Whether it must be filled in, or the message for when it is not", type: "FormRequired", defaultValue: "false"),
            .init(property: "validate", description: "What is wrong with the value, or nil; it may take its time", type: "(Value, Values) async -> String?", defaultValue: "-"),
            .init(property: "validateOn", description: "Overrides the form's", type: "FormValidateOn?", defaultValue: "-"),
            .init(property: "validateDebounce", description: "The pause in typing before a check", type: "Duration", defaultValue: ".zero"),
            .init(property: "deps", description: "Fields whose change has this one checked again", type: "[PartialKeyPath]", defaultValue: "[]"),
            .init(property: "bare", description: "Only the control, with no label or message", type: "Bool", defaultValue: "false"),
            .init(property: "divider / layout / minWidth", description: "A line above it; its own layout and width", type: "Bool / FormLayout? / CGFloat?", defaultValue: "-"),
            .init(property: "render", description: "Draws the control from the field's value, error, touched and validating", type: "(FormFieldState) -> View", defaultValue: "-"),
        ])
    }

    @ViewBuilder private var group: some View {
        heading("FormGroup")
        APITable(rows: [
            .init(property: "title / desc / icon", description: "The group's name, a line under it, an icon before it", type: "String? / Hugeicon?", defaultValue: "-"),
            .init(property: "variant", description: "Overrides the form's", type: "FormVariant?", defaultValue: "-"),
            .init(property: "collapsible", description: "Whether it folds away; a card does unless told not to", type: "Bool?", defaultValue: "-"),
            .init(property: "defaultActive / active", description: "Whether it starts open, or is, kept by you", type: "Bool / Binding<Bool>?", defaultValue: "true"),
            .init(property: "onCollapse", description: "Called as it opens or folds away", type: "(Bool) -> Void", defaultValue: "-"),
            .init(property: "extra", description: "At the end of the title's row", type: "View", defaultValue: "-"),
        ])
    }

    @ViewBuilder private var list: some View {
        heading("FormList")
        APITable(rows: [
            .init(property: "list", description: "The value that is a list", type: "WritableKeyPath", defaultValue: "-"),
            .init(property: "columns", description: "The table's columns: path, title, flex, required, validate and the control", type: "[FormListColumn]", defaultValue: "-"),
            .init(property: "newItem", description: "The row the button adds", type: "Row", defaultValue: "-"),
            .init(property: "addText / emptyText", description: "What the button says, and what shows with no row", type: "String", defaultValue: "\"Add\" / \"No items yet\""),
            .init(property: "content", description: "Rows you lay out yourself, with add, remove and move; a field in one is FormField(row[\\.key])", type: "(FormListRows) -> View", defaultValue: "-"),
        ])
    }

    @ViewBuilder private var footer: some View {
        heading("FormSubmitFooter")
        APITable(rows: [
            .init(property: "form", description: "For a footer outside its form", type: "FormModel<Values>", defaultValue: "-"),
            .init(property: "float", description: "A pill that comes up once something is changed", type: "Bool", defaultValue: "false"),
            .init(property: "enableReset", description: "Offers a reset while there is something unsaved", type: "Bool", defaultValue: "true"),
            .init(property: "submitDisabled", description: "Greys the submit button out", type: "Bool", defaultValue: "false"),
            .init(property: "texts", description: "Words of your own: submit, reset, unsaved", type: "FormSubmitFooterTexts", defaultValue: "-"),
            .init(property: "onReset", description: "Called after the form went back", type: "() -> Void", defaultValue: "-"),
        ])
    }

    @ViewBuilder private var panel: some View {
        heading("FormPanel")
        APITable(rows: [
            .init(property: "variant / layout / gap / itemMinWidth", description: "As Form's, for rows whose controls keep their own values", type: "", defaultValue: ".filled / .horizontal / 16 / -"),
            .init(property: "dividers", description: "A line above every row but a group's first", type: "Bool", defaultValue: "true"),
            .init(property: "collapsible", description: "Whether a card with a title folds away when its group does not say", type: "Bool", defaultValue: "false"),
            .init(property: "FormRow", description: "A row with a layout of its own, spaced and divided as the fields are", type: "View", defaultValue: "-"),
        ])
    }

    private func heading(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }

    private func note(_ text: String) -> some View {
        SwiftUI.Text(verbatim: text).font(.app(size: 12)).foregroundStyle(.textTertiary).fixedSize(horizontal: false, vertical: true)
    }
}
