import AppKit
import SwiftUI
import Testing
@testable import NoraUI

@MainActor
@Suite("DraggablePanel")
struct DraggablePanelTests {
    // MARK: - Sizes

    private func sizing(
        _ placement: DraggablePanelPlacement = .left, min: CGFloat = 200, max: CGFloat? = 500, threshold: CGFloat? = nil
    ) -> DraggablePanelSizing {
        DraggablePanelSizing(placement: placement, bounds: DraggablePanelBounds(min: min, max: max), collapseThreshold: threshold)
    }

    @Test(arguments: [
        (DraggablePanelPlacement.left, CGFloat(60), CGFloat(340)), (.right, 60, 220), (.top, 60, 340), (.bottom, -60, 340),
    ])
    func aDragGrowsThePanelAwayFromItsSide(placement: DraggablePanelPlacement, offset: CGFloat, size: CGFloat) {
        #expect(sizing(placement).size(from: 280, draggedBy: offset) == size)
    }

    @Test func aDragStopsAtTheBounds() {
        #expect(sizing().size(from: 280, draggedBy: 9999) == 500)
        #expect(sizing().size(from: 280, draggedBy: -9999) == 200)
        #expect(sizing(max: nil).size(from: 280, draggedBy: 9999) == 10279)
        #expect(sizing(min: 300, max: 100).size(from: 280, draggedBy: 0) == 300)
    }

    @Test func aDragBelowTheThresholdFolds() {
        let folding = sizing(min: 100, threshold: 150)
        #expect(folding.size(from: 280, draggedBy: -131) == nil)
        #expect(folding.size(from: 280, draggedBy: -130) == 150)
    }

    @Test func arrowKeysMoveTheEdgeAlongItsOwnAxis() {
        #expect(sizing(.left).size(from: 280, pressing: .right, shift: false) == 290)
        #expect(sizing(.left).size(from: 280, pressing: .left, shift: true) == 230)
        #expect(sizing(.left).size(from: 280, pressing: .up, shift: false) == nil)
        #expect(sizing(.right).size(from: 280, pressing: .left, shift: false) == 290)
        #expect(sizing(.bottom).size(from: 280, pressing: .up, shift: false) == 290)
        #expect(sizing(.bottom).size(from: 280, pressing: .left, shift: false) == nil)
    }

    @Test func pageKeysTakeLongStepsAndHomeAndEndGoToTheEnds() {
        #expect(sizing().size(from: 280, pressing: .pageDown, shift: false) == 330)
        #expect(sizing().size(from: 280, pressing: .pageUp, shift: false) == 230)
        #expect(sizing().size(from: 280, pressing: .home, shift: false) == 200)
        #expect(sizing().size(from: 280, pressing: .end, shift: false) == 500)
        #expect(sizing(max: nil).size(from: 280, pressing: .end, shift: false) == 280)
    }

    @Test func eachKeyIsFoundByWhatWasPressed() {
        #expect(DraggablePanelKey(.leftArrow) == .left)
        #expect(DraggablePanelKey(.pageDown) == .pageDown)
        #expect(DraggablePanelKey(.space) == nil)
        #expect(DraggablePanelKey.resizing.count == DraggablePanelKey.allCases.count)
    }

    // MARK: - What the edge does

    private final class Kept {
        var size: CGFloat = 280
        var isExpanded = true
        var changes: [[CGFloat]] = []
        var steps: [[CGFloat]] = []
        var folds: [Bool] = []
    }

    private func model(_ kept: Kept, _ sizing: DraggablePanelSizing) -> DraggablePanelModel {
        let model = DraggablePanelModel()
        model.sizing = sizing
        model.size = Binding { kept.size } set: { kept.size = $0 }
        model.defaultSize = 280
        model.animates = false
        model.setExpanded = { [unowned model] in
            kept.isExpanded = $0
            kept.folds.append($0)
            model.isExpanded = $0
        }
        model.onSizeChange = { kept.changes.append([$0, $1]) }
        model.onSizeDragging = { kept.steps.append([$0, $1]) }
        return model
    }

