import SwiftUI
import ThemeKit
import NoraUI

/// Progress, laid out as LobeHub UI documents it: the basic demo, then the parameters.
struct ProgressExample: View {
    var body: some View {
        ExamplePage(
            title: "Progress",
            summary: "Line, segmented, inset, and circular progress indicators with status colors and a determinate info label."
        ) {
            ExampleBlock(title: "Basic", code: ProgressCode.basic) {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(spacing: 12) {
                        Progress(percent: 62, label: "Uploading skill.zip")
                        Progress(percent: 100, status: .success, label: "Indexing")
                        Progress(percent: 33, status: .exception, label: "Export")
                        Progress(percent: 48, status: .active, label: "Syncing")
                    }
                    VStack(spacing: 12) {
                        Progress(percent: 62, variant: .segments)
                        Progress(percent: 100, variant: .segments, status: .success)
                        Progress(percent: 33, variant: .segments, status: .exception)
                    }
                    VStack(spacing: 12) {
                        Progress(percent: 62, variant: .inset)
                        Progress(percent: 48, variant: .inset, status: .active)
                        Progress(percent: 100, variant: .inset, status: .success)
                    }
                    HStack(spacing: 16) {
                        Progress(percent: 62, type: .circle, size: .small)
                        Progress(percent: 62, type: .circle, size: .middle)
                        Progress(percent: 62, type: .circle, size: .large)
                        Progress(percent: 100, type: .circle, status: .success)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            ProgressAPIs()
        }
    }
}

/// Progress's parameters, as LobeHub UI's documentation lists them.
private struct ProgressAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            note("Variants: type .line (default) has three variants: .line (a label and value row above a thin track, and an optional muted caption under it), .segments (independent cells, as many as segments), and .inset (a meter: a filled pill and a remaining pill split by a small gap). type .circle draws a ring instead, with label and caption stacked beside it when set; strokeWidth sets the ring thickness.")
            note("Status: .normal, .active, .success or .exception. .success and .exception replace the info text with a check or cross icon (showStatusIcon: false keeps the text); .active adds a shimmer to the line and inset bars.")
            APITable(rows: [
                .init(property: "percent", description: "Progress from 0 to 100; values outside are clamped", type: "Double", defaultValue: "-"),
                .init(property: "type", description: "A bar or a ring", type: "ProgressType", defaultValue: ".line"),
                .init(property: "variant", description: "Shape of a line progress", type: "ProgressVariant", defaultValue: ".line"),
                .init(property: "status", description: "Status colour; active adds a shimmer", type: "ProgressStatus", defaultValue: ".normal"),
                .init(property: "size", description: "Preset, or points: a line's track height, a circle's diameter", type: "ProgressSize", defaultValue: ".middle"),
                .init(property: "label", description: "Text above the bar, or beside the ring", type: "String?", defaultValue: "-"),
                .init(property: "caption", description: "Muted line under the bar, or under the label beside the ring", type: "String?", defaultValue: "-"),
                .init(property: "segments", description: "Number of cells of the segments variant", type: "Int", defaultValue: "20"),
                .init(property: "showInfo", description: "Shows the percent, or the format result", type: "Bool", defaultValue: "true"),
                .init(property: "showStatusIcon", description: "A check on success and a cross on exception in place of the info", type: "Bool", defaultValue: "true"),
                .init(property: "strokeColor", description: "Bar colour, overriding the status colour", type: "Color?", defaultValue: "-"),
                .init(property: "strokeWidth", description: "Ring thickness; set, the ring reaches the edge of its size", type: "CGFloat?", defaultValue: "-"),
                .init(property: "format", description: "Renders the info text from the clamped percent", type: "((Double) -> String)?", defaultValue: "-"),
            ])
        }
    }

    private func note(_ text: String) -> some View {
        SwiftUI.Text(text)
            .font(.app(size: 12)).foregroundStyle(.textTertiary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
