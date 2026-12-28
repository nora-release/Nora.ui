import AppKit
import Foundation
import UniformTypeIdentifiers

/// One accepted file, and all those accepted with it.
public struct UploadChange: Sendable {
    public var file: URL
    public var fileList: [URL]
}

/// Which files an upload takes, and whom it tells: shared by the button and the drop area.
@MainActor
struct UploadIntake {
    var accept: [UTType]
    var multiple: Bool
    var directory: Bool
    var maxCount: Int?
    var beforeUpload: (@MainActor (URL, [URL]) async throws -> Bool)?
    var onFiles: (([URL]) -> Void)?
    var onChange: ((UploadChange) -> Void)?
    /// Told as the file dialog opens and goes, for the card the upload is in to stay up.
    var whileChoosing: @MainActor (Bool) -> Void = { _ in }

    /// Opens the system's file dialog as a sheet on the window in front, or on its own without one.
    func choose() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = !directory
        panel.canChooseDirectories = directory
        panel.allowsMultipleSelection = multiple && !directory
        if !directory { panel.allowedContentTypes = accept }
        let finish: (NSApplication.ModalResponse) -> Void = { response in
            whileChoosing(false)
            guard response == .OK else { return }
            take(panel.urls)
        }
        whileChoosing(true)
        // A modal or a drawer is a window of its own on the one it covers, which outlives it.
        var window = NSApp.keyWindow
        while let parent = window?.parent { window = parent }
        if let window, window.attachedSheet == nil {
            panel.beginSheetModal(for: window, completionHandler: finish)
        } else {
            panel.begin(completionHandler: finish)
        }
    }

    func take(_ urls: [URL]) {
        Task { await accepted(from: urls) }
    }

    /// Filters by type, then asks `beforeUpload` of each file in turn, then keeps as many as may be
    /// taken, and tells of them once if any are left.
    func accepted(from urls: [URL]) async {
        let (accept, directory) = (accept, directory)
        // A folder can hold a great many files.
        let files = await Task.detached { UploadFiles.files(in: urls, accept: accept, directory: directory) }.value
        var kept: [URL] = []
        for file in files {
            if let beforeUpload, await (try? beforeUpload(file, files)) != true { continue }
            kept.append(file)
        }
        kept = Array(kept.prefix(UploadFiles.limit(multiple: multiple || directory, maxCount: maxCount)))
        guard !kept.isEmpty else { return }
        onFiles?(kept)
        for file in kept { onChange?(UploadChange(file: file, fileList: kept)) }
    }
}

enum UploadFiles {
    /// The files a drop carries, in the order it carries them.
    @MainActor
    static func urls(from providers: [NSItemProvider]) async -> [URL] {
        var urls: [URL] = []
        for provider in providers {
            let url: URL? = await withCheckedContinuation { done in
                _ = provider.loadObject(ofClass: URL.self) { url, _ in done.resume(returning: url) }
            }
            if let url { urls.append(url) }
        }
        return urls
    }

    /// The files among what was chosen or dropped whose type is accepted. Folders are read through
    /// when they are asked for, else left out; a package such as an app counts as one file.
    static func files(in urls: [URL], accept: [UTType], directory: Bool) -> [URL] {
        urls.filter(\.isFileURL).flatMap { url -> [URL] in
            guard isFolder(url) else { return [url] }
            guard directory else { return [] }
            let found = FileManager.default.enumerator(
                at: url, includingPropertiesForKeys: [.isDirectoryKey, .isPackageKey, .contentTypeKey],
                options: .skipsPackageDescendants
            )
            return (found?.compactMap { $0 as? URL } ?? []).filter { !isFolder($0) }.sorted { $0.path < $1.path }
        }
        .filter { accepts($0, accept: accept) }
    }

    static func accepts(_ url: URL, accept: [UTType]) -> Bool {
        guard !accept.isEmpty else { return true }
        let type = (try? url.resourceValues(forKeys: [.contentTypeKey]).contentType)
            ?? UTType(filenameExtension: url.pathExtension)
        guard let type else { return false }
        return accept.contains { type.conforms(to: $0) }
    }

    static func limit(multiple: Bool, maxCount: Int?) -> Int {
        guard multiple else { return 1 }
        // As on the web, no most is none or 0.
        return maxCount.flatMap { $0 > 0 ? $0 : nil } ?? .max
    }

    private static func isFolder(_ url: URL) -> Bool {
        let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
        return values?.isDirectory == true && values?.isPackage != true
    }
}