    @Test func aDragWritesTheSizeAsItGoesAndTellsItOnceLetGo() {
        let kept = Kept()
        let model = model(kept, sizing())
        model.moveDrag(by: 40)
        #expect(kept.size == 280)
        model.startDrag()
        model.moveDrag(by: 30)
        #expect(kept.size == 310)
        model.moveDrag(by: 60)
        #expect(kept.changes.isEmpty)
        model.endDrag()
        #expect(kept.size == 340)
        #expect(kept.steps == [[310, 30], [340, 60]])
        #expect(kept.changes == [[340, 60]])
        #expect(!model.isDragging)
    }

    @Test func aDragThroughTheThresholdShowsItFoldedAndOnlyFoldsItWhenLetGo() {
        let kept = Kept()
        let model = model(kept, sizing(min: 100, threshold: 150))
        model.startDrag()
        model.moveDrag(by: -200)
        #expect(model.isCollapsing)
        #expect(kept.size == 280)
        model.moveDrag(by: -50)
        #expect(!model.isCollapsing)
        #expect(kept.size == 230)
        #expect(kept.folds.isEmpty)
        model.moveDrag(by: -200)
        model.endDrag()
        #expect(kept.folds == [false])
        #expect(kept.size == 280)
        #expect(kept.changes == [[280, 0]])
        #expect(!model.isCollapsing)
    }

    @Test func cancellingADragPutsTheSizeBack() {
        let kept = Kept()
        let model = model(kept, sizing())
        model.startDrag()
        model.moveDrag(by: 100)
        model.cancelDrag()
        #expect(kept.size == 280)
        #expect(kept.changes.isEmpty)
        model.moveDrag(by: 100)
        #expect(kept.size == 280)
    }

    @Test func resettingOpensItAtItsDefaultSize() {
        let kept = Kept()
        kept.size = 420
        let model = model(kept, sizing())
        model.isExpanded = false
        model.reset()
        #expect(kept.folds == [true])
        #expect(kept.size == 280)
        #expect(kept.changes == [[280, -140]])
    }

    @Test func onlyAnExpandablePanelToggles() {
        let kept = Kept()
        let model = model(kept, sizing())
        model.expandable = false
        model.toggle()
        #expect(kept.folds.isEmpty)
        model.expandable = true
        model.toggle()
        #expect(kept.folds == [false])
    }

    // MARK: - In a window

    @Test func draggingTheEdgeResizesItAndMakesNothingAgain() throws {
        let panel = Counter()
        let beside = Counter()
        let host = PanelHost { size, expanded in
            HStack(spacing: 0) {
                DraggablePanel(size: size, placement: .left, min: 100, max: 300, expand: expanded) { Counted(counter: panel) }
                Counted(counter: beside)
            }
        }
        defer { host.close() }
        let handle = try host.handle()
        let before = (panel.made, beside.made)
        #expect(panel.width == 200)
        host.drag(handle, by: [CGVector(dx: 1, dy: 0), CGVector(dx: 30, dy: 0), CGVector(dx: 60, dy: 4)])
        #expect(host.kept.size == 260)
        #expect(panel.width == 260)
        #expect(beside.width == PanelHost.size.width - 261)
        host.drag(handle, by: [CGVector(dx: 500, dy: 0)])
        #expect(panel.width == 300)
        #expect((panel.made, beside.made) == before)
    }

    @Test func aDragKeepsTheKeyboardWhereItIs() throws {
        let host = PanelHost { size, expanded in
            HStack(spacing: 0) {
                DraggablePanel(size: size, placement: .left, expand: expanded) { Color.clear }
                Color.clear
            }
        }
        defer { host.close() }
        let field = NSTextView(frame: NSRect(x: 0, y: 0, width: 10, height: 10))
        host.window.contentView?.addSubview(field)
        #expect(host.window.makeFirstResponder(field))
        host.drag(try host.handle(), by: [CGVector(dx: 20, dy: 0)])
        #expect(host.window.firstResponder === field)
    }

