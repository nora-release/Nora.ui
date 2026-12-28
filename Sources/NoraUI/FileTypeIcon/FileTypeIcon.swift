import CodeKit
import SwiftUI

// After LobeHub UI's MaterialFileTypeIcon (MIT, see LICENSE): a file's or a
// folder's icon chosen by its name, with its props, drawn with Nora's own file type icons
// (Catppuccin) rather than Material's.

/// Whether a FileTypeIcon names a file or a folder.
public enum FileTypeIconType: String, CaseIterable, Sendable {
    case file
    case folder
}

/// A file's or a folder's type icon, chosen by its whole name, then a known suffix, then its
/// extension; a name it does not know draws the plain file or folder.
public struct FileTypeIcon: View {
    @Environment(\.colorScheme) private var colorScheme

    let filename: String
    let type: FileTypeIconType
    let open: Bool
    let size: CGFloat

    /// - Parameters:
    ///   - filename: The file's or folder's name, or a path; only its last part is read.
    ///   - type: Whether it is a file or a folder.
    ///   - open: Whether a folder is drawn open.
    ///   - size: The icon's width and height.
    public init(filename: String, type: FileTypeIconType = .file, open: Bool = false, size: CGFloat = 48) {
        self.filename = filename
        self.type = type
        self.open = open
        self.size = size
    }

    public var body: some View {
        image
            .frame(width: size, height: size)
            .accessibilityLabel(filename)
    }

    @ViewBuilder private var image: some View {
        if let image = FileTypeIcons.image(forPath: filename, isDirectory: type == .folder, isExpanded: open, isDark: colorScheme == .dark) {
            SwiftUI.Image(nsImage: image)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
        }
    }
}
