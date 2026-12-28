import SwiftUI

#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

extension Image {
    /// An icone as a template image `size` points square, tinted by the foreground style around
    /// it the way an SF Symbol is. Use it where only an image shows, such as a `Label`'s icon in
    /// a menu, a toolbar or a button with a title.
    public init(icone: Icone, size: CGFloat = 16) {
        #if canImport(AppKit)
        self.init(nsImage: NSImage.iconeTemplate(icone, size: size))
        #elseif canImport(UIKit)
        self.init(uiImage: UIImage.icone(icone, size: size))
        #endif
    }
}

extension Label where Title == Text, Icon == Image {
    /// A label whose icon is an icone, as `Label(_:systemImage:)` is for an SF Symbol.
    public init(_ title: some StringProtocol, icone: Icone, size: CGFloat = 16) {
        self.init {
            Text(title)
        } icon: {
            Image(icone: icone, size: size)
        }
    }
}

extension Button where Label == SwiftUI.Label<Text, Image> {
    /// A button titled `title` with an icone, as `Button(_:systemImage:action:)` is for an SF
    /// Symbol.
    public init(_ title: some StringProtocol, icone: Icone, size: CGFloat = 16, action: @escaping @MainActor () -> Void) {
        self.init(action: action) {
            SwiftUI.Label(title, icone: icone, size: size)
        }
    }

    /// A button titled `title` with an icone and a role, as `Button(_:systemImage:role:action:)`
    /// is for an SF Symbol.
    public init(
        _ title: some StringProtocol,
        icone: Icone,
        size: CGFloat = 16,
        role: ButtonRole?,
        action: @escaping @MainActor () -> Void
    ) {
        self.init(role: role, action: action) {
            SwiftUI.Label(title, icone: icone, size: size)
        }
    }
}

extension Image {
    /// The icone for an SF Symbol name passed around as a string (see `Icone(symbolName:)`), or an
    /// empty image when Nora has none.
    public init(symbolName: String, size: CGFloat = 16) {
        if let icone = Icone(symbolName: symbolName) {
            self.init(icone: icone, size: size)
            return
        }
        #if canImport(AppKit)
        self.init(nsImage: NSImage(size: NSSize(width: size, height: size)))
        #elseif canImport(UIKit)
        self.init(uiImage: UIImage())
        #endif
    }
}

extension Label where Title == Text, Icon == Image {
    /// A label whose icon is the icone for an SF Symbol name passed around as a string.
    public init(_ title: some StringProtocol, symbolName: String, size: CGFloat = 16) {
        self.init {
            Text(title)
        } icon: {
            Image(symbolName: symbolName, size: size)
        }
    }
}
