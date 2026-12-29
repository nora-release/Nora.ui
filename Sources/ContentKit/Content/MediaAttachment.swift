import Foundation

/// Finds where an attachment's file is, fetching it first when it is not on this device.
public typealias MediaURLProvider = @MainActor (MediaAttachment) async throws -> URL

public struct MediaAttachment: Identifiable, Equatable, Sendable {
    public enum Kind: String, Sendable { case image, audio, video, file }
    public static let directoryMIMEType = "inode/directory"
    public var id: String
    public var name: String
    public var source: String
    public var mimeType: String?
    public var kind: Kind
    public var isInline: Bool
    /// How large the picture is asked to be; its own size without it.
    public var size: MediaSize?
    /// Where the picture leads when it is clicked, rather than to a larger view of itself.
    public var link: String?
    /// Set when this picture is one a drawing tool is making or has just made.
    public var generation: ImageGeneration?

    public var isDirectory: Bool { Self.isDirectoryMIMEType(mimeType) }

    public init(id: String, name: String, source: String, mimeType: String? = nil, kind: Kind? = nil, isInline: Bool = false, isDirectory: Bool = false, size: MediaSize? = nil, link: String? = nil, generation: ImageGeneration? = nil) {
        self.id = id
        self.name = name
        self.source = source
        let directory = isDirectory || Self.isDirectoryMIMEType(mimeType)
        self.mimeType = directory ? Self.directoryMIMEType : mimeType
        self.kind = directory ? .file : kind ?? Self.inferredKind(name: name, mimeType: mimeType)
        self.isInline = isInline
        self.size = size
        self.link = link
        self.generation = generation
    }

    public static func isDirectoryMIMEType(_ mimeType: String?) -> Bool {
        let value = mimeType?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        return value == "directory" || value == directoryMIMEType
    }

    private static func inferredKind(name: String, mimeType: String?) -> Kind {
        let mime = mimeType?.lowercased() ?? ""
        if mime.hasPrefix("image/") { return .image }
        if mime.hasPrefix("audio/") { return .audio }
        if mime.hasPrefix("video/") { return .video }
        switch (name as NSString).pathExtension.lowercased() {
        case "png", "jpg", "jpeg", "gif", "webp", "heic", "tiff", "bmp", "svg": return .image
        case "mp3", "m4a", "wav", "aac", "flac", "ogg", "aiff": return .audio
        case "mp4", "mov", "m4v", "avi", "mkv", "webm": return .video
        default: return .file
        }
    }
}
