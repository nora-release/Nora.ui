import SwiftUI
import ThemeKit
import NoraUI

/// Spotlight, laid out as LobeHub UI documents it: the demo with its control, then the parameters.
struct SpotlightExample: View {
    @State private var size: Double? = 64

    var body: some View {
        ExamplePage(title: "Spotlight", summary: "A circle of light that follows the pointer over a view, for hover effects.") {
            ExampleBlock(title: "Default", code: SpotlightCode.basic(size: size ?? 64)) {
                ExampleNumberControl(name: "size", value: $size, min: 1, step: 8)
            } content: {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.themed { $0.content.layoutBackground })
                    .strokeBorder(Color.themed { $0.content.border }, lineWidth: 1)
                    .frame(height: 36)
                    .spotlight(size: size ?? 64)
            }
            VStack(alignment: .leading, spacing: 10) {
                SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
                SwiftUI.Text(".spotlight").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
                APITable(rows: [
                    .init(property: "isOn", description: "Whether there is a light", type: "Bool", defaultValue: "true"),
                    .init(property: "size", description: "How far it reaches from the pointer", type: "CGFloat", defaultValue: "64"),
                    .init(property: "cornerRadius", description: "The corners of the view it stays within", type: "CGFloat", defaultValue: "8"),
                ])
            }
        }
    }
}
