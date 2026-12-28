import AppKit
import ImageIO
@testable import MarkdownKit
import os
import Testing
import UniformTypeIdentifiers

@Suite("Any image written into a document")
struct MarkdownDataImagePropertyTests {
    private static let formats: [(NSBitmapImageRep.FileType, UTType, [String])] = [
        (.png, .png, ["image/png", "image/x-png"]), (.jpeg, .jpeg, ["image/jpeg", "image/jpg", "image/pjpeg"]), (.gif, .gif, ["image/gif"]), (.tiff, .tiff, ["image/tiff"]), (.bmp, .bmp, ["image/bmp"]),
    ]

    /// An image written into an address, and what is known of it.
    private struct Written {
        let url: URL
        let limit: Int
        /// What the address says its image is, and the bytes it holds, where it holds any.
        let type: UTType
        let bytes: Data?
        /// Whether it must open; one that was damaged on the way may or may not.
        let opens: Bool
    }

    private func image(_ format: NSBitmapImageRep.FileType, _ random: inout Seeded) throws -> Data {
        let (width, height) = (Int.random(in: 1 ... 40, using: &random), Int.random(in: 1 ... 40, using: &random))
        let bitmap = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 3, hasAlpha: false, isPlanar: false,
                                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        let pixels = try #require(bitmap.bitmapData)
        for index in 0 ..< bitmap.bytesPerRow * height { pixels[index] = .random(in: 0 ... 255, using: &random) }
        return try #require(bitmap.representation(using: format, properties: [:]))
    }

    private func mixedCase(_ text: String, _ random: inout Seeded) -> String {
        text.map { random.once(in: 3) ? $0.uppercased() : String($0) }.joined()
    }

    /// Writes bytes out as an address may, escaping what it must and now and then what it need not.
    private func escaped(_ bytes: Data, _ random: inout Seeded) -> String {
        let plain = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~+/=".utf8)
        return bytes.map { byte in
            plain.contains(byte) && !random.once(in: 6) ? String(UnicodeScalar(byte)) : String(format: random.once(in: 2) ? "%%%02X" : "%%%02x", byte)
        }.joined()
    }

    private func written(_ random: inout Seeded) throws -> Written {
        let (format, _, names) = random.pick(Self.formats)
        var bytes = try image(format, &random)
        let (_, type, claimed) = random.once(in: 5) ? random.pick(Self.formats) : (format, Self.formats.first { $0.0 == format }!.1, names)
        let isBase64 = random.once(in: 2)
        var isWhole = claimed == names
        if random.once(in: 4) {
            isWhole = false
            switch Int.random(in: 0 ..< 3, using: &random) {
            case 0: bytes = bytes.prefix(Int.random(in: 0 ..< bytes.count, using: &random))
            case 1: bytes[Int.random(in: 0 ..< bytes.count, using: &random)] ^= UInt8.random(in: 1 ... 255, using: &random)
            default: bytes = Data((0 ..< 40).map { _ in UInt8.random(in: 0 ... 255, using: &random) })
            }
        }
        var payload = Data(isBase64 ? bytes.base64EncodedData() : bytes)
        if isBase64, random.once(in: 6), !payload.isEmpty {
            isWhole = false
            if random.once(in: 2) { payload.removeLast() } else { payload.append(contentsOf: "=".utf8) }
        }
        let parameters = random.pick(["", "", ";name=a.png", ";charset=utf-8;name=b", ";broken"])
        let limit = random.pick([bytes.count, bytes.count, max(0, bytes.count - 1), 1 << 20])
        let address = "data:" + mixedCase(random.pick(claimed), &random) + parameters + (isBase64 ? ";" + mixedCase("base64", &random) : "") + "," + escaped(payload, &random)
        return try Written(url: #require(URL(string: address, encodingInvalidCharacters: false)), limit: limit, type: type,
                           bytes: isBase64 ? Data(base64Encoded: payload) : payload, opens: isWhole && parameters != ";broken" && bytes.count <= limit)
    }

