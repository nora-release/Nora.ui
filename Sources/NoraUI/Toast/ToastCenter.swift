import Observation
import SwiftUI

// After LobeHub UI's toast() and ToastHost (MIT, see LICENSE): toasts are
// shown from anywhere through a ToastCenter, each stack of them drawn by the ToastHost a window
// lays over its content.

/// One toast the center holds: what it says, where, and whether it is leaving.
struct ToastItem: Identifiable {
    let id: String
    var options: ToastOptions
    let position: ToastPosition
    /// Bumped on each refresh, so the view starts its timer again.
    var revision = 0
    var leaving = false
    /// Where a swiped toast leaves towards.
    var leavingTowards: ToastSwipeDirection?
}

/// Shows toasts: `toast.success("Saved")`, `toast.promise(…)`, `toast.dismiss()`. Newest first in
/// each position's stack.
@MainActor
@Observable
public final class ToastCenter {
    /// The center `.toastHost()` draws and `@Environment(\.toast)` gives when none is passed.
    public nonisolated static let shared = ToastCenter()

    private(set) var items: [ToastItem] = []
    /// The host's settings, which a toast takes unless it says otherwise.
    var position: ToastPosition = .bottomRight
    var duration: Duration = .seconds(5)
    /// How the bottom-right stack moves out of a floating panel's way, while one is open there.
    private(set) var dodge = ToastDodge.none
    @ObservationIgnored private var dodgeOwner: ObjectIdentifier?

    @ObservationIgnored private var timers: [String: Task<Void, Never>] = [:]
    @ObservationIgnored private var remaining: [String: Duration] = [:]
    @ObservationIgnored private var startedAt: [String: ContinuousClock.Instant] = [:]
    @ObservationIgnored private var paused: Set<ToastPosition> = []
    @ObservationIgnored private var counter = 0
    /// How long a leaving toast is kept for its animation.
    @ObservationIgnored var exitDelay: Duration = .milliseconds(400)

    public nonisolated init() {}

    /// A bottom-right floating panel says how the stack moves aside; only the panel that last did
    /// may put it back, as a closing panel can outlive the one that replaced it.
    func setDodge(_ dodge: ToastDodge, owner: AnyObject) {
        dodgeOwner = ObjectIdentifier(owner)
        if self.dodge != dodge { self.dodge = dodge }
    }

    func clearDodge(owner: AnyObject) {
        guard dodgeOwner == ObjectIdentifier(owner) else { return }
        dodgeOwner = nil
        dodge = .none
    }

    // MARK: - Showing

    /// Shows a toast with these options, of the default type unless they name one.
    @discardableResult
    public func callAsFunction(_ options: ToastOptions) -> ToastInstance {
        add(options)
    }

    @discardableResult
    public func success(_ options: ToastOptions) -> ToastInstance {
        add(options.with(type: .success))
    }

    @discardableResult
    public func error(_ options: ToastOptions) -> ToastInstance {
        add(options.with(type: .error))
    }

    @discardableResult
    public func info(_ options: ToastOptions) -> ToastInstance {
        add(options.with(type: .info))
    }

    @discardableResult
    public func warning(_ options: ToastOptions) -> ToastInstance {
        add(options.with(type: .warning))
    }

    /// A spinning toast that stays until it is closed, unless it gives a duration.
    @discardableResult
    public func loading(_ options: ToastOptions) -> ToastInstance {
        var options = options.with(type: .loading)
        options.duration = options.duration ?? .zero
        return add(options)
    }

    /// Shows a loading toast while `operation` runs, then a success toast with what it returned or
    /// an error toast with what it threw, and passes the result on.
    @discardableResult
    public func promise<T>(
        _ operation: () async throws -> T,
        loading: ToastOptions,
        success: (T) -> ToastOptions,
        error: (Error) -> ToastOptions
    ) async throws -> T {
        var loadingOptions = loading.with(type: .loading)
        loadingOptions.closable = false
        loadingOptions.duration = .zero
        let loadingToast = add(loadingOptions)
        do {
            let result = try await operation()
            loadingToast.close()
            add(success(result).with(type: .success))
            return result
        } catch let failure {
            loadingToast.close()
            add(error(failure).with(type: .error))
            throw failure
        }
    }

