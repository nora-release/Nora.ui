import SwiftUI
import ThemeKit
import NoraUI

/// ProgressiveBlur, laid out as LobeHub UI documents it: the overlay with its controls, the
/// wrapper, each edge, each mode, then its parameters.
struct ProgressiveBlurExample: View {
    @State private var gradientOpacity = 0.5
    @State private var height: CGFloat = 96
    @State private var layers = 3
    @State private var maxBlur: CGFloat = 12
    @State private var mode = ProgressiveBlurMode.auto

    var body: some View {
        ExamplePage(
            title: "ProgressiveBlur",
            summary: "ProgressiveBlur fades the edge of an overflowing area with stacked backdrop blur layers that ramp from sharp to blurred, plus a theme-tinted gradient for text contrast. It falls back to the gradient alone when transparency is reduced."
        ) {
            ExampleBlock(
                title: "Default",
                note: "LobeHub UI lays an overlay beside the scroller. SwiftUI cannot blur what lies behind a view, so put .progressiveBlur() on the scroll view's content: the band stays on the visible edge while the content scrolls under it.",
                code: ProgressiveBlurCode.default(gradientOpacity: gradientOpacity, height: height, layers: layers, maxBlur: maxBlur, mode: mode)
            ) {
                ExampleControl(name: "gradientOpacity", values: [0, 0.25, 0.5, 0.75, 1], label: { String(format: "%.2f", $0) }, value: $gradientOpacity)
                ExampleControl(name: "height", values: [16, 48, 96, 144, 200], label: { "\(Int($0))" }, value: $height)
                ExampleControl(name: "layers", values: Array(1 ... 8), label: { "\($0)" }, value: $layers)
                ExampleControl(name: "maxBlur", values: [0, 3, 6, 9, 12], label: { "\(Int($0))" }, value: $maxBlur)
                ExampleControl(name: "mode", values: ProgressiveBlurMode.allCases, label: { $0.rawValue }, value: $mode)
            } content: {
                BlurFrame(height: 320) {
                    ScrollView {
                        BlurReport()
                            .progressiveBlur(height: height, layers: layers, maxBlur: maxBlur, mode: mode, gradientOpacity: gradientOpacity)
                    }
                }
                .padding(16)
            }
            ExampleBlock(
                title: "Wrapper",
                note: "With content it makes the content scrollable and lays the blur band over its edge.",
                code: ProgressiveBlurCode.wrapper
            ) {
                BlurFrame(height: 320) {
                    ProgressiveBlur(height: 80) { BlurReport() }
                }
                .padding(16)
            }
            ExampleBlock(
                title: "Position",
                note: "position picks the edge. For left and right, height is the width of the band.",
                code: ProgressiveBlurCode.position
            ) {
                Flexbox(gap: 16, padding: 16) {
                    BlurFrame(height: 240) {
                        ScrollView {
                            BlurReport()
                                .progressiveBlur(position: .top)
                                .progressiveBlur(position: .bottom)
                        }
                    }
                    BlurFrame(height: nil) {
                        ScrollView(.horizontal) {
                            BlurStrip()
                                .progressiveBlur(position: .left, height: 48)
                                .progressiveBlur(position: .right, height: 48)
                        }
                    }
                }
            }
            ExampleBlock(
                title: "Mode",
                note: "auto blurs, and draws a stronger gradient alone while Reduce Transparency is on. blur always blurs; gradient never does, which is the cheap option for long lists.",
                code: ProgressiveBlurCode.mode
            ) {
                Flexbox(horizontal: true, gap: 16, padding: 16) {
                    ForEach(ProgressiveBlurMode.allCases, id: \.self) { mode in
                        Flexbox(gap: 8) {
                            SwiftUI.Text("mode=\"\(mode.rawValue)\"")
                                .font(.app(size: 12).monospaced())
                                .foregroundStyle(.textSecondary)
                            BlurFrame(height: 240) {
                                ScrollView {
                                    BlurReport().progressiveBlur(height: 96, mode: mode)
                                }
                            }
                        }
                        .flex(1)
                    }
                }
            }
            ProgressiveBlurAPIs()
        }
    }
}

