import SwiftUI
import Testing
@testable import NoraUI

@MainActor
@Suite("Toast")
struct ToastTests {
    private func makeCenter() -> ToastCenter {
        let center = ToastCenter()
        center.exitDelay = .milliseconds(10)
        return center
    }

    private func showing(_ center: ToastCenter, at position: ToastPosition = .bottomRight) -> [String] {
        center.stack(at: position).filter { !$0.leaving }.map { $0.options.description ?? $0.options.title ?? "" }
    }

    @Test("stacks the newest first, in the host's position unless it names one")
    func order() {
        let center = makeCenter()
        center.success("one")
        center.info("two")
        center.warning(ToastOptions(description: "three", placement: .topLeft))
        #expect(showing(center) == ["two", "one"])
        #expect(showing(center, at: .topLeft) == ["three"])
        #expect(center.stack(at: .bottomRight).first?.options.type == .info)
    }

    @Test("a string is a description, and the method sets the type")
    func options() {
        let options: ToastOptions = "Saved \(3) files"
        #expect(options.description == "Saved 3 files")
        #expect(options.title == nil)
        #expect(options.type == .default)
        #expect(options.showsCloseButton)
        #expect(!ToastOptions(hideCloseButton: true).showsCloseButton)
        #expect(!ToastOptions(closable: false).showsCloseButton)
    }

    @Test("an id already in front refreshes in place; further back it moves to the front")
    func dedupe() {
        let center = makeCenter()
        center.error(ToastOptions(description: "attempt 1", id: "network"))
        center.error(ToastOptions(description: "attempt 2", id: "network"))
        #expect(showing(center) == ["attempt 2"])
        #expect(center.stack(at: .bottomRight).first?.revision == 1)
        center.info("another")
        center.error(ToastOptions(description: "attempt 3", id: "network"))
        #expect(showing(center) == ["attempt 3", "another"])
    }

    @Test("closing calls onClose, then onRemove once it has gone")
    func closing() async throws {
        let center = makeCenter()
        var events: [String] = []
        let instance = center(ToastOptions(description: "bye", onClose: { events.append("close") }, onRemove: { events.append("remove") }))
        instance.close()
        #expect(events == ["close"])
        #expect(showing(center).isEmpty)
        for _ in 0 ..< 40 where !center.items.isEmpty {
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(events == ["close", "remove"])
        #expect(center.items.isEmpty)
    }

    @Test("dismiss closes one toast by id, or every one")
    func dismiss() {
        let center = makeCenter()
        let first = center.info("a")
        center.info("b")
        center.info(ToastOptions(description: "c", placement: .top))
        center.dismiss(first.id)
        #expect(showing(center) == ["b"])
        center.dismiss()
        #expect(showing(center).isEmpty)
        #expect(showing(center, at: .top).isEmpty)
    }

    @Test("update replaces what a toast says")
    func update() {
        let center = makeCenter()
        let instance = center.loading("Uploading")
        instance.update(ToastOptions(title: "Uploaded", type: .success))
        #expect(center.items.first?.options.title == "Uploaded")
        #expect(center.items.first?.options.type == .success)
    }

    @Test("a toast closes after its duration, held while the pointer is over its stack")
    func timer() async throws {
        let center = makeCenter()
        center.duration = .milliseconds(150)
        center.info("short")
        center.loading("stays")
        center.setPaused(true, at: .bottomRight)
        try await Task.sleep(for: .milliseconds(300))
        #expect(showing(center) == ["stays", "short"])
        center.setPaused(false, at: .bottomRight)
        for _ in 0 ..< 100 where showing(center).count > 1 { try await Task.sleep(for: .milliseconds(50)) }
        #expect(showing(center) == ["stays"])
    }

    @Test("promise shows loading, then success with the result or error with the failure")
    func promise() async throws {
        let center = makeCenter()
        let value = try await center.promise(
            { 42 },
            loading: "Loading",
            success: { "Got \($0)" },
            error: { _ in "Failed" }
        )
        #expect(value == 42)
        #expect(showing(center) == ["Got 42"])
        #expect(center.items.first { !$0.leaving }?.options.type == .success)

        struct Failure: Error {}
        await #expect(throws: Failure.self) {
            try await center.promise({ throw Failure() }, loading: "Loading", success: "Done", error: "Request failed")
        }
        #expect(showing(center) == ["Request failed", "Got 42"])
        #expect(center.items.first { !$0.leaving }?.options.type == .error)
    }

    @Test("lays a stack out as LobeHub UI does")
    func placement() {
        let collapsed = ToastMetrics.placement(index: 2, expanded: false, heights: [60, 80, 70], frontHeight: 60)
        #expect(abs(collapsed.scale - 0.9) < 0.0001)
        #expect(abs(collapsed.offset - 30) < 0.0001)
        let expanded = ToastMetrics.placement(index: 2, expanded: true, heights: [60, 80, 70], frontHeight: 60)
        #expect(expanded.offset == 164)
        #expect(expanded.scale == 1)
    }
}
