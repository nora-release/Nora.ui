import SwiftUI
import ThemeKit
import NoraUI

/// Steps, laid out as LobeHub UI documents it: a flow, a guide list, a dotted list, then its
/// parameters.
struct StepsExample: View {
    @State private var current = 0
    @State private var orientation = StepsOrientation.horizontal
    @State private var variant = StepsVariant.default
    @State private var hasCurrent = true
    @State private var error = false

    var body: some View {
        ExamplePage(
            title: "Steps",
            summary: "A numbered sequence for multi-step flows, or a neutral vertical guide list when no step is current."
        ) {
            ExampleBlock(
                title: "Default",
                note: "With current, steps before it are finish, it is process, later ones are wait; an item's own status wins. Without current, every step is a neutral guide step.",
                code: StepsCode.default(orientation: orientation, variant: variant, hasCurrent: hasCurrent, error: error)
            ) {
                ExampleControl(name: "orientation", values: StepsOrientation.allCases, label: \.rawValue, value: $orientation)
                ExampleControl(name: "variant", values: StepsVariant.allCases, label: \.rawValue, value: $variant)
                ExampleControl(name: "current", value: $hasCurrent)
                ExampleControl(name: "status: error", value: $error)
            } content: {
                Flexbox(gap: 12, padding: 16) {
                    Steps(
                        items: [
                            StepItem(title: "Select type", description: orientation == .vertical ? "Pick what to make." : nil),
                            StepItem(title: "Fill form", description: orientation == .vertical ? "Give it a name and a goal." : nil, status: error ? .error : nil),
                            StepItem(title: "Done"),
                        ],
                        current: hasCurrent ? current : nil,
                        orientation: orientation,
                        variant: variant
                    )
                    StepsNavigation(current: $current, last: 2)
                }
                .frame(minHeight: 140)
            }
            ExampleBlock(title: "Basic", code: StepsCode.basic) {
                Flexbox(gap: 32, padding: 16) {
                    Flexbox(gap: 12) {
                        Steps(
                            items: [StepItem(title: "Select type"), StepItem(title: "Fill form"), StepItem(title: "Done")],
                            current: current
                        )
                        StepsNavigation(current: $current, last: 2)
                    }
                    Steps(
                        items: [
                            StepItem(title: "Create an assistant", description: "Describe the assistant you want in one sentence.", icon: .pencilRuler),
                            StepItem(title: "Improve the product", description: "Anonymous usage data shows which features matter most.", icon: .chartLineData01),
                            StepItem(title: "Stay in control", description: "Turn data collection off at any time in settings.", icon: .shield01),
                        ],
                        orientation: .vertical
                    )
                    Steps(
                        items: [
                            StepItem(title: "Install Node.js 18 or later"),
                            StepItem(title: "Run npx @modelcontextprotocol/server"),
                            StepItem(title: "Enter the port in plugin settings"),
                        ],
                        orientation: .vertical,
                        variant: .dot
                    )
                }
            }
            ExampleBlock(title: "Time", note: "time sits at the end of the title row.", code: StepsCode.time) {
                Steps(
                    items: [
                        StepItem(title: "Order placed", description: "We have your order.", time: "09:12"),
                        StepItem(title: "Shipped", description: "On its way from the warehouse.", time: "13:40"),
                        StepItem(title: "Delivered", time: "Tomorrow"),
                    ],
                    current: 1,
                    orientation: .vertical
                )
                .frame(width: 320)
                .padding(16)
            }
            StepsAPIs()
        }
    }
}

/// Back and Next, as the demo moves its flow along.
private struct StepsNavigation: View {
    @Binding var current: Int
    let last: Int

    var body: some View {
        HStack(spacing: 8) {
            NoraUI.Button("Back", disabled: current == 0) { current -= 1 }
            NoraUI.Button("Next", variant: .primary, disabled: current == last) { current += 1 }
        }
    }
}

/// Steps' parameters, as LobeHub UI's documentation lists them.
private struct StepsAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("Steps") { APITable(rows: Self.steps) }
            section("StepItem") { APITable(rows: Self.item) }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            content()
        }
    }

    static let steps: [APITable.Row] = [
        .init(property: "items", description: "The steps", type: "[StepItem]", defaultValue: "-"),
        .init(property: "current", description: "The step in process; without it every step is a neutral guide step", type: "Int?", defaultValue: "-"),
        .init(property: "orientation", description: "Which way the steps run", type: "horizontal | vertical", defaultValue: "horizontal"),
        .init(property: "variant", description: "A numbered circle or a small dot", type: "default | dot", defaultValue: "default"),
        .init(property: "indicatorRender", description: "Content of a step's circle; return nil to keep the default (a check when finished, else the number). An item's own icon wins. Not used by dot", type: "((StepIndicatorInfo) -> AnyView?)?", defaultValue: "-"),
    ]

    static let item: [APITable.Row] = [
        .init(property: "key", description: "Identity of the step", type: "String?", defaultValue: "-"),
        .init(property: "title", description: "The step's title", type: "String?", defaultValue: "-"),
        .init(property: "description", description: "A line or two under the title", type: "String?", defaultValue: "-"),
        .init(property: "icon", description: "Shown in the circle in place of the number", type: "Hugeicon?", defaultValue: "-"),
        .init(property: "status", description: "Wins over what current makes of the step", type: "wait | process | finish | error", defaultValue: "-"),
        .init(property: "time", description: "Time or date shown at the end of the title row", type: "String?", defaultValue: "-"),
    ]
}
