import Foundation

/// An image as Markdown writes it, `![title](address "caption")`: brackets may come in pairs in the
/// title, parentheses in the address, and a backslash before a mark takes it for what it is.
struct MarkdownImage: Equatable {
    enum Reading: Equatable {
        case image(MarkdownImage)
        /// Everything to the end of the source could begin an image.
        case unfinished
        case none
    }

    var title: String
    var address: String
    /// What follows it.
    var end: String.Index

    /// Reads the image that starts with the `![` at `start`.
    static func read(_ source: String, at start: String.Index) -> Reading {
        var reader = MarkdownImageReader(rest: source[start...].dropFirst(2))
        do {
            let title = try reader.text(to: "]", nesting: "[")
            guard try reader.next() == "(" else { return .none }
            let address = try reader.address()
            try reader.caption()
            return .image(.init(title: title, address: address, end: reader.rest.startIndex))
        } catch .unfinished {
            return .unfinished
        } catch {
            return .none
        }
    }

    enum Link: Equatable {
        case link(address: String, end: String.Index)
        case unfinished
        case none
    }

    /// Reads the `](address "caption")` at `start`, which ends a link around an image.
    static func readLink(_ source: String, at start: String.Index) -> Link {
        var reader = MarkdownImageReader(rest: source[start...])
        do {
            guard try reader.next() == "]", try reader.next() == "(" else { return .none }
            let address = try reader.address()
            try reader.caption()
            return .link(address: address, end: reader.rest.startIndex)
        } catch .unfinished {
            return .unfinished
        } catch {
            return .none
        }
    }
}

private struct MarkdownImageReader {
    enum Stop: Error { case unfinished, notAnImage }

    var rest: Substring

    mutating func next() throws(Stop) -> Character {
        guard let next = rest.popFirst() else { throw .unfinished }
        return next
    }

    /// The character after a backslash, or both when it is no mark.
    private mutating func escaped() throws(Stop) -> String {
        let next = try next()
        return next.isASCII && (next.isPunctuation || next.isSymbol) ? String(next) : "\\" + String(next)
    }

    /// Text up to its closing mark. It is on one line, or on lines of one paragraph.
    mutating func text(to close: Character, nesting open: Character? = nil, onOneLine: Bool = true) throws(Stop) -> String {
        var text = ""
        var depth = 0
        while true {
            let next = try next()
            if next == "\\" {
                text += try escaped()
                continue
            }
            if next == close {
                if depth == 0 { return text }
                depth -= 1
            } else if next == open {
                depth += 1
            } else if next.isNewline, onOneLine || rest.first?.isNewline == true {
                throw .notAnImage
            }
            text.append(next)
        }
    }

    private mutating func skipSpace() {
        rest = rest.drop(while: \.isWhitespace)
    }

    /// The address, in angle brackets or up to the first space or the parenthesis that ends the image.
    mutating func address() throws(Stop) -> String {
        skipSpace()
        var address = ""
        if rest.first == "<" {
            rest.removeFirst()
            address = try text(to: ">")
        } else {
            var depth = 0
            while let next = rest.first, !next.isWhitespace, next != ")" || depth > 0 {
                rest.removeFirst()
                if next == "\\" {
                    address += try escaped()
                    continue
                }
                depth += next == "(" ? 1 : next == ")" ? -1 : 0
                address.append(next)
            }
            guard !rest.isEmpty else { throw .unfinished }
            guard depth == 0 else { throw .notAnImage }
        }
        guard !address.isEmpty else { throw .notAnImage }
        return address
    }

    /// What comes after the address: a caption in quotes, which is not shown, and the end.
    mutating func caption() throws(Stop) {
        let isSpaced = rest.first?.isWhitespace == true
        skipSpace()
        let mark = try next()
        guard mark != ")" else { return }
        guard isSpaced, let close: Character = ["\"": "\"", "'": "'", "(": ")"][mark] else { throw .notAnImage }
        _ = try text(to: close, onOneLine: false)
        skipSpace()
        guard try next() == ")" else { throw .notAnImage }
    }
}
