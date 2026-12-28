import Foundation
import ImageIO
import UniformTypeIdentifiers

extension MarkdownPreviewAssetLoader {
    public func preparedHTML(_ html: String, baseURL: URL?) async throws -> String {
        let expression = try NSRegularExpression(pattern: #"<img\b[^>]*?\s+src\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+))"#, options: .caseInsensitive)
        let matches = expression.matches(in: html, range: NSRange(html.startIndex..., in: html))
        let result = NSMutableString(string: html)
        let budget = max(0, (240_000 - html.utf8.count) / max(1, matches.count))
        for match in matches.reversed() {
            try Task.checkCancellation()
            guard let index = (1 ... 3).first(where: { match.range(at: $0).location != NSNotFound }),
                  let range = Range(match.range(at: index), in: html) else { continue }
            let source = String(html[range]).replacingOccurrences(of: "&amp;", with: "&")
            if source.hasPrefix("data:") { continue }
            let parent = baseURL ?? URL(fileURLWithPath: "/", isDirectory: true)
            guard let url = URL(string: source, relativeTo: parent)?.absoluteURL else { continue }
            do {
                let local = try await imageURL(url)
                let uri = try imageDataURI(local, maximumLength: budget)
                result.replaceCharacters(in: match.range(at: index), with: index == 3 ? "\"" + uri + "\"" : uri)
            } catch is CancellationError { throw CancellationError() }
            catch { continue }
        }
        return Self.documentHTML(result as String)
    }

    public nonisolated static func documentHTML(_ html: String) -> String {
        if MarkdownHTMLPreviewState.isFullDocument(html) { return html }
        return "<!doctype html><html><body>" + html + "</body></html>"
    }

    private func imageDataURI(_ file: URL, maximumLength: Int) throws -> String {
        var data = try Data(contentsOf: file, options: .mappedIfSafe)
        var mime = UTType(filenameExtension: file.pathExtension)?.preferredMIMEType ?? "image/png"
        if let source = CGImageSourceCreateWithURL(file as CFURL, nil) {
            if let type = CGImageSourceGetType(source), let detected = UTType(type as String)?.preferredMIMEType { mime = detected }
            if data.count * 4 / 3 + 64 > maximumLength {
                guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: 512,
                ] as CFDictionary) else { throw CocoaError(.fileReadCorruptFile) }
                let encoded = NSMutableData()
                guard let destination = CGImageDestinationCreateWithData(encoded, UTType.jpeg.identifier as CFString, 1, nil) else { throw CocoaError(.fileReadCorruptFile) }
                CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.6] as CFDictionary)
                guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileReadCorruptFile) }
                data = encoded as Data
                mime = "image/jpeg"
            }
        }
        guard data.count * 4 / 3 + 64 <= maximumLength else { throw CocoaError(.fileReadTooLarge) }
        return "data:" + mime + ";base64," + data.base64EncodedString()
    }
}
