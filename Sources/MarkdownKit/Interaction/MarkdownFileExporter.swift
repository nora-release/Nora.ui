import AppKit
import UniformTypeIdentifiers

@MainActor
final class MarkdownFileExporter {
    typealias DestinationSelector = @MainActor (String, UTType?, NSWindow?) async -> URL?

    private let destinationSelector: DestinationSelector?
    private let writeData: @MainActor (Data, URL) async throws -> Void
    private var panel: NSSavePanel?
    private var task: Task<Void, Never>?
    private var operationID: UUID?
    var isSaving: Bool { operationID != nil }

    init(destinationSelector: DestinationSelector? = nil,
         writeData: @escaping @MainActor (Data, URL) async throws -> Void = { data, url in
             let write = Task.detached(priority: .utility) {
                 try Task.checkCancellation()
                 try data.write(to: url, options: .atomic)
             }
             try await withTaskCancellationHandler {
                 try await write.value
             } onCancel: {
                 write.cancel()
             }
         }) {
        self.destinationSelector = destinationSelector
        self.writeData = writeData
    }

    func save(data: Data, filename: String, contentType: UTType? = nil, window: NSWindow? = nil,
              onError: ((Error) -> Void)? = nil) {
        save(filename: filename, contentType: contentType, window: window, provideData: { data }, onError: onError)
    }

    func save(filename: String, contentType: UTType? = nil, window: NSWindow? = nil,
              provideData: @escaping @MainActor () async throws -> Data, onError: ((Error) -> Void)? = nil) {
        guard !isSaving else { return }
        let id = UUID()
        operationID = id
        task = Task { [weak self] in
            guard !Task.isCancelled, self?.operationID == id else { return }
            guard let url = await self?.selectDestination(filename: filename, contentType: contentType, window: window) else {
                self?.finish(id: id)
                return
            }
            do {
                try Task.checkCancellation()
                let data = try await provideData()
                try Task.checkCancellation()
                guard let self, operationID == id else { return }
                try await writeData(data, url)
            } catch {
                if !Task.isCancelled, self?.operationID == id { onError?(error) }
            }
            self?.finish(id: id)
        }
    }

    func cancel() {
        operationID = nil
        task?.cancel()
        task = nil
        let currentPanel = panel
        panel = nil
        currentPanel?.cancel(nil)
    }

    private func finish(id: UUID) {
        guard operationID == id else { return }
        operationID = nil
        task = nil
    }

    private func selectDestination(filename: String, contentType: UTType?, window: NSWindow?) async -> URL? {
        if let destinationSelector { return await destinationSelector(filename, contentType, window) }
        return await withCheckedContinuation { continuation in
            let panel = NSSavePanel()
            let name = (filename as NSString).lastPathComponent
            panel.nameFieldStringValue = name.isEmpty ? "file" : name
            panel.canCreateDirectories = true
            panel.allowsOtherFileTypes = true
            if let contentType { panel.allowedContentTypes = [contentType] }
            self.panel = panel
            let complete: @MainActor @Sendable (NSApplication.ModalResponse) -> Void = { [weak self, weak panel] response in
                MainActor.assumeIsolated {
                    if self?.panel === panel { self?.panel = nil }
                    continuation.resume(returning: response == .OK ? panel?.url : nil)
                }
            }
            if let window { panel.beginSheetModal(for: window, completionHandler: complete) }
            else { panel.begin(completionHandler: complete) }
        }
    }
}