    @Test func theEdgeCanBeTakenOverWhatIsBesideItButForTheArrow() throws {
        let host = PanelHost { size, expanded in
            HStack(spacing: 0) {
                DraggablePanel(size: size, placement: .left, expand: expanded) { Color.red }
                ScrollView { Color.blue.frame(height: 900) }
            }
        }
        defer { host.close() }
        let handle = try host.handle()
        for x in [193.0, 200, 208] { #expect(host.view(at: CGPoint(x: x, y: 20)) === handle) }
        for x in [190.0, 212] { #expect(host.view(at: CGPoint(x: x, y: 20)) !== handle) }
        #expect(host.view(at: CGPoint(x: 200, y: PanelHost.size.height / 2)) !== handle)
    }

    @Test func aFoldedPanelHasNoEdgeAndKeepsItsContentOff() async throws {
        let panel = Counter()
        let beside = Counter()
        let host = PanelHost { size, expanded in
            HStack(spacing: 0) {
                DraggablePanel(size: size, placement: .left, expand: expanded) { Counted(counter: panel) }
                Counted(counter: beside)
            }
        }
        defer { host.close() }
        #expect(panel.isEnabled)
        host.kept.isExpanded = false
        try await host.settle { beside.width == PanelHost.size.width && !panel.isEnabled }
        #expect(beside.width == PanelHost.size.width)
        #expect(!panel.isEnabled)
        #expect(panel.width == 200)
        #expect(host.edge() == nil)
        host.kept.isExpanded = true
        try await host.settle { beside.width == PanelHost.size.width - 201 && panel.isEnabled }
        #expect(beside.width == PanelHost.size.width - 201)
        #expect(panel.isEnabled)
    }

    @Test func aFoldedPanelIsNotReadByVoiceOver() async throws {
        let host = PanelHost { size, expanded in
            HStack(spacing: 0) {
                DraggablePanel(size: size, placement: .left, expand: expanded) {
                    VStack {
                        SwiftUI.Button("Open") {}
                        ScrollView { LazyVStack { ForEach(0 ..< 30, id: \.self) { Text("Row \($0)") } } }
                    }
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("test.panel")
                        .frame(maxHeight: .infinity, alignment: .topLeading)
                        .accessibilityElement(children: .contain)
                }
                Color.blue
            }
            // A page that hides itself behind something else says so of all it shows, the panel included.
            .accessibilityHidden(false)
        }
        defer { host.close() }
        // SwiftUI makes its elements only once something reads the screen.
        NSApp.setValue(true, forKey: "accessibilityEnhancedUserInterface")
        try await host.settle { host.reads("test.panel") }
        #expect(host.reads("test.panel"))
        host.kept.isExpanded = false
        try await host.settle { !host.reads("test.panel") }
        #expect(!host.reads("test.panel"))
        host.kept.isExpanded = true
        try await host.settle { host.reads("test.panel") }
        #expect(host.reads("test.panel"))
    }

    @Test(arguments: [Color.clear, .red])
    func voiceOverTakesItForAsLargeAsThePanel(background: Color) async throws {
        let host = PanelHost { size, expanded in
            HStack(spacing: 0) {
                DraggablePanel(size: size, placement: .left, expand: expanded, backgroundColor: background) {
                    Text("Row")
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("test.panel")
                }
                Color.blue
            }
        }
        defer { host.close() }
        NSApp.setValue(true, forKey: "accessibilityEnhancedUserInterface")
        try await host.settle { host.frame(of: "test.panel")?.width == 200 }
        #expect(host.frame(of: "test.panel")?.size == CGSize(width: 200, height: PanelHost.size.height))
    }

    @Test func aFloatingPanelLeavesTheRoomToWhatItLiesOver() throws {
        let beside = Counter()
        let host = PanelHost { size, expanded in
            HStack(spacing: 0) {
                Counted(counter: beside)
                DraggablePanel(size: size, placement: .right, mode: .float, expand: expanded) { Color.red }
            }
        }
        defer { host.close() }
        #expect(beside.width == PanelHost.size.width)
        let handle = try host.handle()
        let edge = handle.convert(handle.bounds, to: nil)
        #expect(abs(edge.midX - (PanelHost.size.width - 200.5)) <= 0.5)
        host.drag(handle, by: [CGVector(dx: -40, dy: 0)])
        #expect(host.kept.size == 240)
    }

    @Test func voiceOverReadsTheSizeAndMovesTheEdge() throws {
        let host = PanelHost { size, expanded in
            HStack(spacing: 0) {
                DraggablePanel(
                    size: size, placement: .left, min: 100, max: 300, expand: expanded,
                    handleLabel: "Conversations", handleIdentifier: "test.edge"
                ) { Color.red }
                Color.blue
            }
        }
        defer { host.close() }
        let handle = try host.handle()
        #expect(handle.accessibilityRole() == .splitter)
        #expect(handle.accessibilityLabel() == "Conversations")
        #expect(handle.accessibilityIdentifier() == "test.edge")
        #expect(handle.accessibilityValue() as? Double == 200)
        #expect(handle.accessibilityPerformIncrement())
        #expect(host.kept.size == 220)
        #expect(handle.accessibilityPerformDecrement())
        #expect(host.kept.size == 200)
        #expect(handle.accessibilityMinValue() as? Double == 100)
        #expect(handle.accessibilityMaxValue() as? Double == 300)
    }

    @Test func aDoubleClickOnTheEdgeGoesBackToTheDefaultSize() throws {
        let host = PanelHost { size, expanded in
            VStack(spacing: 0) {
                Color.blue
                DraggablePanel(size: size, defaultSize: 120, placement: .bottom, min: 50, expand: expanded) { Color.red }
            }
        }
        defer { host.close() }
        let handle = try host.handle()
        host.drag(handle, by: [CGVector(dx: 0, dy: -10)])
        #expect(host.kept.size == 210)
        host.doubleClick(handle)
        #expect(host.kept.size == 120)
    }

    @Test func escapeEndsADragWhereItBegan() throws {
        let host = PanelHost { size, expanded in
            HStack(spacing: 0) {
                DraggablePanel(size: size, placement: .left, expand: expanded) { Color.red }
                Color.blue
            }
        }
        defer { host.close() }
        let handle = try host.handle()
        let start = CGPoint(x: 200, y: 20)
        host.send(.leftMouseDown, at: start)
        host.send(.leftMouseDragged, at: CGPoint(x: 260, y: 20))
        #expect(host.kept.size == 260)
        #expect(try handle.takesKey(#require(host.escape())))
        #expect(host.kept.size == 200)
        host.send(.leftMouseDragged, at: CGPoint(x: 280, y: 20))
        host.send(.leftMouseUp, at: CGPoint(x: 280, y: 20))
        #expect(host.kept.size == 200)
        #expect(!handle.model.isDragging)
    }
}

/// What a view in the panel or beside it was given, and how often it was made.
@MainActor
private final class Counter {
    var made = 0
    var width: CGFloat = 0
    var isEnabled = true
}

private struct Counted: View {
    let counter: Counter
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let _ = counter.made += 1
        let _ = counter.isEnabled = isEnabled
        Color.red.onGeometryChange(for: CGFloat.self, of: \.size.width) { counter.width = $0 }
    }
}

/// A view in a window off the screen, its panel's size and whether it is open kept outside of it.
@MainActor
private final class PanelHost {
    @MainActor @Observable final class Kept {
        var size: CGFloat = 200
        var isExpanded = true
    }

