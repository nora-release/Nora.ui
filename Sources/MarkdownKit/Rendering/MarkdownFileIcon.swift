import AppKit
import CodeKit

@MainActor
public enum MarkdownFileIcon {
    private struct ImageKey: Hashable {
        let name: CatppuccinIconName
        let size: CGFloat
    }

    private static var images: [ImageKey: NSImage] = [:]

    /// The icon of the language a code fence names; a plain file's when it names none we know.
    public static func image(language: String?, size: CGFloat = 18) -> NSImage? {
        image(named: CodeLanguage.matching(language)?.icon ?? .iconFile, size: size)
    }

    /// A file's or folder's icon, chosen by its name.
    public static func image(path: String, isDirectory: Bool = false, size: CGFloat = 18) -> NSImage? {
        image(named: isDirectory ? FileTypeIcons.folderIconName(for: path, isExpanded: false) : FileTypeIcons.fileIconName(for: path), size: size)
    }

    private static func image(named name: CatppuccinIconName, size: CGFloat) -> NSImage? {
        guard size.isFinite, size > 0 else { return nil }
        let key = ImageKey(name: name, size: size)
        if let image = images[key] { return image }
        let image = FileTypeIcons.adaptiveImage(named: name, size: size)
        images[key] = image
        return image
    }
}