    /// `promise` with the same success and error toasts whatever the result.
    @discardableResult
    public func promise<T>(
        _ operation: () async throws -> T,
        loading: ToastOptions,
        success: ToastOptions,
        error: ToastOptions
    ) async throws -> T {
        try await promise(operation, loading: loading, success: { _ in success }, error: { _ in error })
    }

    /// Closes the toast with this id, or every toast.
    public func dismiss(_ id: String? = nil) {
        let ids = id.map { [$0] } ?? items.filter { !$0.leaving }.map(\.id)
        for id in ids { close(id) }
    }

    // MARK: - The stack

    @discardableResult
    private func add(_ options: ToastOptions) -> ToastInstance {
        let position = options.placement ?? self.position
        if let id = options.id, let index = items.firstIndex(where: { $0.id == id && !$0.leaving }) {
            if items[index].position == position, isFront(id, in: position) {
                items[index].options = options
                items[index].revision += 1
                startTimer(id)
                return ToastInstance(id: id, center: self)
            }
            // Further back or elsewhere: taken away unannounced, shown afresh at the front.
            cancelTimer(id)
            items.remove(at: index)
        }
        let id = options.id ?? nextID()
        items.insert(ToastItem(id: id, options: options, position: position), at: 0)
        startTimer(id)
        return ToastInstance(id: id, center: self)
    }

    func update(_ id: String, _ options: ToastOptions) {
        guard let index = items.firstIndex(where: { $0.id == id && !$0.leaving }) else { return }
        items[index].options = options
        items[index].revision += 1
    }

    func close(_ id: String, towards direction: ToastSwipeDirection? = nil) {
        guard let index = items.firstIndex(where: { $0.id == id && !$0.leaving }) else { return }
        cancelTimer(id)
        items[index].leaving = true
        items[index].leavingTowards = direction
        let item = items[index]
        item.options.onClose?()
        Task { [weak self, exitDelay] in
            try? await Task.sleep(for: exitDelay)
            self?.remove(item)
        }
    }

    private func remove(_ item: ToastItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id && $0.leaving }) else { return }
        items.remove(at: index)
        item.options.onRemove?()
    }

    /// The toasts of a position, newest first, leaving ones included.
    func stack(at position: ToastPosition) -> [ToastItem] {
        items.filter { $0.position == position }
    }

    private func isFront(_ id: String, in position: ToastPosition) -> Bool {
        stack(at: position).first { !$0.leaving }?.id == id
    }

    private func nextID() -> String {
        counter += 1
        return "toast-\(counter)"
    }

    // MARK: - Timers

    /// Holds the timers of a position's toasts while the pointer is over them.
    func setPaused(_ isPaused: Bool, at position: ToastPosition) {
        guard isPaused != paused.contains(position) else { return }
        let ids = stack(at: position).filter { !$0.leaving }.map(\.id)
        if isPaused {
            paused.insert(position)
            for id in ids { holdTimer(id) }
        } else {
            paused.remove(position)
            for id in ids { runTimer(id) }
        }
    }

    private func startTimer(_ id: String) {
        cancelTimer(id)
        guard let item = items.first(where: { $0.id == id }) else { return }
        let duration = item.options.duration ?? self.duration
        guard duration > .zero else { return }
        remaining[id] = duration
        if !paused.contains(item.position) { runTimer(id) }
    }

    private func runTimer(_ id: String) {
        guard let left = remaining[id], timers[id] == nil else { return }
        startedAt[id] = .now
        timers[id] = Task { [weak self] in
            try? await Task.sleep(for: left)
            guard !Task.isCancelled else { return }
            self?.timers[id] = nil
            self?.close(id)
        }
    }

    private func holdTimer(_ id: String) {
        guard let timer = timers.removeValue(forKey: id), let start = startedAt[id], let left = remaining[id] else { return }
        timer.cancel()
        remaining[id] = max(.zero, left - (ContinuousClock.now - start))
    }

    private func cancelTimer(_ id: String) {
        timers.removeValue(forKey: id)?.cancel()
        remaining[id] = nil
        startedAt[id] = nil
    }
}

extension EnvironmentValues {
    /// The center toasts are shown through: the one `.toastHost` was given, else the shared one.
    @Entry public var toast: ToastCenter = .shared
}
