import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// Alert, laid out as LobeHub UI documents it: the playground, the visual system, diagnostic
/// detail and the callout, then the parameters.
struct AlertExample: View {
    var body: some View {
        ExamplePage(
            title: "Alert",
            summary: "Neutral-first inline feedback with restrained semantic color, actions, dismissal, and expandable diagnostic detail."
        ) {
            AlertPlayground()
            ExampleBlock(title: "Visual system", code: AlertCode.visualSystem) {
                AlertVisualSystemDemo()
            }
            ExampleBlock(title: "Diagnostic detail", code: AlertCode.extra) {
                AlertExtraDemo()
            }
            ExampleBlock(
                title: "Callout",
                note: "variant: .callout is a tip rather than a status: a neutral wash fading to the right, the icon in a tile (a light bulb unless icon is set) and room for an action. Pass an AlertAction to get a small button; any other view renders as is.",
                code: AlertCode.callout
            ) {
                VStack(alignment: .leading, spacing: 8) {
                    Alert(
                        title: "Tip",
                        description: "Fixed-schema surfaces paint as soon as the data lands. Use them for the requests you see every day.",
                        variant: .callout
                    ) {
                        AlertAction("Learn more")
                    }
                    Alert(title: "Pin a chat to keep it at the top of the list.", variant: .callout)
                }
            }
            AlertAPIs()
        }
    }
}

private struct AlertPlayground: View {
    @State private var banner = false
    @State private var closable = true
    @State private var colorfulText = false
    @State private var description = "Review the release notes before promoting this build."
    @State private var detailsExpanded = false
    @State private var glass = false
    @State private var showIcon = true
    @State private var title = "A new deployment is ready for review."
    @State private var type = AlertType.info
    @State private var variant = AlertVariant.soft
    @State private var withAction = true
    @State private var withDetails = true
    @State private var alertKey = 0

    private static let details = [("Environment", "Production"), ("Build", "2026.08.14-rc.3"), ("Request", "req_7f9a2d")]

    var body: some View {
        ExampleBlock(
            title: "Playground",
            code: AlertCode.playground(
                banner: banner, closable: closable, colorfulText: colorfulText, description: description,
                detailsExpanded: detailsExpanded, glass: glass, showIcon: showIcon, title: title, type: type,
                variant: variant, withAction: withAction, withDetails: withDetails
            )
        ) {
            ExampleControl(name: "banner", value: $banner)
            ExampleControl(name: "closable", value: $closable)
            ExampleControl(name: "colorfulText", value: $colorfulText)
            ExampleTextControl(name: "description", value: $description)
            ExampleControl(name: "detailsExpanded", value: $detailsExpanded)
            ExampleControl(name: "glass", value: $glass)
            ExampleControl(name: "showIcon", value: $showIcon)
            ExampleTextControl(name: "title", value: $title)
            ExampleControl(name: "type", values: AlertType.allCases, value: $type)
            ExampleControl(name: "variant", values: AlertVariant.allCases, value: $variant)
            ExampleControl(name: "withAction", value: $withAction)
            ExampleControl(name: "withDetails", value: $withDetails)
        } content: {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Icon(.slidersHorizontal, size: 16)
                        SwiftUI.Text("Interactive playground").font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
                    }
                    SwiftUI.Text("Adjust the controls to test semantic tone, surface, actions, and diagnostic detail.")
                        .font(.app(size: 13)).foregroundStyle(.textSecondary)
                }
                Alert(
                    title: title, description: description.isEmpty ? nil : description, type: type, variant: variant,
                    banner: banner, closable: closable, colorfulText: colorfulText, extraDefaultExpand: detailsExpanded,
                    detailText: "Show technical details", glass: glass, showIcon: showIcon
                ) {
                    if withAction {
                        Button(size: .small) { SwiftUI.Text("Review") }
                    }
                } extra: {
                    if withDetails {
                        VStack(spacing: 6) {
                            ForEach(Self.details, id: \.0) { label, value in
                                HStack {
                                    SwiftUI.Text(label).opacity(0.6)
                                    Spacer()
                                    SwiftUI.Text(value).font(.system(size: 12, design: .monospaced))
                                }
                            }
                        }
                        .font(.app(size: 12))
                    }
                }
                .id("\(alertKey)-\(detailsExpanded)-\(withDetails)-\(withAction)")
                Button(size: .small, action: { alertKey += 1 }) { SwiftUI.Text("Restore alert") }
            }
        }
    }
}

