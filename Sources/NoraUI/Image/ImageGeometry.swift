import SwiftUI

/// The size an image takes, as a browser works it out from its width, height and limits.
public struct ImageBox: Sendable {
    var width: CGFloat?
    var height: CGFloat?
    var minWidth: CGFloat?
    var minHeight: CGFloat?
    var maxWidth: CGFloat?
    var maxHeight: CGFloat?

    public init(
        width: CGFloat? = nil, height: CGFloat? = nil, minWidth: CGFloat? = nil, minHeight: CGFloat? = nil,
        maxWidth: CGFloat? = nil, maxHeight: CGFloat? = nil
    ) {
        self.width = width
        self.height = height
        self.minWidth = minWidth
        self.minHeight = minHeight
        self.maxWidth = maxWidth
        self.maxHeight = maxHeight
    }

    /// - Parameters:
    ///   - natural: The picture's own size, once it is known.
    ///   - available: The width there is; an image is never wider.
    public func size(natural: CGSize?, available: CGFloat?) -> CGSize {
        let limit = CGSize(width: min(maxWidth ?? .infinity, available ?? .infinity), height: maxHeight ?? .infinity)
        let natural = natural.flatMap { $0.width > 0 && $0.height > 0 ? $0 : nil }
        var size = CGSize(width: width ?? 0, height: height ?? 0)
        if let natural {
            let ratio = natural.width / natural.height
            switch (width, height) {
            case (nil, nil):
                // Both follow the picture, so both give way when one is too much.
                let scale = min(1, limit.width / natural.width, limit.height / natural.height)
                size = CGSize(width: natural.width * scale, height: natural.height * scale)
            case let (width?, nil):
                size.height = min(width, limit.width) / ratio
            case let (nil, height?):
                size.width = min(height, limit.height) * ratio
            case (_?, _?):
                break
            }
        }
        return CGSize(
            width: max(min(size.width, limit.width), minWidth ?? 0),
            height: max(min(size.height, limit.height), minHeight ?? 0)
        )
    }
}

/// Lays its picture out as an `ImageBox` says.
struct ImageBoxLayout: Layout {
    let box: ImageBox
    let natural: CGSize?

    func sizeThatFits(proposal: ProposedViewSize, subviews _: Subviews, cache _: inout ()) -> CGSize {
        box.size(natural: natural, available: proposal.width)
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        for view in subviews { view.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size)) }
    }
}

/// How a picture is turned in the viewer.
struct ImageTurn: Equatable {
    /// Clockwise quarter turns.
    var quarters = 0
    var flipX = false
    var flipY = false

    var isClean: Bool { quarters % 4 == 0 && !flipX && !flipY }
    var isOnItsSide: Bool { quarters % 2 != 0 }
}

/// Where a picture is in the viewer. Its zoom is against the size that fits, so 1 is all of it.
struct ImageViewport: Equatable {
    /// The room around a fitted picture.
    static let padding: CGFloat = 24
    static let defaultMaxScale: CGFloat = 8
    static let defaultAutoZoomThreshold: CGFloat = 2
    static let epsilon: CGFloat = 0.01

    var stage: CGSize
    var natural: CGSize
    /// Lets a small picture grow to fit, as a thumbnail does whose larger picture is on its way.
    var fillsStage = false
    var turn = ImageTurn()
    var maxScale = defaultMaxScale
    var zoom: CGFloat = 1
    /// How far its middle is from the stage's.
    var offset = CGSize.zero

    /// The picture's size as it stands, turned.
    private var turned: CGSize {
        turn.isOnItsSide ? CGSize(width: natural.height, height: natural.width) : natural
    }

    /// The picture's size when it fits, turned.
    var fitted: CGSize {
        let room = CGSize(width: max(1, stage.width - Self.padding * 2), height: max(1, stage.height - Self.padding * 2))
        let size = turned
        guard size.width > 0, size.height > 0 else { return .zero }
        let scale = min(fillsStage ? .infinity : 1, room.width / size.width, room.height / size.height)
        return CGSize(width: size.width * scale, height: size.height * scale)
    }

    /// The zoom at which a point is one of the picture's pixels: 100%.
    var actualZoom: CGFloat {
        fitted.width > 0 ? turned.width / fitted.width : 1
    }

    var percentage: Int { Int((zoom / actualZoom * 100).rounded()) }

    /// Fitted and 100% are two sizes, not one.
    var canToggleActualSize: Bool { abs(actualZoom - 1) > Self.epsilon }
    var isAtFit: Bool { zoom <= 1 + Self.epsilon }
    var isAtMost: Bool { zoom >= maxScale - Self.epsilon }

    /// Twice as large, or 100% when that is larger.
    var doubleClickZoom: CGFloat { max(2, actualZoom) }

    /// - Parameter pixelRatio: The screen's pixels to a point. A picture up to that many times the
    ///   fitted size loses nothing by being fitted: a screenshot looks as it did on the screen.
    func openingZoom(_ policy: ImageDefaultZoom, threshold: CGFloat, pixelRatio: CGFloat) -> CGFloat {
        let actual = actualZoom
        guard policy != .fit, actual.isFinite, actual > 0 else { return 1 }
        if policy == .auto, actual <= pixelRatio || actual > threshold { return 1 }
        return max(1, actual)
    }

    /// Zooms with the picture's point under `anchor`, given from the stage's middle, staying there.
    mutating func zoom(to target: CGFloat, around anchor: CGPoint = .zero) {
        let next = min(max(target, 1), maxScale)
        let ratio = next / zoom
        offset = CGSize(
            width: anchor.x - (anchor.x - offset.width) * ratio, height: anchor.y - (anchor.y - offset.height) * ratio
        )
        zoom = next
        clamp()
    }

    mutating func pan(by delta: CGSize) {
        offset.width += delta.width
        offset.height += delta.height
        clamp()
    }

    /// Keeps the picture's edges at the stage's, or its middle there when it is smaller.
    mutating func clamp() {
        let size = fitted
        let room = CGSize(width: max(0, (size.width * zoom - stage.width) / 2), height: max(0, (size.height * zoom - stage.height) / 2))
        offset = CGSize(
            width: min(max(offset.width, -room.width), room.width), height: min(max(offset.height, -room.height), room.height)
        )
    }

    /// The picture's place on the stage.
    var frame: CGRect {
        let size = CGSize(width: fitted.width * zoom, height: fitted.height * zoom)
        return CGRect(
            x: stage.width / 2 + offset.width - size.width / 2, y: stage.height / 2 + offset.height - size.height / 2,
            width: size.width, height: size.height
        )
    }
}

/// Closes the viewer once a fitted picture has been scrolled down far enough. A scroll that zoomed
/// first does not, until the wheel has been still a moment.
struct ImageWheelDismiss {
    static let distance: CGFloat = 100
    static let idle: TimeInterval = 0.3

    private var travelled: CGFloat = 0
    private var isDisarmed = false
    private var last: TimeInterval = -.infinity

    /// - Parameters:
    ///   - down: How far down it was scrolled; up is less than nothing.
    ///   - canClose: The picture is fitted, and as it was taken.
    /// - Returns: Whether to close.
    mutating func scrolled(down: CGFloat, isAtFit: Bool, canClose: Bool, at time: TimeInterval) -> Bool {
        if time - last > Self.idle {
            travelled = 0
            isDisarmed = false
        }
        last = time
        if down < 0 || !isAtFit {
            isDisarmed = true
            travelled = 0
            return false
        }
        guard !isDisarmed, canClose else { return false }
        travelled += down
        guard travelled >= Self.distance else { return false }
        travelled = 0
        return true
    }
}
