import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's Image (MIT, see LICENSE). Its class names, styles and
// `loading` belong to the web: a picture here loads once it is shown.

/// A picture from the web, a file or memory, which a click opens in a viewer to zoom and move
/// around in. Images inside an `ImagePreviewGroup` open together. One that does not load shows a
/// picture that says so.
public struct Image<Actions: View>: View {
    private let src: ImageSource?
    private let alt: String
    private let box: ImageBox
    private let objectFit: ImageObjectFit
    private let variant: ImageVariant
    private let isLoading: Bool
    private let preview: ImagePreviewSetting?
    private let alwaysShowActions: Bool
    private let onClick: (() -> Void)?
    private let onError: ((Error) -> Void)?
    private let actions: Actions

    @State private var id = UUID()
    @State private var asset: ImageAsset?
    @State private var failed = false
    @State private var isHovered = false
    @State private var handle = ImagePictureHandle()
    @State private var own = ImagePreview()
    @Environment(\.imagePreviewGroup) private var group

    /// - Parameters:
    ///   - src: The picture: a web address, a file's path, a data URI, or an `NSImage`.
    ///   - alt: What it shows, for those who cannot see it.
    ///   - width: Its width; the height follows the picture unless given too.
    ///   - height: Its height; the width follows the picture unless given too.
    ///   - size: Both at once.
    ///   - objectFit: How it sits in a box of another shape.
    ///   - variant: What is behind and around it.
    ///   - isLoading: A placeholder in its place.
    ///   - preview: Whether a click opens it in the viewer, and how it shows there; else its group's.
    ///   - alwaysShowActions: Keeps `actions` in sight, not only under the pointer.
    ///   - actions: Controls over its top right corner.
    ///   - onClick: Called as it is clicked.
    ///   - onError: Called when it does not load.
    public init(
        _ src: ImageSource?,
        alt: String = "",
        width: CGFloat? = nil,
        height: CGFloat? = nil,
        size: CGFloat? = nil,
        minWidth: CGFloat? = nil,
        minHeight: CGFloat? = nil,
        maxWidth: CGFloat? = nil,
        maxHeight: CGFloat? = nil,
        objectFit: ImageObjectFit = .cover,
        variant: ImageVariant = .filled,
        isLoading: Bool = false,
        preview: ImagePreviewSetting? = nil,
        alwaysShowActions: Bool = false,
        @ViewBuilder actions: () -> Actions = { EmptyView() },
        onClick: (() -> Void)? = nil,
        onError: ((Error) -> Void)? = nil
    ) {
        self.src = src
        self.alt = alt
        box = ImageBox(
            width: width ?? size, height: height ?? size, minWidth: minWidth, minHeight: minHeight,
            maxWidth: maxWidth, maxHeight: maxHeight
        )
        self.objectFit = objectFit
        self.variant = variant
        self.isLoading = isLoading
        self.preview = preview
        self.alwaysShowActions = alwaysShowActions
        self.onClick = onClick
        self.onError = onError
        self.actions = actions()
    }

    public var body: some View {
        if isLoading {
            ImageBoxLayout(box: box, natural: CGSize(width: ImageFallback.side, height: ImageFallback.side)) {
                SkeletonBlock(radius: ImageMetrics.radius, animation: .fade)
            }
            .onTapGesture { onClick?() }
        } else {
            picture
        }
    }

    private var options: ImagePreviewOptions? {
        failed ? nil : ImagePreviewSetting.resolve(group: group?.preview, image: preview)
    }

