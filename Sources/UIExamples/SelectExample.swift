import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// Select, laid out as LobeHub UI documents it: the demos with their controls, then the
/// parameters.
struct SelectExample: View {
    @State private var allowClear = true
    @State private var loading = false
    @State private var popupMatchSelectWidth = true
    @State private var shadow = false
    @State private var showSearch = false
    @State private var size = SelectSize.middle
    @State private var variant = SelectVariant.filled

    var body: some View {
        ExamplePage(title: "Select", summary: "A trigger showing the chosen value, and a popup of options to choose from.") {
            ExampleBlock(title: "Default", code: SelectCode.default(SelectCode.Props(
                allowClear: allowClear, loading: loading, popupMatchSelectWidth: popupMatchSelectWidth,
                shadow: shadow, showSearch: showSearch, size: size, variant: variant
            ))) {
                controls
            } content: {
                defaultDemos
            }
            ExampleBlock(title: "Clear Value Contract", note: "Select a region, then clear it. The callback value must become nil.", code: SelectCode.clearValue) {
                ClearValueDemo()
            }
            ExampleBlock(
                title: "Search Keeps Selected Value",
                note: "Type a search term that does not match the selected option, then close the popup. The value must stay unchanged and the onChange count must stay at 0.",
                code: SelectCode.searchKeepsValue
            ) {
                SearchKeepsValueDemo()
            }
            ExampleBlock(title: "Tags with Closed Popup", note: "The popup is forced closed. Type a tag and press Return, comma, or space.", code: SelectCode.closedTags) {
                ClosedTagsDemo()
            }
            ExampleBlock(title: "Custom Render", note: "labelRender draws the chosen value in the trigger; optionRender draws each option.", code: SelectCode.customRender) {
                CustomRenderDemo()
            }
            ExampleBlock(
                title: "Trailing Description",
                note: "Every option keeps the check indicator's slot, so trailing text lines up whether or not the option is selected.",
                code: SelectCode.trailingDescription
            ) {
                Select(options: Self.plans, defaultValue: "small")
                    .frame(width: 420)
            }
            ExampleBlock(title: "Selected Indicator Variant", code: SelectCode.indicator) {
                VStack(spacing: 16) {
                    Select(options: Self.fruits, defaultValue: "banana", placeholder: "Check indicator (default)", selectedIndicatorVariant: .check)
                    Select(options: Self.fruits, defaultValue: "banana", placeholder: "Bold indicator", selectedIndicatorVariant: .bold)
                }
            }
            ExampleBlock(title: "Long List", note: "A thousand options; rows are made only as they scroll into view.", code: SelectCode.longList) {
                Select(options: Self.manyOptions(1000), defaultValue: "option-500", showSearch: true)
            }
            SelectAPIs()
        }
    }

    private var defaultDemos: some View {
        VStack(spacing: 16) {
            Select(
                options: Self.groupedFruits, defaultValue: "orange", placeholder: "Behavior: default", prefix: .sparkles,
                size: size, variant: variant, behaviorVariant: .default, allowClear: allowClear, showSearch: showSearch,
                loading: loading, shadow: shadow, popupMatchSelectWidth: popupWidth
            )
            Select(
                options: Self.groupedFruits, defaultValue: "lemon", placeholder: "Behavior: item-aligned",
                size: size, variant: variant, behaviorVariant: .itemAligned, allowClear: allowClear, showSearch: showSearch,
                loading: loading, shadow: shadow, popupMatchSelectWidth: popupWidth
            )
            Select(
                options: Self.manyOptions(120), defaultValue: "option-60", placeholder: "Long list (default / listHeight: 450)",
                size: size, variant: variant, allowClear: allowClear, showSearch: showSearch,
                loading: loading, shadow: shadow, popupMatchSelectWidth: popupWidth, listHeight: 450
            )
            Select(
                options: Self.manyOptions(120), defaultValue: "option-60", placeholder: "Long list (item-aligned)",
                size: size, variant: variant, behaviorVariant: .itemAligned, allowClear: allowClear, showSearch: showSearch,
                loading: loading, shadow: shadow, popupMatchSelectWidth: popupWidth
            )
            Select(
                options: Self.groupedFruits, defaultValue: "blueberry", placeholder: "Readonly",
                size: size, variant: variant, allowClear: allowClear, readOnly: true, shadow: shadow
            )
            Select(
                options: Self.groupedFruits, defaultValue: "disabled", placeholder: "Disabled",
                size: size, variant: variant, allowClear: allowClear, disabled: true, shadow: shadow
            )
            Select(
                options: Self.groupedFruits, defaultValue: "strawberry", placeholder: "Searchable",
                size: size, variant: variant, allowClear: true, showSearch: true,
                loading: loading, shadow: shadow, popupMatchSelectWidth: popupWidth
            )
            Select(
                options: Self.groupedFruits, mode: .tags, tokenSeparators: [",", ";"], placeholder: "Type tags...",
                size: size, variant: variant, allowClear: allowClear, showSearch: showSearch,
                loading: loading, shadow: shadow, popupMatchSelectWidth: popupWidth
            )
        }
    }

