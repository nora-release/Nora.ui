import AppKit
import SwiftUI

/// The scroll view a table of contents follows, standing in for LobeHub UI's `getContainer`:
/// mark the scroll view with `tocContainer(_:)` and each heading's section with
/// `tocTarget(_:in:)`, and hand it to `Toc`. It knows how far below the scroll view's top each
/// target is, and scrolls one to the top when its link is clicked.
@MainActor
@Observable
public final class TocScroll {
    /// Each target's top, from the top of the scroll view's visible area.
    public internal(set) var tops: [String: CGFloat] = [:]
    /// While a clicked link's scroll runs, the active row stays the clicked one.
    public internal(set) var isScrollingToLink = false

    struct Request: Equatable {
        let id: String
        let serial: Int
    }

    var request: Request?
    let space = "toc-scroll-\(UUID().uuidString)"
    private var serial = 0
    private var release: Task<Void, Never>?

    public init() {}

    /// Scrolls the target `id` to the top, smoothly unless motion is reduced.
    public func scroll(to id: String) {
        serial += 1
        request = Request(id: id, serial: serial)
        isScrollingToLink = true
        release?.cancel()
        release = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            self?.isScrollingToLink = false
        }
    }

    func report(_ id: String, top: CGFloat) {
        guard tops[id] != top else { return }
        tops[id] = top
    }

    func forget(_ id: String) {
        tops[id] = nil
    }
}

private struct TocContainer: ViewModifier {
    let scroll: TocScroll

    func body(content: Content) -> some View {
        ScrollViewReader { proxy in
            content
                .coordinateSpace(.named(scroll.space))
                .onChange(of: scroll.request) { _, request in
                    guard let request else { return }
                    let reduce = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
                    withAnimation(reduce ? nil : .smooth(duration: 0.45)) {
                        proxy.scrollTo(request.id, anchor: .top)
                    }
                }
        }
    }
}

private struct TocTarget: ViewModifier {
    let id: String
    let scroll: TocScroll

    func body(content: Content) -> some View {
        content
            .id(id)
            .onGeometryChange(for: CGFloat.self, of: { $0.frame(in: .named(scroll.space)).minY }) { top in
                scroll.report(id, top: top)
            }
            .onDisappear { scroll.forget(id) }
    }
}

public extension View {
    /// Marks the scroll view `scroll` follows; apply it to the `ScrollView` itself.
    func tocContainer(_ scroll: TocScroll) -> some View {
        modifier(TocContainer(scroll: scroll))
    }

    /// Marks the section a table of contents row with this id links to, inside the scroll view.
    func tocTarget(_ id: String, in scroll: TocScroll) -> some View {
        modifier(TocTarget(id: id, scroll: scroll))
    }
}
