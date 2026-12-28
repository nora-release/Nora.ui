import Foundation
import Icones
import os
import SwiftUI

/// One shape of a Hugeicon on its 24-unit grid: stroked, filled, or both.
public struct HugeiconLayer: Sendable, Equatable {
    /// SVG path data.
    public let data: String
    /// The stroke's width on the grid; 0 for a shape that is only filled.
    public let strokeWidth: CGFloat
    public let filled: Bool
    public let evenOdd: Bool
    public let opacity: Double
    public let dash: [CGFloat]

    /// This shape drawn in `rect`, the grid scaled to fit it.
    public func path(in rect: CGRect) -> Path {
        let scale = min(rect.width, rect.height) / 24
        return HugeiconPaths.grid(data).applying(CGAffineTransform(
            a: scale, b: 0, c: 0, d: scale, tx: rect.midX - 12 * scale, ty: rect.midY - 12 * scale
        ))
    }
}

/// Each shape as read from its path data, kept on the 24-unit grid: an icon is drawn again
/// whenever its view is, and reading the data takes far longer than drawing it.
private enum HugeiconPaths {
    private static let read = OSAllocatedUnfairLock(initialState: [String: Path]())

    static func grid(_ data: String) -> Path {
        read.withLock { paths in
            if let path = paths[data] { return path }
            let path = Path(svgPathData: data, in: CGRect(x: 0, y: 0, width: 24, height: 24))
            paths[data] = path
            return path
        }
    }
}

extension Hugeicon {
    /// The stroke most Hugeicons are drawn with, on their 24-unit grid.
    public static let strokeWidth: CGFloat = 1.5

    /// The shapes that draw this icon, first to last.
    public var layers: [HugeiconLayer] {
        HugeiconLibrary.layers(of: rawValue)
    }
}

/// The collection's path data, each icon read from its resource the first time it is drawn: the
/// resource has an icon to a line, `"name":[shape, …],`, in the order of their names.
enum HugeiconLibrary {
    private static let file: Data = Bundle.module.url(forResource: "hugeicons", withExtension: "json")
        .flatMap { try? Data(contentsOf: $0, options: .mappedIfSafe) } ?? Data()
    private static let read = OSAllocatedUnfairLock(initialState: [String: [HugeiconLayer]]())

    /// Every icon's name, in the order the resource has them.
    static let names: [String] = file.split(separator: UInt8(ascii: "\n")).compactMap { line in
        guard line.first == UInt8(ascii: "\"") else { return nil }
        return String(bytes: line.dropFirst().prefix { $0 != UInt8(ascii: "\"") }, encoding: .utf8)
    }

    static func has(_ name: String) -> Bool {
        file.withUnsafeBytes { line(for: Array(name.utf8), in: $0) } != nil
    }

    static func layers(of name: String) -> [HugeiconLayer] {
        read.withLock { icons in
            if let layers = icons[name] { return layers }
            let layers = load(name)
            icons[name] = layers
            return layers
        }
    }

    private static func load(_ name: String) -> [HugeiconLayer] {
        guard let json = file.withUnsafeBytes({ line(for: Array(name.utf8), in: $0) }),
              let shapes = try? JSONSerialization.jsonObject(with: json) as? [[Any]]
        else { return [] }
        return shapes.compactMap(layer)
    }

    /// The shapes on the line of the icon called `name`, found by halving the lines left.
    private static func line(for name: [UInt8], in file: UnsafeRawBufferPointer) -> Data? {
        let newline = UInt8(ascii: "\n"), quote = UInt8(ascii: "\"")
        var low = 0
        var high = file.count
        while low < high {
            let middle = (low + high) / 2
            let start = file[low ..< middle].lastIndex(of: newline).map { $0 + 1 } ?? low
            let end = file[middle ..< high].firstIndex(of: newline) ?? high
            guard end > start, file[start] == quote else {
                // The braces around the icons, on lines of their own.
                if start == 0 { low = end + 1 } else { high = start }
                continue
            }
            let nameStart = start + 1
            guard let nameEnd = file[nameStart ..< end].firstIndex(of: quote) else { return nil }
            let found = file[nameStart ..< nameEnd]
            if found.elementsEqual(name) {
                let last = file[end - 1] == UInt8(ascii: ",") ? end - 1 : end
                return Data(file[nameEnd + 2 ..< last])
            }
            if found.lexicographicallyPrecedes(name) { low = end + 1 } else { high = start }
        }
        return nil
    }

    /// `[d, strokeWidth]`, with `{fill, evenOdd, opacity, dash}` third when any is set.
    private static func layer(_ entry: [Any]) -> HugeiconLayer? {
        guard let data = entry.first as? String, let stroke = (entry.dropFirst().first as? NSNumber)?.doubleValue else {
            return nil
        }
        let extra = entry.count > 2 ? entry[2] as? [String: Any] ?? [:] : [:]
        return HugeiconLayer(
            data: data,
            strokeWidth: stroke,
            filled: stroke == 0 || extra["fill"] != nil,
            evenOdd: extra["evenOdd"] != nil,
            opacity: (extra["opacity"] as? NSNumber)?.doubleValue ?? 1,
            dash: (extra["dash"] as? [NSNumber])?.map { CGFloat($0.doubleValue) } ?? []
        )
    }
}