    private var popupWidth: SelectPopupWidth {
        popupMatchSelectWidth ? true : false
    }

    @ViewBuilder private var controls: some View {
        Group {
            ExampleControl(name: "allowClear", value: $allowClear)
            ExampleControl(name: "loading", value: $loading)
            ExampleControl(name: "popupMatchSelectWidth", value: $popupMatchSelectWidth)
            ExampleControl(name: "shadow", value: $shadow)
            ExampleControl(name: "showSearch", value: $showSearch)
            ExampleControl(name: "size", values: SelectSize.allCases, value: $size)
            ExampleControl(name: "variant", values: [.outlined, .borderless, .filled], value: $variant)
        }
    }
}

// MARK: Demos

private struct ClearValueDemo: View {
    @State private var value: String? = "us-west-2"
    @State private var latest: String? = "us-west-2"

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Select(
                options: [.option("US East", value: "us-east-1"), .option("US West", value: "us-west-2")],
                value: $value,
                onChange: { latest = $0 },
                placeholder: "Select a region",
                allowClear: true
            )
            ExampleCode("Latest onChange value: \(latest ?? "nil")")
        }
    }
}

private struct SearchKeepsValueDemo: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SingleCase()
            MultipleCase(title: "Multiple", mode: .multiple)
            MultipleCase(title: "Tags", mode: .tags)
        }
    }

    private struct SingleCase: View {
        @State private var value: String? = "banana"
        @State private var count = 0

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                SwiftUI.Text("Single").font(.app(size: 13, weight: .semibold)).foregroundStyle(.textPrimary)
                Select(
                    options: SelectExample.fruits, value: $value, onChange: { _ in count += 1 },
                    placeholder: "Type a keyword that matches nothing, e.g. zzz", showSearch: true
                )
                ExampleCode("Current value: \(value.map { "\"\($0)\"" } ?? "nil")")
                ExampleCode("onChange count: \(count)")
            }
        }
    }

    private struct MultipleCase: View {
        let title: String
        let mode: SelectMode
        @State private var value = ["apple", "cherry"]
        @State private var count = 0

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                SwiftUI.Text(title).font(.app(size: 13, weight: .semibold)).foregroundStyle(.textPrimary)
                Select(
                    options: SelectExample.fruits, mode: mode, value: $value, onChange: { _ in count += 1 },
                    placeholder: "Type a keyword that matches nothing, e.g. zzz", showSearch: true
                )
                ExampleCode("Current value: \(value)")
                ExampleCode("onChange count: \(count)")
            }
        }
    }
}

private struct ClosedTagsDemo: View {
    @State private var tags: [String] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Select(
                mode: .tags, value: $tags, tokenSeparators: [",", "，", " "],
                placeholder: "Type a tag and press Return", open: false
            )
            ExampleCode("Tags: \(tags)")
        }
    }
}

private struct CustomRenderDemo: View {
    var body: some View {
        Select(
            options: Self.models,
            defaultValue: "claude",
            labelRender: { option in AnyView(Self.model(option.label, icone: Self.icone(for: option.value))) },
            optionRender: { option, _ in AnyView(Self.model(option.label, icone: Self.icone(for: option.value))) }
        )
        .frame(width: 320)
    }

    private static let models: SelectOptions<String> = [
        .option("Claude", value: "claude"),
        .option("GPT", value: "gpt"),
        .option("Gemini", value: "gemini"),
    ]

    private static func icone(for value: String) -> Hugeicon {
        switch value {
        case "claude": .sparkles
        case "gpt": .atom01
        default: .star
        }
    }

    private static func model(_ name: String, icone: Hugeicon) -> some View {
        HStack(spacing: 8) {
            Icon(icone, size: .small, color: .textSecondary)
            SwiftUI.Text(name)
        }
    }
}

// MARK: Data

extension SelectExample {
    static let groupedFruits: SelectOptions<String> = [
        .group("Citrus", [SelectOption("Orange", value: "orange"), SelectOption("Lemon", value: "lemon")]),
        .group("Berry", [SelectOption("Strawberry", value: "strawberry"), SelectOption("Blueberry", value: "blueberry")]),
        .option("Disabled", value: "disabled", disabled: true),
    ]

    static let fruits: SelectOptions<String> = ["Apple", "Banana", "Cherry", "Durian", "Elderberry"].map {
        .option($0, value: $0.lowercased())
    }

    static let plans: SelectOptions<String> = [
        ("Small", "small", "2 vCPU, 2 GiB memory, 20 GiB disk."),
        ("Medium", "medium", "4 vCPU, 4 GiB memory, 40 GiB disk."),
        ("Large", "large", "8 vCPU, 16 GiB memory, 80 GiB disk."),
    ].map { label, value, desc in
        .option(SelectOption(value: value, title: label) {
            HStack(spacing: 8) {
                SwiftUI.Text(label)
                Spacer(minLength: 8)
                SwiftUI.Text(desc).foregroundStyle(.textSecondary)
            }
        })
    }

    static func manyOptions(_ count: Int) -> SelectOptions<String> {
        (1 ... count).map { .option("Option \($0)", value: "option-\($0)") }
    }
}