/// The demos' frame: the layout background in a rounded border.
private struct BlurFrame<Content: View>: View {
    let height: CGFloat?
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(Color.themed { $0.content.layoutBackground })
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.themed { $0.content.border }, lineWidth: 1)
            }
    }
}

/// LobeHub UI's demo report: sections with a title, tags and text.
private struct BlurReport: View {
    private static let sections: [(title: String, tags: [String], text: String)] = [
        ("Summary", ["Goal", "Q3"], "Weekly active users grew 18% after the onboarding checklist shipped, beating the 12% target set at kickoff."),
        ("Activation", ["Activation"], "Day-one activation rose from 41% to 52%. Most of the lift came from the guided first task and the template gallery."),
        ("Retention", ["Retention", "Risk"], "Week-four retention is flat at 33%. Users who skip the checklist churn twice as often, so the next milestone targets them."),
        ("Revenue", ["Revenue"], "Paid conversion moved from 3.1% to 3.6%, with annual plans now 44% of new subscriptions."),
        ("Next steps", ["Next"], "Ship contextual tips for skipped steps, add an email nudge on day three and re-run the cohort analysis in two weeks."),
    ]

    var body: some View {
        Flexbox(gap: 20, padding: 20) {
            ForEach(Self.sections, id: \.title) { section in
                Flexbox(gap: 8) {
                    Flexbox(horizontal: true, align: .center, gap: 8) {
                        SwiftUI.Text(section.title)
                            .font(.app(size: 14, weight: .semibold))
                            .foregroundStyle(.textPrimary)
                        ForEach(section.tags, id: \.self) { Tag($0) }
                    }
                    SwiftUI.Text(section.text)
                        .font(.app(size: 14))
                        .lineSpacing(5)
                        .foregroundStyle(.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

/// LobeHub UI's demo strip: twelve cards in a row.
private struct BlurStrip: View {
    var body: some View {
        Flexbox(horizontal: true, gap: 12, padding: 16) {
            ForEach(1 ... 12, id: \.self) { index in
                SwiftUI.Text("Card \(index)")
                    .font(.app(size: 14))
                    .foregroundStyle(.textPrimary)
                    .frame(width: 120, height: 96)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.themed { $0.content.controlHover }))
            }
        }
    }
}

/// ProgressiveBlur's parameters, as LobeHub UI's documentation lists them.
private struct ProgressiveBlurAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("ProgressiveBlur { content } makes the content scrollable; .progressiveBlur() takes the same parameters on a scroll view's content. The blur is drawn from the content itself, so a view AppKit draws inside it (a text field) does not blur.")
                .font(.app(size: 12)).foregroundStyle(.textTertiary)
            APITable(rows: [
                .init(property: "position", description: "The edge the blur sits on; it ramps from none to maxBlur toward it", type: "ProgressiveBlurPosition", defaultValue: ".bottom"),
                .init(property: "height", description: "The band's size along the blur: its height at the top or bottom, its width at the left or right", type: "CGFloat", defaultValue: "64"),
                .init(property: "layers", description: "How many blur layers are stacked (1–8), each doubling the blur before it", type: "Int", defaultValue: "3"),
                .init(property: "maxBlur", description: "The blur at the very edge, clamped to 0–12", type: "CGFloat", defaultValue: "12"),
                .init(property: "mode", description: "auto: blur, the gradient alone while Reduce Transparency is on. blur: always. gradient: never", type: "ProgressiveBlurMode", defaultValue: ".auto"),
                .init(property: "color", description: "The contrast gradient's tint", type: "Color?", defaultValue: "layout background"),
                .init(property: "gradientOpacity", description: "The gradient's opacity, 0 to 1; doubled (up to 1) when drawn without the blur", type: "Double", defaultValue: "0.5"),
            ])
        }
    }
}
