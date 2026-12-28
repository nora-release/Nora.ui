import SwiftUI
import ThemeKit
import NoraUI

/// FileTypeIcon, laid out as LobeHub UI documents MaterialFileTypeIcon: the demo with its
/// controls, then the parameters.
struct FileTypeIconExample: View {
    @State private var filename = "xxx.pdf"
    @State private var open = false
    @State private var size: CGFloat = 48
    @State private var type = FileTypeIconType.file

    var body: some View {
        ExamplePage(
            title: "FileTypeIcon",
            summary: "FileTypeIcon displays file and folder icons based on file names, extensions or folder names, drawn with Nora's own file type icons (Catppuccin)."
        ) {
            ExampleBlock(title: "Default", code: FileTypeIconCode.basic(filename: filename, type: type, open: open, size: size)) {
                ExampleTextControl(name: "filename", value: $filename)
                ExampleControl(name: "open", value: $open)
                ExampleControl(name: "size", values: [16, 24, 32, 48, 64, 96], label: { "\(Int($0))" }, value: $size)
                ExampleControl(name: "type", values: FileTypeIconType.allCases, value: $type)
            } content: {
                FileTypeIcon(filename: filename, type: type, open: open, size: size)
                    .frame(maxWidth: .infinity, minHeight: 120)
            }
            FileTypeIconAPIs()
        }
    }
}

/// FileTypeIcon's parameters, as LobeHub UI's documentation lists MaterialFileTypeIcon's.
private struct FileTypeIconAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("A file's icon is chosen by its whole name, then a known suffix, then its extension; a folder's by its name. A name it does not know draws the plain file or folder. Icons follow Catppuccin Mocha in dark appearances and Latte in light ones.")
                .font(.app(size: 12)).foregroundStyle(.textTertiary)
            APITable(rows: [
                .init(property: "filename", description: "The file's or folder's name, or a path; only its last part is read", type: "String", defaultValue: "-"),
                .init(property: "type", description: "Whether it names a file or a folder", type: "FileTypeIconType", defaultValue: ".file"),
                .init(property: "open", description: "Draws a folder open", type: "Bool", defaultValue: "false"),
                .init(property: "size", description: "The icon's width and height", type: "CGFloat", defaultValue: "48"),
            ])
        }
    }
}
