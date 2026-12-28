import SwiftUI

/// Where a list's rows go while one of them is dragged.
enum SortableMath {
    /// The row whose middle is nearest the dragged one's.
    static func over(middle: CGFloat, frames: [CGRect]) -> Int {
        frames.indices.min { abs(frames[$0].midY - middle) < abs(frames[$1].midY - middle) } ?? 0
    }

    /// The top the row at `from` has once it is moved to `to`.
    static func top(from: Int, to: Int, frames: [CGRect]) -> CGFloat {
        to > from ? frames[to].maxY - frames[from].height : frames[to].minY
    }

    /// How far the row at `index` stands from its own place while `from` is over `to`.
    static func shift(_ index: Int, from: Int, to: Int, frames: [CGRect], gap: CGFloat) -> CGFloat {
        guard frames.indices.contains(index), frames.indices.contains(from), frames.indices.contains(to) else { return 0 }
        if index == from { return top(from: from, to: to, frames: frames) - frames[from].minY }
        let room = frames[from].height + gap
        if index > from, index <= to { return -room }
        if index < from, index >= to { return room }
        return 0
    }

    static func moved<Item>(_ items: [Item], from: Int, to: Int) -> [Item] {
        var items = items
        items.insert(items.remove(at: from), at: to)
        return items
    }

    /// How far to scroll this frame with the pointer at `y`: faster the nearer an edge, while the
    /// list goes on past it.
    static func scroll(y: CGFloat, visible: ClosedRange<CGFloat>, length: CGFloat) -> CGFloat {
        let reach = min(60, (visible.upperBound - visible.lowerBound) * 0.2)
        guard reach > 0 else { return 0 }
        let step = { (depth: CGFloat) in 12 * min(1, depth / reach) }
        if visible.lowerBound > 0, y < visible.lowerBound + reach {
            return -min(step(visible.lowerBound + reach - y), visible.lowerBound)
        }
        if visible.upperBound < length, y > visible.upperBound - reach {
            return min(step(y - visible.upperBound + reach), length - visible.upperBound)
        }
        return 0
    }
}

/// The row being moved, and where to.
@MainActor
@Observable
final class SortableModel {
    enum Phase { case resting, dragging, carriedByKeys, settling }

    /// How the rows make room, and how a dropped one goes to its place.
    static let makeRoom = Animation.timingCurve(0.25, 0.1, 0.25, 1, duration: 0.2)
    static let settle = Animation.timingCurve(0.25, 0.1, 0.25, 1, duration: 0.25)

    private(set) var phase = Phase.resting
    private(set) var active: AnyHashable?
    /// The places the row came from and goes to. They fall back to nothing as the items change.
    private(set) var from: Int?
    private(set) var to: Int?
    /// The top of the copy that follows the pointer.
    private(set) var top: CGFloat = 0

    @ObservationIgnored var ids: [AnyHashable] = []
    @ObservationIgnored var frames: [AnyHashable: CGRect] = [:]
    @ObservationIgnored var gap: CGFloat = 0
    @ObservationIgnored var reduceMotion = false
    @ObservationIgnored var move: (_ from: Int, _ to: Int) -> Void = { _, _ in }
    @ObservationIgnored let scroller = SortableScroller()
    @ObservationIgnored private var hold: CGFloat = 0
    @ObservationIgnored private var escape: Any?
    @ObservationIgnored private var scrolling: Task<Void, Never>?
    /// Tells a settling row from one picked up since.
    @ObservationIgnored private var turn = 0

    private var places: [CGRect] { ids.compactMap { frames[$0] } }
    var isMoving: Bool { phase == .dragging || phase == .carriedByKeys }

    func shift(_ index: Int) -> CGFloat {
        guard let from, let to else { return 0 }
        return SortableMath.shift(index, from: from, to: to, frames: places, gap: gap)
    }

    // MARK: - By the pointer

