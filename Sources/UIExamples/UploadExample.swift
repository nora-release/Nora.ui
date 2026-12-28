import SwiftUI
import ThemeKit
import NoraUI

/// Upload, laid out as LobeHub UI documents it: the basic demo, then the parameters and how the
/// callbacks work. The web demo logs the picked names; here they show under it.
struct UploadExample: View {
    @State private var names: [String] = []

    var body: some View {
        ExamplePage(title: "Upload", summary: "A file picker trigger and a drag-and-drop area, with type and count filtering.") {
            ExampleBlock(title: "Basic", code: UploadCode.basic) {
                VStack(alignment: .leading, spacing: 16) {
                    Upload(multiple: true, onFiles: { names = $0.map(\.lastPathComponent) }) { open in
                        NoraUI.Button("Upload file", action: open)
                    }
                    UploadDragger(
                        title: "Click or drag file to this area to upload",
                        description: "Support for a single upload",
                        accept: [.image],
                        onFiles: { names = $0.map(\.lastPathComponent) }
                    )
                    ExampleCode("onFiles: \(names.isEmpty ? "-" : names.joined(separator: ", "))")
                }
            }
            UploadAPIs()
        }
    }
}

private struct UploadAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            heading("Upload")
            APITable(rows: [
                .init(property: "accept", description: "The types it takes, such as .image or .pdf; any when empty", type: "[UTType]", defaultValue: "[]"),
                .init(property: "multiple", description: "Lets more than one file be picked", type: "Bool", defaultValue: "false"),
                .init(property: "directory", description: "Picks a folder and hands over the files in it", type: "Bool", defaultValue: "false"),
                .init(property: "maxCount", description: "The most files taken at once", type: "Int?", defaultValue: "-"),
                .init(property: "disabled", description: "Greys it out and stops it", type: "Bool", defaultValue: "false"),
                .init(property: "beforeUpload", description: "Asked of each file, with all that were picked; false, or an error, drops it", type: "(URL, [URL]) async throws -> Bool", defaultValue: "-"),
                .init(property: "onChange", description: "Called for each accepted file, with all those accepted", type: "(UploadChange) -> Void", defaultValue: "-"),
                .init(property: "onFiles", description: "Called once with the accepted files", type: "([URL]) -> Void", defaultValue: "-"),
                .init(property: "content", description: "What opens the dialog, given the action that does", type: "(@escaping () -> Void) -> some View", defaultValue: "-"),
            ])
            heading("UploadDragger")
            note("Takes all of the above, and content that needs no action: a click anywhere opens the dialog.")
            APITable(rows: [
                .init(property: "title", description: "What the area says", type: "String", defaultValue: "\"Click or drag file…\""),
                .init(property: "description", description: "A line under the title", type: "String?", defaultValue: "-"),
                .init(property: "openFileDialogOnClick", description: "Opens the file dialog when clicked; false leaves dropping", type: "Bool", defaultValue: "true"),
            ])
            heading("What it does not do")
            note("Upload has no file list, sends nothing and shows no progress: it opens the file dialog, takes dropped files, filters them, then hands you the accepted files.")
            note("beforeUpload runs first, then maxCount applies. onFiles fires once with the accepted files, then onChange once for each; neither fires when none is left. Without multiple only the first file is taken, dropped ones too.")
        }
    }

    private func heading(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }

    private func note(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 12)).foregroundStyle(.textTertiary).fixedSize(horizontal: false, vertical: true)
    }
}
