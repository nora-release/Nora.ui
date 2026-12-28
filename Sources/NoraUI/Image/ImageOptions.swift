import SwiftUI

public enum ImageVariant: String, CaseIterable, Sendable {
    /// No fill or border of its own.
    case borderless
    /// A faint fill in a hairline border, which shows through a clear picture.
    case filled
    /// A hairline border on the container background.
    case outlined
}

/// How a picture sits in a box of another shape.
public enum ImageObjectFit: String, CaseIterable, Sendable {
    /// Fills the box; what does not fit is cut off.
    case cover
    /// Shows whole, with room left over.
    case contain
}

/// The scale the viewer opens a picture at.
public enum ImageDefaultZoom: String, CaseIterable, Sendable {
    /// At 100% when that is not much larger than the window and shows more than fitting does, as
    /// for a screenshot; else fitted.
    case auto
    /// At 100%.
    case actual
    /// All of it in the window.
    case fit
}

/// How the viewer shows a picture, and what it offers. What is left nil is the group's, else the usual.
public struct ImagePreviewOptions {
    /// A larger picture, which takes the thumbnail's place once it has loaded.
    public var src: ImageSource?
    public var defaultZoom: ImageDefaultZoom?
    /// How many times the fitted size a picture may be and still open at 100% under `.auto`.
    public var autoZoomThreshold: CGFloat?
    /// The most it can be zoomed, against the fitted size.
    public var maxScale: CGFloat?
    /// Gets the picture's bytes for copying and downloading, such as from an address that is signed.
    public var fetchImage: ((ImageSource) async throws -> Data)?
    /// Takes the place of saving the picture to a file.
    public var onDownload: ((ImageSource) async throws -> Void)?
    public var onOpenChange: ((Bool) -> Void)?
    /// Controls of your own at the end of the viewer's toolbar.
    public var toolbarAddon: AnyView?

    public init(
        src: ImageSource? = nil,
        defaultZoom: ImageDefaultZoom? = nil,
        autoZoomThreshold: CGFloat? = nil,
        maxScale: CGFloat? = nil,
        fetchImage: ((ImageSource) async throws -> Data)? = nil,
        onDownload: ((ImageSource) async throws -> Void)? = nil,
        onOpenChange: ((Bool) -> Void)? = nil,
        toolbarAddon: AnyView? = nil
    ) {
        self.src = src
        self.defaultZoom = defaultZoom
        self.autoZoomThreshold = autoZoomThreshold
        self.maxScale = maxScale
        self.fetchImage = fetchImage
        self.onDownload = onDownload
        self.onOpenChange = onOpenChange
        self.toolbarAddon = toolbarAddon
    }

    /// These, with the group's where these say nothing.
    func over(_ group: Self?) -> Self {
        guard let group else { return self }
        return Self(
            src: src ?? group.src, defaultZoom: defaultZoom ?? group.defaultZoom,
            autoZoomThreshold: autoZoomThreshold ?? group.autoZoomThreshold, maxScale: maxScale ?? group.maxScale,
            fetchImage: fetchImage ?? group.fetchImage, onDownload: onDownload ?? group.onDownload,
            onOpenChange: onOpenChange ?? group.onOpenChange, toolbarAddon: toolbarAddon ?? group.toolbarAddon
        )
    }
}

/// Whether a click opens the picture in the viewer, and how it shows there.
public enum ImagePreviewSetting: ExpressibleByBooleanLiteral {
    case off
    case on(ImagePreviewOptions = ImagePreviewOptions())

    public init(booleanLiteral value: Bool) {
        self = value ? .on() : .off
    }

    /// An image's own setting wins over its group's, one way or the other; its options are laid
    /// over the group's. Nil when it does not open.
    static func resolve(group: Self?, image: Self?) -> ImagePreviewOptions? {
        var groupOptions: ImagePreviewOptions?
        if case let .on(options) = group { groupOptions = options }
        switch image {
        case .off: return nil
        case let .on(options): return options.over(groupOptions)
        case nil:
            if case .off = group { return nil }
            return groupOptions ?? ImagePreviewOptions()
        }
    }
}
