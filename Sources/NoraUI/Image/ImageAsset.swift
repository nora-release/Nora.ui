import AppKit
import ImageIO
import UniformTypeIdentifiers

/// Where a picture comes from: a web address, a file's path or a data URI, or one already in hand.
public enum ImageSource: Hashable, Sendable, ExpressibleByStringLiteral {
    case address(String)
    case image(NSImage)
    /// One whose bytes you get yourself, such as from your own store.
    case provided(ImageProvider)

    public init(stringLiteral value: String) {
        self = .address(value)
    }

    public init(_ url: URL) {
        self = .address(url.isFileURL ? url.path : url.absoluteString)
    }
}

/// Gets a picture's bytes when they are asked for. Two with the same `id` are the same picture.
public struct ImageProvider: Hashable, Sendable {
    public let id: String
    /// What it is saved as.
    public let name: String
    let data: @Sendable () async throws -> Data

    public init(id: String, name: String, data: @escaping @Sendable () async throws -> Data) {
        self.id = id
        self.name = name
        self.data = data
    }

    public static func == (one: Self, other: Self) -> Bool { one.id == other.id }
    public func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

/// A picture as it was read: its bytes, and how large it is in its own pixels.
public final class ImageAsset: Sendable {
    /// The file as it came; none for a picture handed over as an `NSImage`.
    public let data: Data?
    /// Its width and height, turned the way the camera held it.
    public let pixelSize: CGSize
    public let type: UTType?
    let isAnimated: Bool

    /// Set for what ImageIO does not read, such as SVG, and for a picture already in hand.
    private let image: NSImage?
    /// `NSCache` keeps itself in order between threads.
    nonisolated(unsafe) private let pictures = NSCache<NSNumber, CGImage>()

    init(image: NSImage, data: Data? = nil, type: UTType? = nil) {
        // One drawn by code is drawn here, on the thread that made it: the code may run on no other.
        let image = image.representations.contains { $0 is NSCustomImageRep } ? Self.flattened(image) : image
        self.image = image
        self.data = data
        self.type = type
        pixelSize = image.representations.compactMap(Self.pixels).max { $0.width < $1.width } ?? image.size
        isAnimated = false
    }

    /// A representation's size in its own pixels; none for one that is drawn. An `NSImage` made from a
    /// `CGImage` counts its points at the screen's scale instead, so there the `CGImage` is asked.
    private static func pixels(_ representation: NSImageRep) -> CGSize? {
        guard representation.pixelsWide > 0, representation.pixelsHigh > 0 else { return nil }
        if !(representation is NSBitmapImageRep), let picture = representation.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            return CGSize(width: picture.width, height: picture.height)
        }
        return CGSize(width: representation.pixelsWide, height: representation.pixelsHigh)
    }

    private static func flattened(_ image: NSImage) -> NSImage {
        image.cgImage(forProposedRect: nil, context: nil, hints: nil).map { NSImage(cgImage: $0, size: image.size) } ?? image
    }

