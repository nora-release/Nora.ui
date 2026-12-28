import AppKit

/// Nora's file type icons (Catppuccin): a file's icon chosen by its whole name,
/// then a known suffix, then its extension; a folder's by its name and whether
/// it is open. Icons follow the Catppuccin Mocha palette in dark appearances and
/// Latte in light ones.
@MainActor
public enum FileTypeIcons {
    private struct Key: Hashable {
        let name: CatppuccinIconName
        let isDark: Bool
    }

    private static var images: [Key: NSImage] = [:]
    private static var failed: Set<Key> = []

    /// The icon for the file or folder at `path`, or nil when its artwork cannot be drawn.
    public static func image(forPath path: String, isDirectory: Bool = false, isExpanded: Bool = false, isDark: Bool) -> NSImage? {
        let name = isDirectory ? folderIconName(for: path, isExpanded: isExpanded) : fileIconName(for: path)
        return image(named: name, isDark: isDark)
    }

    /// The icon for the file or folder at `path`, drawn in whichever appearance it is drawn into.
    public static func adaptiveImage(forPath path: String, isDirectory: Bool = false, size: CGFloat) -> NSImage {
        adaptiveImage(named: isDirectory ? folderIconName(for: path, isExpanded: false) : fileIconName(for: path), size: size)
    }

    /// The icon called `name`, drawn in whichever appearance it is drawn into.
    public static func adaptiveImage(named name: CatppuccinIconName, size: CGFloat) -> NSImage {
        // Both appearances are drawn up front, so the handler can run on any thread AppKit draws from.
        let dark = image(named: name, isDark: true)
        let light = image(named: name, isDark: false)
        return NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            let isDark = NSAppearance.currentDrawing().bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            (isDark ? dark : light)?.draw(in: rect)
            return true
        }
    }

    public static func fileIconName(for path: String) -> CatppuccinIconName {
        let fileName = lastPathComponent(path).lowercased()
        if let name = CatppuccinIconFileIndex.files[fileName] { return name }
        for entry in CatppuccinIconFileIndex.extensionSuffixes where fileName == entry.suffix || fileName.hasSuffix(".\(entry.suffix)") {
            return entry.icon
        }
        let pathExtension = (fileName as NSString).pathExtension
        if !pathExtension.isEmpty, let name = CatppuccinIconName(rawValue: pathExtension) { return name }
        return .iconFile
    }

    public static func folderIconName(for path: String, isExpanded: Bool) -> CatppuccinIconName {
        let folderName = lastPathComponent(path).lowercased()
        if let icons = CatppuccinIconFileIndex.folders[folderName] {
            return isExpanded ? icons.open ?? icons.closed : icons.closed
        }
        if isExpanded, let name = CatppuccinIconName(rawValue: "folder_\(folderName)_open") { return name }
        if let name = CatppuccinIconName(rawValue: "folder_\(folderName)") { return name }
        return isExpanded ? .iconFolderOpen : .iconFolder
    }

    private static func image(named name: CatppuccinIconName, isDark: Bool) -> NSImage? {
        let key = Key(name: name, isDark: isDark)
        if let image = images[key] { return image }
        guard !failed.contains(key) else { return nil }
        let xml = isDark ? CatppuccinIconSVG.xml(for: name) : latte(CatppuccinIconSVG.xml(for: name))
        guard let image = NSImage(data: Data(xml.utf8)) else {
            failed.insert(key)
            return nil
        }
        image.isTemplate = false
        images[key] = image
        return image
    }

    private static func lastPathComponent(_ path: String) -> String {
        let name = (path as NSString).lastPathComponent
        return name.isEmpty ? path : name
    }

    /// Mocha's colours swapped for their Latte counterparts, for light appearances.
    private static func latte(_ xml: String) -> String {
        latteColors.reduce(xml) { result, entry in
            result.replacingOccurrences(of: entry.mocha, with: entry.latte, options: [.caseInsensitive])
        }
    }

    private static let latteColors: [(mocha: String, latte: String)] = [
        ("#cdd6f4", "#65739f"),
        ("#bac2de", "#6c6f85"),
        ("#a6adc8", "#7c7f93"),
        ("#9399b2", "#8c8fa1"),
        ("#7f849c", "#9ca0b0"),
        ("#6c7086", "#acb0be"),
        ("#585b70", "#bcc0cc"),
        ("#45475a", "#ccd0da"),
        ("#313244", "#dce0e8"),
        ("#1e1e2e", "#eff1f5"),
        ("#f5e0dc", "#dc8a78"),
        ("#f2cdcd", "#dd7878"),
        ("#b4befe", "#7287fd"),
        ("#89b4fa", "#1e66f5"),
        ("#74c7ec", "#04a5e5"),
        ("#89dceb", "#209fb5"),
        ("#94e2d5", "#179299"),
        ("#a6e3a1", "#40a02b"),
        ("#f9e2af", "#df8e1d"),
        ("#fab387", "#fe640b"),
        ("#eba0ac", "#e64553"),
        ("#f38ba8", "#d20f39"),
        ("#cba6f7", "#8839ef"),
        ("#f5c2e7", "#ea76cb"),
    ]
}