    static let size = CGSize(width: 600, height: 300)

    let kept = Kept()
    let window: NSWindow

    private struct Root<Content: View>: View {
        @Bindable var kept: Kept
        let content: (Binding<CGFloat>, Binding<Bool>) -> Content

        var body: some View {
            content($kept.size, $kept.isExpanded).frame(width: PanelHost.size.width, height: PanelHost.size.height)
        }
    }

    init(@ViewBuilder content: @escaping (Binding<CGFloat>, Binding<Bool>) -> some View) {
        _ = NSApplication.shared
        window = NSWindow(
            contentRect: CGRect(origin: CGPoint(x: -3000, y: 0), size: Self.size), styleMask: [.borderless],
            backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: Root(kept: kept, content: content))
        window.showUnseen()
        for _ in 0 ..< 3 { turn() }
    }

    func close() { window.close() }

    func turn() {
        RunLoop.main.run(mode: .default, before: Date())
        window.contentView?.layoutSubtreeIfNeeded()
    }

    func settle(_ done: () -> Bool) async throws {
        let end = ContinuousClock.now + .seconds(5)
        while ContinuousClock.now < end, !done() {
            turn()
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    func edge() -> DraggablePanelHandleView? {
        func find(_ view: NSView) -> DraggablePanelHandleView? {
            view as? DraggablePanelHandleView ?? view.subviews.lazy.compactMap(find).first
        }
        return window.contentView.flatMap(find)
    }

    /// Whether VoiceOver finds an element of that identifier in the window.
    func reads(_ identifier: String) -> Bool { element(identifier) != nil }

    /// Where VoiceOver takes the element of that identifier to be.
    func frame(of identifier: String) -> CGRect? {
        (element(identifier)?.value(forKey: "accessibilityFrame") as? NSValue)?.rectValue
    }

    private func element(_ identifier: String) -> NSObject? {
        // SwiftUI's elements answer the accessibility methods without declaring them.
        func value(_ name: String, of object: NSObject) -> Any? {
            let selector = NSSelectorFromString(name)
            return object.responds(to: selector) ? object.perform(selector)?.takeUnretainedValue() : nil
        }
        func search(_ element: NSObject) -> NSObject? {
            if value("accessibilityIdentifier", of: element) as? String == identifier { return element }
            return (value("accessibilityChildren", of: element) as? [NSObject] ?? []).lazy.compactMap(search).first
        }
        // A client may also reach an element through the native views inside it.
        func views(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(views) }
        return (window.contentView.map(views) ?? []).lazy.compactMap(search).first
    }

    func handle() throws -> DraggablePanelHandleView { try #require(edge()) }

    /// What takes the pointer at a point measured from the top left.
    func view(at point: CGPoint) -> NSView? {
        window.contentView?.hitTest(CGPoint(x: point.x, y: Self.size.height - point.y))
    }

    func drag(_ handle: NSView, by steps: [CGVector]) {
        let bounds = handle.convert(handle.bounds, to: nil)
        // Off the middle, which is the arrow's.
        let start = CGPoint(x: bounds.width < bounds.height ? bounds.midX : bounds.minX + 10, y: bounds.width < bounds.height ? bounds.minY + 10 : bounds.midY)
        send(.leftMouseDown, at: start)
        for step in steps {
            send(.leftMouseDragged, at: CGPoint(x: start.x + step.dx, y: start.y - step.dy))
            turn()
        }
        send(.leftMouseUp, at: CGPoint(x: start.x + (steps.last?.dx ?? 0), y: start.y - (steps.last?.dy ?? 0)))
        turn()
    }

    func doubleClick(_ handle: NSView) {
        let bounds = handle.convert(handle.bounds, to: nil)
        let point = CGPoint(x: bounds.minX + 3, y: bounds.maxY - 3)
        for count in 1 ... 2 {
            send(.leftMouseDown, at: point, clicks: count)
            send(.leftMouseUp, at: point, clicks: count)
        }
        turn()
    }

    /// Given to the edge itself: sent to the app it would also close what another suite has open.
    func escape() -> NSEvent? {
        NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil,
            characters: "\u{1B}", charactersIgnoringModifiers: "\u{1B}", isARepeat: false, keyCode: 53
        )
    }

    func send(_ type: NSEvent.EventType, at point: CGPoint, clicks: Int = 1) {
        guard let event = NSEvent.mouseEvent(
            with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: clicks, pressure: 1
        ) else { return }
        window.sendEvent(event)
    }
}