    init?(data: Data) {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil), CGImageSourceGetCount(source) > 0,
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? CGFloat,
              let height = properties[kCGImagePropertyPixelHeight] as? CGFloat, width > 0, height > 0
        else { return nil }
        let turned = (properties[kCGImagePropertyOrientation] as? Int ?? 1) >= 5
        image = nil
        self.data = data
        pixelSize = turned ? CGSize(width: height, height: width) : CGSize(width: width, height: height)
        type = CGImageSourceGetType(source).flatMap { UTType($0 as String) }
        let moves: [UTType] = [.gif, .png, .webP]
        isAnimated = CGImageSourceGetCount(source) > 1 && type.map(moves.contains) == true
    }

    /// The picture, no larger than `side` along its longer edge; whole without one.
    func picture(upTo side: CGFloat? = nil) -> CGImage? {
        let longest = max(pixelSize.width, pixelSize.height)
        let wanted = side.map { min(longest, $0.rounded(.up)) } ?? longest
        let key = NSNumber(value: Int(wanted))
        if let picture = pictures.object(forKey: key) { return picture }
        guard let picture = draw(upTo: wanted) else { return nil }
        pictures.setObject(picture, forKey: key)
        return picture
    }

    private func draw(upTo side: CGFloat) -> CGImage? {
        if let image {
            let scale = side / max(image.size.width, image.size.height, 1)
            var rect = CGRect(x: 0, y: 0, width: image.size.width * scale, height: image.size.height * scale)
            return image.cgImage(forProposedRect: &rect, context: nil, hints: nil)
        }
        guard let data, let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        // Turned upright and unpacked here, so the first time it is drawn costs the window nothing.
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: side,
        ] as CFDictionary)
    }

    /// Each picture of a moving one, with how long it stays.
    func frames(upTo side: CGFloat) -> [(picture: CGImage, seconds: Double)] {
        guard isAnimated, let data, let source = CGImageSourceCreateWithData(data as CFData, nil) else { return [] }
        return (0 ..< CGImageSourceGetCount(source)).compactMap { index in
            let options = [
                kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: side,
            ] as CFDictionary
            guard let picture = CGImageSourceCreateThumbnailAtIndex(source, index, options) else { return nil }
            return (picture, Self.delay(source, index))
        }
    }

    private static func delay(_ source: CGImageSource, _ index: Int) -> Double {
        let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
        let kinds: [(CFString, CFString)] = [
            (kCGImagePropertyGIFDictionary, kCGImagePropertyGIFUnclampedDelayTime),
            (kCGImagePropertyPNGDictionary, kCGImagePropertyAPNGUnclampedDelayTime),
            (kCGImagePropertyWebPDictionary, kCGImagePropertyWebPUnclampedDelayTime),
        ]
        let seconds = kinds.lazy.compactMap { (properties?[$0.0] as? [CFString: Any])?[$0.1] as? Double }.first ?? 0
        // As browsers do: a picture that asks for next to no time gets a tenth of a second.
        return seconds > 0.01 ? seconds : 0.1
    }

    /// The picture as a PNG, for the clipboard.
    func png() -> Data? {
        if type == .png, !isAnimated, let data { return data }
        return picture().flatMap { NSBitmapImageRep(cgImage: $0).representation(using: .png, properties: [:]) }
    }
}

/// Reads pictures off the main thread and keeps those read last, so one shown again is there at once.
public enum ImageLoader {
    struct Unreadable: LocalizedError {
        var errorDescription: String? { "The image could not be read." }
    }

    nonisolated(unsafe) private static let kept: NSCache<NSString, ImageAsset> = {
        let cache = NSCache<NSString, ImageAsset>()
        cache.countLimit = 200
        cache.totalCostLimit = 128 * 1024 * 1024
        return cache
    }()

    /// The picture, when it is at hand already.
    static func cached(_ source: ImageSource) -> ImageAsset? {
        switch source {
        case let .image(image): ImageAsset(image: image)
        case let .address(address): kept.object(forKey: address as NSString)
        case .provided: nil
        }
    }

    public static func load(_ source: ImageSource) async throws -> ImageAsset {
        if case let .image(image) = source { return await MainActor.run { ImageAsset(image: image) } }
        if let asset = cached(source) { return asset }
        let asset = try await Task.detached(priority: .userInitiated) {
            let data = switch source {
            case let .address(address): try await read(address)
            case let .provided(provider): try await provider.data()
            case .image: throw Unreadable()
            }
            if let asset = ImageAsset(data: data) { return asset }
            guard let image = NSImage(data: data), image.size.width > 0, image.size.height > 0 else { throw Unreadable() }
            return ImageAsset(image: image, data: data, type: .svg)
        }.value
        // A file can be written over while the app is open; only what cannot change is kept.
        if case let .address(address) = source, !address.hasPrefix("/"), !address.hasPrefix("file:") {
            kept.setObject(asset, forKey: address as NSString, cost: asset.data?.count ?? 0)
        }
        return asset
    }

    private static func read(_ address: String) async throws -> Data {
        if address.hasPrefix("data:") {
            guard let comma = address.firstIndex(of: ",") else { throw Unreadable() }
            let body = String(address[address.index(after: comma)...])
            if address[..<comma].hasSuffix(";base64") {
                guard let data = Data(base64Encoded: body, options: .ignoreUnknownCharacters) else { throw Unreadable() }
                return data
            }
            guard let text = body.removingPercentEncoding else { throw Unreadable() }
            return Data(text.utf8)
        }
        if address.hasPrefix("/") { return try Data(contentsOf: URL(filePath: address)) }
        guard let url = URL(string: address), url.scheme != nil else { throw Unreadable() }
        if url.isFileURL { return try Data(contentsOf: url) }
        let (data, response) = try await URLSession.shared.data(from: url)
        if let status = (response as? HTTPURLResponse)?.statusCode, !(200 ..< 300).contains(status) { throw Unreadable() }
        return data
    }
}