    private var picture: some View {
        let shape = RoundedRectangle(cornerRadius: ImageMetrics.radius, style: .continuous)
        let opens = options != nil
        return ImageBoxLayout(box: box, natural: failed ? CGSize(width: ImageFallback.side, height: ImageFallback.side) : asset?.pixelSize) {
            if failed { ImageFallback() } else { ImagePicture(asset: asset, objectFit: objectFit, handle: handle) }
        }
        .background { shape.fill(fill) }
        .clipShape(shape)
        .overlay {
            if variant != .borderless { shape.strokeBorder(Color.themed { $0.content.border }, lineWidth: 1) }
        }
        .contentShape(shape)
        .onTapGesture(perform: press)
        .overlay(alignment: .topTrailing) {
            actions
                .opacity(alwaysShowActions || isHovered ? 1 : 0)
                .animation(.easeOut(duration: 0.15), value: isHovered)
        }
        .onHover { inside in
            isHovered = inside
            if inside { (opens ? ImageMetrics.zoomInCursor : onClick == nil ? .arrow : .pointingHand).push() } else { NSCursor.pop() }
        }
        .task(id: src) { await load() }
        .onAppear(perform: register)
        .onChange(of: asset.map(ObjectIdentifier.init)) { register() }
        .onDisappear {
            group?.entries[id] = nil
            own.tearDown()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(alt)
        .accessibilityAddTraits(opens || onClick != nil ? [.isImage, .isButton] : .isImage)
        .accessibilityAction(.default, press)
    }

    private var fill: Color {
        switch variant {
        case .borderless: .clear
        case .filled: Color.themed { $0.content.controlBackground }
        case .outlined: Color.themed { $0.content.surface }
        }
    }

    private func load() async {
        failed = false
        guard let src else {
            asset = nil
            return
        }
        if let ready = ImageLoader.cached(src) {
            asset = ready
            return
        }
        do {
            let loaded = try await ImageLoader.load(src)
            guard !Task.isCancelled else { return }
            asset = loaded
        } catch {
            guard !Task.isCancelled else { return }
            asset = nil
            failed = true
            onError?(error)
        }
    }

    /// Told to the group, which reads what there is to show only as one of its images opens.
    private func register() {
        group?.entries[id] = ImagePreviewEntry(view: { [handle] in handle.view }) { item }
    }

    private var item: ImagePreviewItem? {
        guard let src, let options else { return nil }
        return ImagePreviewItem(src, alt: alt, options: options, thumbnail: handle.view, asset: asset, objectFit: objectFit)
    }

    private func press() {
        onClick?()
        guard let item else { return }
        if let group {
            register()
            group.open(id)
        } else {
            own.open([item], at: 0)
        }
    }
}

enum ImageMetrics {
    static let radius: CGFloat = 8

    static var zoomInCursor: NSCursor {
        if #available(macOS 15.0, *) { return .zoomIn }
        return .pointingHand
    }

    static var zoomOutCursor: NSCursor {
        if #available(macOS 15.0, *) { return .zoomOut }
        return .pointingHand
    }
}

/// What stands where a picture did not load.
struct ImageFallback: View {
    static let side: CGFloat = 256

    var body: some View {
        GeometryReader { proxy in
            Color.themed { $0.content.controlHover }
            Icon(.image01, size: .points(min(proxy.size.width, proxy.size.height) * 0.32), color: .textTertiary)
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}

/// Images inside open together in one viewer, with arrows, a counter and the arrow keys between them.
public struct ImagePreviewGroup<Content: View>: View {
    private let enable: Bool
    private let preview: ImagePreviewSetting?
    private let content: Content

    @State private var model = ImagePreviewGroupModel()

    /// - Parameters:
    ///   - enable: False leaves each image to itself.
    ///   - preview: How the images show in the viewer, unless one says otherwise.
    public init(enable: Bool = true, preview: ImagePreviewSetting? = nil, @ViewBuilder content: () -> Content) {
        self.enable = enable
        self.preview = preview
        self.content = content()
    }

    public var body: some View {
        content
            .environment(\.imagePreviewGroup, enable ? ImagePreviewGroupContext(model: model, preview: preview) : nil)
            .onDisappear { model.viewer.tearDown() }
    }
}

/// An image in a group: where it is, and what the viewer shows of it.
struct ImagePreviewEntry {
    let view: () -> NSView?
    let item: () -> ImagePreviewItem?
}

@MainActor
final class ImagePreviewGroupModel {
    let viewer = ImagePreview()
    var entries: [UUID: ImagePreviewEntry] = [:]

    /// The images as they are read: row by row, each from its start.
    func ordered() -> [UUID] {
        let places = entries.compactMap { id, entry in
            entry.view().map { (id: id, frame: $0.convert($0.bounds, to: nil)) }
        }
        return Self.reading(places).map(\.id)
    }

    /// In a window's coordinates, up from its foot. Images whose middle is within another's height
    /// are in its row.
    static func reading<ID>(_ places: [(id: ID, frame: CGRect)]) -> [(id: ID, frame: CGRect)] {
        var rows: [[(id: ID, frame: CGRect)]] = []
        for place in places.sorted(by: { $0.frame.maxY > $1.frame.maxY }) {
            if let first = rows.last?.first, place.frame.midY > first.frame.minY {
                rows[rows.count - 1].append(place)
            } else {
                rows.append([place])
            }
        }
        return rows.flatMap { $0.sorted { $0.frame.minX < $1.frame.minX } }
    }

    func open(_ id: UUID) {
        let shown = ordered().compactMap { id in entries[id]?.item().map { (id: id, item: $0) } }
        guard let index = shown.firstIndex(where: { $0.id == id }) else { return }
        viewer.open(shown.map(\.item), at: index)
    }
}

@MainActor
struct ImagePreviewGroupContext {
    let model: ImagePreviewGroupModel
    let preview: ImagePreviewSetting?

    var entries: [UUID: ImagePreviewEntry] {
        get { model.entries }
        nonmutating set { model.entries = newValue }
    }

    func open(_ id: UUID) { model.open(id) }
}

extension EnvironmentValues {
    @Entry var imagePreviewGroup: ImagePreviewGroupContext?
}
