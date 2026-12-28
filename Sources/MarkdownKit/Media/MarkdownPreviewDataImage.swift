import Foundation
import ImageIO
import UniformTypeIdentifiers

public struct MarkdownPreviewDataImage: Sendable {
    public typealias DecodeCheckpoint = @Sendable () async throws -> Void

    let data: Data
    let filenameExtension: String

    static func decode(
        _ source: String,
        maximumBytes: Int,
        checkpoint: @escaping DecodeCheckpoint
    ) async throws -> Self {
        try Task.checkCancellation()
        let maximumHeaderBytes = 4096
        guard source.prefix(5).lowercased() == "data:" else { throw CocoaError(.fileReadUnsupportedScheme) }
        guard let separator = source.utf8.prefix(maximumHeaderBytes + 6).firstIndex(of: 44) else {
            if source.utf8.prefix(maximumHeaderBytes + 7).count > maximumHeaderBytes + 6 {
                throw CocoaError(.fileReadTooLarge)
            }
            throw CocoaError(.fileReadCorruptFile)
        }
        let metadata = source[source.index(source.startIndex, offsetBy: 5) ..< separator]
        let tokens = metadata.split(separator: ";", omittingEmptySubsequences: false)
        guard let mime = tokens.first,
              let declaredType = imageType(for: String(mime)),
              declaredType.conforms(to: .image)
        else { throw CocoaError(.fileReadCorruptFile) }
        var isBase64 = false
        for (index, parameter) in tokens.dropFirst().enumerated() {
            if parameter.lowercased() == "base64" {
                guard !isBase64, index == tokens.count - 2 else { throw CocoaError(.fileReadCorruptFile) }
                isBase64 = true
            } else {
                guard let equals = parameter.firstIndex(of: "="), equals != parameter.startIndex else {
                    throw CocoaError(.fileReadCorruptFile)
                }
            }
        }
        let maximumPayloadBytes = isBase64 ? 4 * ((maximumBytes + 2) / 3) : maximumBytes
        let payload = source[source.index(after: separator)...]
        let encodedCount = payload.utf8.count
        guard encodedCount <= 3 * maximumPayloadBytes else { throw CocoaError(.fileReadTooLarge) }
        try Task.checkCancellation()
        try await checkpoint()
        try Task.checkCancellation()
        let bytes = try await percentDecodedBytes(
            payload,
            maximumBytes: maximumPayloadBytes,
            encodedCount: encodedCount,
            checkpoint: checkpoint
        )
        let data: Data
        if isBase64 {
            guard let decoded = Data(base64Encoded: bytes), !decoded.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
            guard decoded.count <= maximumBytes else { throw CocoaError(.fileReadTooLarge) }
            try Task.checkCancellation()
            guard decoded.base64EncodedData() == bytes else { throw CocoaError(.fileReadCorruptFile) }
            data = decoded
        } else {
            guard !bytes.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
            data = bytes
        }
        try Task.checkCancellation()
        guard let image = CGImageSourceCreateWithData(data as CFData, nil),
              let identifier = CGImageSourceGetType(image),
              let actualType = UTType(identifier as String),
              actualType.conforms(to: .image),
              actualType.conforms(to: declaredType),
              CGImageSourceGetCount(image) > 0,
              CGImageSourceCreateImageAtIndex(image, 0, [kCGImageSourceShouldCache: false] as CFDictionary) != nil,
              let filenameExtension = actualType.preferredFilenameExtension
        else { throw CocoaError(.fileReadCorruptFile) }
        try Task.checkCancellation()
        return Self(data: data, filenameExtension: filenameExtension)
    }

    private static func imageType(for mime: String) -> UTType? {
        switch mime.lowercased() {
        case "image/jpg", "image/pjpeg": .jpeg
        case "image/x-png": .png
        default: UTType(mimeType: mime.lowercased())
        }
    }

    private static func percentDecodedBytes(
        _ payload: Substring,
        maximumBytes: Int,
        encodedCount: Int,
        checkpoint: @escaping DecodeCheckpoint
    ) async throws -> Data {
        var iterator = payload.utf8.makeIterator()
        var result = Data()
        result.reserveCapacity(min(encodedCount, maximumBytes))
        var consumed = 0
        var nextCheckpoint = 64 * 1024
        while let byte = iterator.next() {
            consumed += 1
            let decoded: UInt8
            if byte == 37 {
                guard let first = iterator.next(), let second = iterator.next(),
                      let high = hexadecimal(first), let low = hexadecimal(second)
                else { throw CocoaError(.fileReadCorruptFile) }
                decoded = high << 4 | low
                consumed += 2
            } else {
                decoded = byte
            }
            guard result.count < maximumBytes else { throw CocoaError(.fileReadTooLarge) }
            result.append(decoded)
            if consumed >= nextCheckpoint {
                try Task.checkCancellation()
                try await checkpoint()
                try Task.checkCancellation()
                nextCheckpoint += 64 * 1024
            }
        }
        try Task.checkCancellation()
        return result
    }

    private static func hexadecimal(_ byte: UInt8) -> UInt8? {
        switch byte {
        case 48 ... 57: byte - 48
        case 65 ... 70: byte - 55
        case 97 ... 102: byte - 87
        default: nil
        }
    }
}