    func drag(_ id: AnyHashable, start: CGFloat, y: CGFloat) {
        if phase != .dragging {
            guard pickUp(id, .dragging) else { return }
            hold = start - top
            // Escape puts the row back, as it ends a drag anywhere on the Mac.
            escape = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard event.keyCode == 53 else { return event }
                MainActor.assumeIsolated { self?.cancel() }
                return nil
            }
            scrolling = Task { [weak self] in
                while !Task.isCancelled {
                    self?.scrollAtEdge()
                    try? await Task.sleep(for: .milliseconds(16))
                }
            }
        }
        guard active == id else { return }
        follow(y - hold)
    }

    private func follow(_ y: CGFloat) {
        guard let from else { return }
        let frames = places
        guard frames.indices.contains(from) else { return cancel() }
        let height = frames[from].height
        top = scroller.kept(y, height: height)
        go(to: SortableMath.over(middle: top + height / 2, frames: frames))
    }

    private func scrollAtEdge() {
        guard phase == .dragging, let length = places.last?.maxY else { return }
        let moved = scroller.scroll(pointer: top + hold, length: length)
        if moved != 0 { follow(top + moved) }
    }

    // MARK: - By the keys

    func toggleCarried(_ id: AnyHashable) {
        if phase == .carriedByKeys { drop() } else if !isMoving { pickUp(id, .carriedByKeys) }
    }

    /// Whether a row is carried for the arrow keys to move.
    func carry(by step: Int) -> Bool {
        guard phase == .carriedByKeys, let from, let to else { return false }
        let next = min(max(to + step, 0), ids.count - 1)
        go(to: next)
        animate(Self.makeRoom) { top = SortableMath.top(from: from, to: next, frames: places) }
        return true
    }

    // MARK: - Both

    @discardableResult
    private func pickUp(_ id: AnyHashable, _ phase: Phase) -> Bool {
        guard let index = ids.firstIndex(of: id), places.count == ids.count, let frame = frames[id] else { return false }
        turn += 1
        self.phase = phase
        active = id
        (from, to) = (index, index)
        top = frame.minY
        return true
    }

    private func go(to next: Int) {
        guard next != to else { return }
        animate(Self.makeRoom) { to = next }
    }

    func drop() {
        guard isMoving, let from, let to, places.count == ids.count else { return cancel() }
        let end = SortableMath.top(from: from, to: to, frames: places)
        // The rows already stand where the new order puts them: it changes with nothing seen to move.
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) {
            (self.from, self.to) = (nil, nil)
            if from != to { move(from, to) }
        }
        settle(at: end)
    }

    func cancel() {
        guard isMoving else { return }
        let home = active.flatMap { frames[$0] }?.minY ?? top
        animate(Self.makeRoom) { (from, to) = (nil, nil) }
        settle(at: home)
    }

    private func settle(at end: CGFloat) {
        phase = .settling
        if let escape { NSEvent.removeMonitor(escape) }
        escape = nil
        scrolling?.cancel()
        let turn = turn
        withAnimation(reduceMotion ? nil : Self.settle) { top = end } completion: { [weak self] in
            guard let self, self.turn == turn, phase == .settling else { return }
            phase = .resting
            active = nil
        }
    }

    private func animate(_ animation: Animation, _ change: () -> Void) {
        withAnimation(reduceMotion ? nil : animation, change)
    }
}

/// The scroll view and window the list is in, in the list's own measure.
@MainActor
final class SortableScroller {
    weak var view: NSView?

    /// Keeps the dragged row in what is seen of the list's surroundings.
    func kept(_ top: CGFloat, height: CGFloat) -> CGFloat {
        guard let view, let area = view.enclosingScrollView?.contentView ?? view.window?.contentView else { return top }
        let seen = view.convert(area.bounds, from: area)
        return min(max(top, seen.minY), max(seen.minY, seen.maxY - height))
    }

    /// Scrolls when the pointer is by an edge, and says how far.
    func scroll(pointer: CGFloat, length: CGFloat) -> CGFloat {
        guard let view, let scrollView = view.enclosingScrollView else { return 0 }
        let clip = scrollView.contentView
        let seen = view.convert(clip.bounds, from: clip)
        let step = SortableMath.scroll(y: pointer, visible: seen.minY ... max(seen.minY, seen.maxY), length: length)
        guard step != 0 else { return 0 }
        clip.scroll(to: NSPoint(x: clip.bounds.minX, y: clip.bounds.minY + step))
        scrollView.reflectScrolledClipView(clip)
        return view.convert(clip.bounds, from: clip).minY - seen.minY
    }
}

/// Lies behind the list, to find what it is in.
struct SortableProbe: NSViewRepresentable {
    let scroller: SortableScroller

    func makeNSView(context _: Context) -> NSView {
        let view = Probe()
        scroller.view = view
        return view
    }

    func updateNSView(_: NSView, context _: Context) {}

    private final class Probe: NSView {
        /// Measured from the top, as SwiftUI does.
        override var isFlipped: Bool { true }
        override func hitTest(_: NSPoint) -> NSView? { nil }
    }
}
