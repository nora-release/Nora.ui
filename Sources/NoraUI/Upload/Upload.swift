import SwiftUI
import UniformTypeIdentifiers

// After LobeHub UI's Upload (MIT, see LICENSE). It sends nothing anywhere and
// keeps no list: it picks files, filters them, and hands them over.

/// Whatever opens the file dialog, usually a button: the content is given the action that opens it.
///
///     Upload(multiple: true, onFiles: add) { open in
///         Button("Upload file", action: open)
///     }
public struct Upload<Content: View>: View {
    private let intake: UploadIntake
    private let disabled: Bool
    private let content: (@escaping () -> Void) -> Content

    /// - Parameters:
    ///   - accept: The types it takes, such as `.image` or `.pdf`; any when empty.
    ///   - multiple: Lets more than one file be picked.
    ///   - directory: Picks a folder and hands over the files in it.
    ///   - maxCount: The most files taken at once, after `beforeUpload` has had its say.
    ///   - disabled: Greys the content out and stops it.
    ///   - beforeUpload: Asked of each file, with all that were picked; false, or an error, drops it.
    ///   - onChange: Called for each accepted file.
    ///   - onFiles: Called once with the accepted files.
    ///   - content: What opens the dialog, given the action that does.
    public init(
        accept: [UTType] = [],
        multiple: Bool = false,
        directory: Bool = false,
        maxCount: Int? = nil,
        disabled: Bool = false,
        beforeUpload: (@MainActor (URL, [URL]) async throws -> Bool)? = nil,
        onChange: ((UploadChange) -> Void)? = nil,
        onFiles: (([URL]) -> Void)? = nil,
        @ViewBuilder content: @escaping (@escaping () -> Void) -> Content
    ) {
        intake = UploadIntake(
            accept: accept, multiple: multiple, directory: directory, maxCount: maxCount,
            beforeUpload: beforeUpload, onFiles: onFiles, onChange: onChange
        )
        self.disabled = disabled
        self.content = content
    }

    public var body: some View {
        content(intake.choose)
            .disabled(disabled)
            .opacity(disabled ? 0.5 : 1)
    }
}
