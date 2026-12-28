import SwiftUI
import ThemeKit
import NoraUI

/// How to use toasts and their parameters, as LobeHub UI's documentation lists them.
struct ToastAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading("Usage")
            subheading("Basic Usage")
            ExampleCodeText(ToastCode.usage)
            subheading("Promise Toast")
            ExampleCodeText(ToastCode.promiseUsage)
            subheading("Deduplicated Toast")
            note("Give a toast a stable id when the same event can fire repeatedly (a failing request, a retried upload). Showing it again refreshes the visible toast and resets its timer instead of stacking another copy, and brings it back to the front of the stack if newer toasts have pushed it down.")
            ExampleCodeText(ToastCode.dedupeUsage)
            subheading("Dismiss Toast")
            ExampleCodeText(ToastCode.dismissUsage)
            heading("API")
            subheading("toastHost")
            APITable(rows: [
                .init(property: "center", description: "The center whose toasts it draws", type: "ToastCenter", defaultValue: ".shared"),
                .init(property: "position", description: "Toast position", type: "ToastPosition", defaultValue: ".bottomRight"),
                .init(property: "duration", description: "Default duration", type: "Duration", defaultValue: ".seconds(5)"),
                .init(property: "limit", description: "Maximum number of toasts", type: "Int", defaultValue: "5"),
                .init(property: "swipeDirection", description: "Swipe direction to dismiss", type: "[ToastSwipeDirection]", defaultValue: "[.down, .right]"),
            ])
            subheading("toast")
            APITable(rows: [
                .init(property: "toast()", description: "Show a default toast", type: "(ToastOptions) -> ToastInstance", defaultValue: "-"),
                .init(property: "toast.success()", description: "Show a success toast", type: "(ToastOptions) -> ToastInstance", defaultValue: "-"),
                .init(property: "toast.error()", description: "Show an error toast", type: "(ToastOptions) -> ToastInstance", defaultValue: "-"),
                .init(property: "toast.info()", description: "Show an info toast", type: "(ToastOptions) -> ToastInstance", defaultValue: "-"),
                .init(property: "toast.warning()", description: "Show a warning toast", type: "(ToastOptions) -> ToastInstance", defaultValue: "-"),
                .init(property: "toast.loading()", description: "Show a loading toast", type: "(ToastOptions) -> ToastInstance", defaultValue: "-"),
                .init(property: "toast.promise()", description: "Show a toast for an operation's lifecycle", type: "async throws -> T", defaultValue: "-"),
                .init(property: "toast.dismiss()", description: "Dismiss one toast, or all", type: "(String?) -> Void", defaultValue: "-"),
            ])
            note("A string is a ToastOptions of only a description: toast.success(\"Saved\").")
            subheading("ToastOptions")
            APITable(rows: [
                .init(property: "title", description: "Toast title", type: "String?", defaultValue: "-"),
                .init(property: "description", description: "Toast description", type: "String?", defaultValue: "-"),
                .init(property: "type", description: "Toast type", type: "ToastType", defaultValue: ".default"),
                .init(property: "duration", description: "How long it stays; .zero keeps it", type: "Duration?", defaultValue: "host's"),
                .init(property: "closable", description: "Whether closable", type: "Bool", defaultValue: "true"),
                .init(property: "hideCloseButton", description: "Hide the close button", type: "Bool", defaultValue: "false"),
                .init(property: "icon", description: "Custom icon", type: "Hugeicon?", defaultValue: "-"),
                .init(property: "id", description: "Stable id used to deduplicate toasts", type: "String?", defaultValue: "-"),
                .init(property: "placement", description: "Toast placement, overrides the host's position", type: "ToastPosition?", defaultValue: "-"),
                .init(property: "onClose", description: "Callback when closed", type: "(() -> Void)?", defaultValue: "-"),
                .init(property: "onRemove", description: "Callback when removed", type: "(() -> Void)?", defaultValue: "-"),
                .init(property: "actions", description: "Action buttons", type: "[ToastAction]", defaultValue: "[]"),
            ])
            subheading("ToastAction")
            APITable(rows: [
                .init(property: "label", description: "Action button label", type: "String", defaultValue: "-"),
                .init(property: "variant", description: "primary, secondary, text, danger or ghost", type: "ToastActionVariant", defaultValue: ".primary"),
                .init(property: "onClick", description: "Click handler", type: "() -> Void", defaultValue: "-"),
            ])
            subheading("ToastPosition")
            ExampleCodeText("enum ToastPosition { case top, topLeft, topRight, bottom, bottomLeft, bottomRight }")
            subheading("ToastType")
            ExampleCodeText("enum ToastType { case success, info, warning, error, loading, default }")
        }
    }

    private func heading(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }

    private func subheading(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 4)
    }

    private func note(_ text: String) -> some View {
        SwiftUI.Text(text)
            .font(.app(size: 12)).foregroundStyle(.textTertiary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A code sample in the page's text, as the documentation's pure code blocks show it.
struct ExampleCodeText: View {
    let code: String

    init(_ code: String) {
        self.code = code
    }

    var body: some View {
        Highlighter(code, language: "swift", variant: .outlined)
    }
}