    private func folder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("markdown-data-image-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func files(in folder: URL) -> Set<String> {
        let found = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.isRegularFileKey])?.compactMap { $0 as? URL } ?? []
        return Set(found.filter { (try? $0.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true }.map(\.lastPathComponent))
    }

    /// An image written into its address opens as exactly the bytes and kind it says, within its
    /// limit, or is refused; one that is refused leaves nothing behind.
    @Test("opens as what it says it is, or not at all", arguments: [1, 2, 3, 4] as [UInt64])
    func opensAsItSays(seed: UInt64) async throws {
        var random = Seeded(state: seed)
        let folder = try folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        for index in 0 ..< 120 {
            let written = try written(&random)
            let loader = MarkdownPreviewAssetLoader(maximumDataImageBytes: written.limit, temporaryDirectory: folder)
            let file = try? await loader.imageURL(written.url)
            #expect(!written.opens || file != nil, "seed \(seed), \(index): \(written.type) of \(written.bytes?.count ?? 0) bytes was refused")
            if let file {
                let stored = try Data(contentsOf: file)
                #expect(stored == written.bytes && stored.count <= written.limit, "seed \(seed), \(index)")
                let kind = CGImageSourceCreateWithData(stored as CFData, nil).flatMap(CGImageSourceGetType).flatMap { UTType($0 as String) }
                #expect(kind == written.type && UTType(filenameExtension: file.pathExtension) == kind, "seed \(seed), \(index): \(String(describing: kind)) as \(written.type)")
            }
            #expect(files(in: folder) == Set([file?.lastPathComponent].compactMap(\.self)), "seed \(seed), \(index)")
            await loader.invalidate()
            #expect(files(in: folder).isEmpty, "seed \(seed), \(index)")
        }
    }

    /// Which request a decoding belongs to.
    @TaskLocal private static var request: Int?

    /// Asked for many at once, some twice and some given up, while the document changes under them,
    /// what is on disk is what was asked for since the last change, each image once.
    @Test("keeps what the document shows now, and nothing else", arguments: [11, 12, 13, 14] as [UInt64])
    func keepsWhatIsShown(seed: UInt64) async throws {
        var random = Seeded(state: seed)
        let folder = try folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        for index in 0 ..< 30 {
            let begun = OSAllocatedUnfairLock(initialState: Set<Int>())
            let loader = MarkdownPreviewAssetLoader(temporaryDirectory: folder) {
                if let request = Self.request { begun.withLock { _ = $0.insert(request) } }
                try await Task.sleep(for: .microseconds(.random(in: 0 ... 1500)))
            }
            let images = try (0 ..< 5).map { _ in try written(&random) }
            var asked: [(url: URL, task: Task<URL?, Never>)] = []
            /// The requests under way, or done, when the document last changed.
            var past: Set<Int> = []
            for _ in 0 ..< 14 {
                switch Int.random(in: 0 ..< 8, using: &random) {
                case 0:
                    past = begun.withLock { $0 }
                    await loader.invalidate()
                case 1: asked.randomElement(using: &random)?.task.cancel()
                default:
                    let (url, request) = (random.pick(images).url, asked.count)
                    asked.append((url, Task { await Self.$request.withValue(request) { try? await loader.imageURL(url) } }))
                }
                if random.once(in: 2) { try await Task.sleep(for: .microseconds(.random(in: 0 ... 600, using: &random))) }
            }
            var shown: [URL: String] = [:]
            for (request, entry) in asked.enumerated() {
                guard let file = await entry.task.value, FileManager.default.fileExists(atPath: file.path) else { continue }
                #expect(!past.contains(request), "seed \(seed), \(index): kept, though asked for before the last change")
                #expect(shown[entry.url] == nil || shown[entry.url] == file.lastPathComponent, "seed \(seed), \(index): one image is kept twice")
                shown[entry.url] = file.lastPathComponent
            }
            #expect(files(in: folder) == Set(shown.values), "seed \(seed), \(index)")
            await loader.invalidate()
            #expect(files(in: folder).isEmpty)
        }
    }
}
