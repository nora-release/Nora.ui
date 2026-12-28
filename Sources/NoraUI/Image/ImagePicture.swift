import AppKit
import SwiftUI

/// Draws a picture at the size it has on the screen, moving when it is one that moves.
struct ImagePicture: NSViewRepresentable {
    let asset: ImageAsset?
    let objectFit: ImageObjectFit
    let handle: ImagePictureHandle

    func makeNSView(context _: Context) -> ImagePictureView { ImagePictureView() }

    func updateNSView(_ view: ImagePictureView, context _: Context) {
        handle.view = view
        view.objectFit = objectFit
        view.asset = asset
    }
}

/// The view an image is drawn in, which the viewer grows from and goes back to.
@MainActor
final class ImagePictureHandle {
    weak var view: ImagePictureView?
}

final class ImagePictureView: NSView {
    var objectFit = ImageObjectFit.cover {
        didSet {
            guard objectFit != oldValue else { return }
            picture.contentsGravity = objectFit == .cover ? .resizeAspectFill : .resizeAspect
            needsLayout = true
        }
    }

    var asset: ImageAsset? {
        didSet {
            guard asset !== oldValue else { return }
            drawn = 0
            loading?.cancel()
            picture.removeAnimation(forKey: "frames")
            if asset == nil { still { picture.contents = nil } }
            needsLayout = true
        }
    }

    /// What it shows, for the viewer to begin with.
    private(set) var shown: CGImage?

    private let picture = CALayer()
    private var drawn: CGFloat = 0
    private var loading: Task<Void, Never>?

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.masksToBounds = true
        picture.contentsGravity = .resizeAspectFill
        picture.minificationFilter = .trilinear
        layer?.addSublayer(picture)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func hitTest(_: NSPoint) -> NSView? { nil }

    override func layout() {
        super.layout()
        still { picture.frame = bounds }
        draw()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        needsLayout = true
    }

    /// The picture's longer side in pixels at a size, in steps, so growing a little draws nothing new.
    static func side(of natural: CGSize, in box: CGSize, fit: ImageObjectFit, scale: CGFloat) -> CGFloat {
        let longest = max(natural.width, natural.height)
        guard longest > 0, box.width > 0, box.height > 0 else { return 0 }
        let (across, down) = (box.width / natural.width, box.height / natural.height)
        let wanted = longest * (fit == .cover ? max(across, down) : min(across, down)) * scale
        var step: CGFloat = 128
        while step < wanted { step *= 2 }
        return min(step, longest)
    }

    private func draw() {
        guard let asset else { return }
        let side = Self.side(of: asset.pixelSize, in: bounds.size, fit: objectFit, scale: window?.backingScaleFactor ?? 2)
        guard side > drawn else { return }
        drawn = side
        loading?.cancel()
        loading = Task { [weak self] in
            let (first, frames) = await Task.detached(priority: .userInitiated) { () -> (CGImage?, [ImageFrame]) in
                (asset.picture(upTo: side), asset.frames(upTo: side).map { ImageFrame(picture: $0.picture, seconds: $0.seconds) })
            }.value
            guard !Task.isCancelled, let self, let first, self.asset === asset else { return }
            shown = first
            still { self.picture.contents = first }
            if frames.count > 1 { self.picture.add(Self.animation(frames), forKey: "frames") }
        }
    }

    nonisolated static func animation(_ frames: [ImageFrame]) -> CAAnimation {
        let total = frames.reduce(0) { $0 + $1.seconds }
        var time = 0.0
        let animation = CAKeyframeAnimation(keyPath: "contents")
        animation.values = frames.map(\.picture)
        animation.keyTimes = frames.map { frame in
            defer { time += frame.seconds }
            return NSNumber(value: time / total)
        } + [1]
        animation.calculationMode = .discrete
        animation.duration = total
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        return animation
    }

    private func still(_ change: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        change()
        CATransaction.commit()
    }
}

/// One picture of a moving one, and how long it stays.
struct ImageFrame: Sendable {
    let picture: CGImage
    let seconds: Double
}