private struct AlertVisualSystemDemo: View {
    @State private var alertKey = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                caption("Neutral-first semantic tones")
                ForEach(AlertType.allCases, id: \.self) { type in
                    Alert(
                        title: type == .secondary ? "Neutral notice" : "\(type.rawValue.capitalized) notice",
                        description: "The supporting description keeps the next action clear.",
                        type: type
                    )
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                caption("Surface variants")
                Alert(title: "Soft surface", type: .success, variant: .soft)
                Alert(title: "Outlined surface", type: .warning, variant: .outlined)
                Alert(title: "Plain surface", type: .secondary, variant: .plain)
            }
            VStack(alignment: .leading, spacing: 8) {
                caption("Dismissal and action")
                Alert(title: "A new deployment is ready for review.", type: .info, closable: true) {
                    Button(size: .small) { SwiftUI.Text("Review") }
                }
                .id(alertKey)
                Button(size: .small, action: { alertKey += 1 }) { SwiftUI.Text("Restore dismissed alert") }
            }
            VStack(alignment: .leading, spacing: 8) {
                caption("Single line, closable (vertical centering)")
                Alert(title: "Bot connected successfully", type: .success, closable: true)
                Alert(
                    title: "Connection test failed",
                    description: "credentials: Failed to authenticate with Feishu API",
                    type: .error,
                    closable: true
                )
            }
        }
    }

    private func caption(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 12)).foregroundStyle(.textPrimary).opacity(0.6)
    }
}

private struct AlertExtraDemo: View {
    private static let details = """
    {
      "code": "ECONNREFUSED",
      "endpoint": "https://api.example.com/v1/models",
      "requestId": "req_7f9a2d"
    }
    """

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Alert(
                title: "The model registry could not be reached.",
                description: "Check the service status before retrying.",
                type: .error,
                extraDefaultExpand: true,
                detailText: "Show technical details"
            ) {
                Highlighter(Self.details, language: "json", variant: .borderless, actionIconSize: .small)
            }
            Alert(title: "Maintenance is in progress.", type: .warning, variant: .outlined, extraIsolate: true) {
                SwiftUI.Text("Check the service status before retrying the request.")
                    .font(.app(size: 14))
                    .foregroundStyle(.textPrimary)
            }
        }
    }
}

/// Alert's parameters, as LobeHub UI's documentation lists them.
private struct AlertAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("API").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("The default soft surface keeps text and controls neutral while reserving semantic color for the icon and a low-opacity background tint. outlined adds a neutral hairline and plain removes the surrounding surface. LobeHub UI's deprecated message, filled and borderless are left out. extra adds a compact disclosure for diagnostics; set extraIsolate when the detail is an independent block that should stay visible.")
                .font(.app(size: 12)).foregroundStyle(.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            APITable(rows: [
                .init(property: "title", description: "The notice", type: "String?", defaultValue: "-"),
                .init(property: "description", description: "Supporting detail displayed beneath the title", type: "String?", defaultValue: "-"),
                .init(property: "type", description: "Its tone: success, info, warning, error or secondary", type: "AlertType", defaultValue: ".info"),
                .init(property: "variant", description: "soft, outlined, plain or callout", type: "AlertVariant", defaultValue: ".soft"),
                .init(property: "action", description: "A view after the message: an AlertAction draws a small button, any other view renders as is", type: "() -> some View", defaultValue: "-"),
                .init(property: "banner", description: "Removes the radius for full-width notices", type: "Bool", defaultValue: "false"),
                .init(property: "closable", description: "Whether the alert can be dismissed", type: "Bool", defaultValue: "false"),
                .init(property: "closeIcon", description: "Custom close affordance", type: "Hugeicon?", defaultValue: ".cancel01"),
                .init(property: "onClose", description: "Called when the close affordance is activated", type: "(() -> Void)?", defaultValue: "-"),
                .init(property: "afterClose", description: "Called after the alert has been removed", type: "(() -> Void)?", defaultValue: "-"),
                .init(property: "colorfulText", description: "Whether the title adopts the semantic color. Neutral text is used by default", type: "Bool", defaultValue: "false"),
                .init(property: "extra", description: "Optional expandable or isolated detail content", type: "() -> some View", defaultValue: "-"),
                .init(property: "extraDefaultExpand", description: "Whether expandable detail content starts open", type: "Bool", defaultValue: "false"),
                .init(property: "extraIsolate", description: "Renders detail content as an independent block instead of a disclosure", type: "Bool", defaultValue: "false"),
                .init(property: "detailText", description: "The disclosure's label (LobeHub UI's text.detail)", type: "String", defaultValue: "\"Show Details\""),
                .init(property: "glass", description: "Frosts what is behind the alert, for translucent host surfaces", type: "Bool", defaultValue: "false"),
                .init(property: "icon", description: "Custom semantic icon", type: "Hugeicon?", defaultValue: "-"),
                .init(property: "showIcon", description: "Shows the icon", type: "Bool", defaultValue: "true"),
            ])
            SwiftUI.Text("AlertAction").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "label", description: "Button text", type: "String", defaultValue: "-"),
                .init(property: "disabled", description: "Disables the button", type: "Bool", defaultValue: "false"),
                .init(property: "onClick", description: "Called when the button is clicked", type: "() -> Void", defaultValue: "-"),
            ])
        }
    }
}
