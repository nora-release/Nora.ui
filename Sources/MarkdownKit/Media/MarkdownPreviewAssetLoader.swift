import Foundation

public actor MarkdownPreviewAssetLoader {
    public nonisolated static let maximumImageBytes = 32 * 1024 * 1024
    private let maximumDataImageBytes: Int
    private let temporaryDirectory: URL
    private let decodeCheckpoint: MarkdownPreviewDataImage.DecodeCheckpoint
    private var directory: URL?
    private var cached: [URL: URL] = [:]
    private var revision: UInt64 = 0

    public init(
        maximumDataImageBytes: Int = MarkdownPreviewAssetLoader.maximumImageBytes,
        temporaryDirectory: URL = FileManager.default.temporaryDirectory,
        decodeCheckpoint: @escaping MarkdownPreviewDataImage.DecodeCheckpoint = {
            await Task.yield()
        }
    ) {
        self.maximumDataImageBytes = max(0, min(Self.maximumImageBytes, maximumDataImageBytes))
        self.temporaryDirectory = temporaryDirectory
        self.decodeCheckpoint = decodeCheckpoint
    }

    deinit {
        if let directory { try? FileManager.default.removeItem(at: directory) }
    }

    public func imageURL(_ url: URL) async throws -> URL {
        try Task.checkCancellation()
        if url.isFileURL { return url }
        guard ["https", "http", "data"].contains(url.scheme?.lowercased() ?? "") else { throw CocoaError(.fileReadUnsupportedScheme) }
        if let file = cached[url] { return file }
        let expected = revision
        let image = try await loadImage(url, revision: expected)
        defer { image.removeDownload() }
        try validateRevision(expected)
        if let file = cached[url] { return file }
        let file = try cacheDirectory()
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(image.filenameExtension)
        var published = false
        defer { if !published { try? FileManager.default.removeItem(at: file) } }
        try image.write(to: file)
        try validateRevision(expected)
        cached[url] = file
        published = true
        return file
    }

    private func loadImage(_ url: URL, revision expected: UInt64) async throws -> LoadedImage {
        if url.scheme?.lowercased() == "data" {
            let checkpoint = decodeCheckpoint
            let image = try await MarkdownPreviewDataImage.decode(
                url.absoluteString,
                maximumBytes: maximumDataImageBytes,
                checkpoint: {
                    try await checkpoint()
                    try await self.validateRevision(expected)
                }
            )
            return .data(image)
        }

        let (download, response) = try await URLSession.shared.download(from: url)
        do {
            try validateRevision(expected)
            if let response = response as? HTTPURLResponse, !(200 ..< 300).contains(response.statusCode) {
                throw CocoaError(.fileReadUnknown)
            }
            let size = try download.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            guard size <= Self.maximumImageBytes else { throw CocoaError(.fileReadTooLarge) }
            return .download(download, filenameExtension: url.pathExtension.isEmpty ? "image" : url.pathExtension)
        } catch {
            try? FileManager.default.removeItem(at: download)
            throw error
        }
    }

    private func validateRevision(_ expected: UInt64) throws {
        try Task.checkCancellation()
        guard revision == expected else { throw CancellationError() }
    }

    private func cacheDirectory() throws -> URL {
        let root = directory ?? temporaryDirectory.appendingPathComponent("nora-file-preview-" + UUID().uuidString, isDirectory: true)
        if directory == nil {
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            directory = root
        }
        return root
    }

    public func invalidate() {
        revision &+= 1
        if let directory { try? FileManager.default.removeItem(at: directory) }
        directory = nil
        cached.removeAll()
    }

    private enum LoadedImage {
        case data(MarkdownPreviewDataImage)
        case download(URL, filenameExtension: String)

        var filenameExtension: String {
            switch self {
            case let .data(image): image.filenameExtension
            case let .download(_, filenameExtension): filenameExtension
            }
        }

        func write(to file: URL) throws {
            switch self {
            case let .data(image): try image.data.write(to: file, options: .atomic)
            case let .download(source, _): try FileManager.default.moveItem(at: source, to: file)
            }
        }

        func removeDownload() {
            if case let .download(source, _) = self {
                try? FileManager.default.removeItem(at: source)
            }
        }
    }
}
