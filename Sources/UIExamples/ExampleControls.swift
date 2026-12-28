import SwiftUI
import ThemeKit
import NoraUI

/// One row of a demo's controls: a prop's name, and a select of the values it can take.
struct ExampleControl<Value: Hashable & Sendable>: View {
    let name: String
    let options: SelectOptions<Value>
    var showSearch = false
    @Binding var value: Value

    init(name: String, values: [Value], label: (Value) -> String, showSearch: Bool = false, value: Binding<Value>) {
        self.name = name
        options = values.map { .option(label($0), value: $0) }
        self.showSearch = showSearch
        _value = value
    }

    init(name: String, values: [Value], value: Binding<Value>) where Value: RawRepresentable<String> {
        self.name = name
        options = values.map { .option($0.rawValue, value: $0) }
        _value = value
    }

    init(name: String, value: Binding<Value>) where Value == Bool {
        self.name = name
        options = [.option("false", value: false), .option("true", value: true)]
        _value = value
    }

    var body: some View {
        GridRow {
            SwiftUI.Text(name)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.textSecondary)
                .lineLimit(1)
                .truncationMode(.tail)
                .minimumScaleFactor(0.7)
                .frame(width: 96, alignment: .leading)
            Select(
                options: options,
                value: Binding { value } set: { if let new = $0 { value = new } },
                size: .small,
                variant: .filled,
                showSearch: showSearch
            )
        }
    }
}

/// One row of a demo's controls for a text prop: its name, and an input of its value.
struct ExampleTextControl: View {
    let name: String
    @Binding var value: String

    var body: some View {
        GridRow {
            SwiftUI.Text(name)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.textSecondary)
                .lineLimit(1)
                .truncationMode(.tail)
                .minimumScaleFactor(0.7)
                .frame(width: 96, alignment: .leading)
            Input(value: $value, variant: .filled, size: .small)
        }
    }
}

/// A line of a demo's state, in code type.
struct ExampleCode: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        SwiftUI.Text(text)
            .font(.system(size: 11.5, design: .monospaced))
            .foregroundStyle(.textSecondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(RoundedRectangle(cornerRadius: 4).fill(Color.themed { $0.content.keywordChip }))
    }
}

/// A number a demo is drawn with.
struct ExampleNumberControl: View {
    let name: String
    @Binding var value: Double?
    var min: Double?
    var step: Double = 1

    var body: some View {
        GridRow {
            SwiftUI.Text(name)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.textSecondary)
                .minimumScaleFactor(0.7)
                .frame(width: 96, alignment: .leading)
            InputNumber(value: $value, min: min, step: step, variant: .filled, size: .small)
        }
    }
}
