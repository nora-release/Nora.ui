import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// Toast, laid out as LobeHub UI documents it: the default toasts, actions and a custom icon,
/// promises, positions and deduplication, then how to use it and the parameters.
struct ToastExample: View {
    var body: some View {
        ExamplePage(title: "Toast", summary: "A toast notification component for displaying brief messages.") {
            ToastDefaultDemo()
            ToastActionsDemo()
            ToastPromiseDemo()
            ToastPositionDemo()
            ExampleBlock(title: "Deduplication", code: ToastCode.dedupe) {
                ToastDedupeDemo()
            }
            ToastAPIs()
        }
    }
}

/// The durations LobeHub UI's sliders step through, in milliseconds.
private let toastDurations = [1000, 2000, 3000, 4000, 5000, 7500, 10000]

private func milliseconds(_ value: Int) -> String {
    "\(value) ms"
}

private struct ToastDefaultDemo: View {
    @Environment(\.toast) private var toast
    @State private var closable = true
    @State private var duration = 5000
    @State private var placement = ToastPosition.bottomRight
    @State private var showIcon = true

    var body: some View {
        ExampleBlock(title: "Default", code: ToastCode.basic) {
            ExampleControl(name: "closable", value: $closable)
            ExampleControl(name: "duration", values: toastDurations, label: milliseconds, value: $duration)
            ExampleControl(name: "placement", values: ToastPosition.allCases, value: $placement)
            ExampleControl(name: "showIcon", value: $showIcon)
        } content: {
            Flexbox(horizontal: true, gap: 8, wrap: .wrap) {
                NoraUI.Button("Success", variant: .primary, icon: .checkmarkCircle02) {
                    show(.success, "Operation successful!", "Your changes have been saved.", .checkmarkCircle02)
                }
                NoraUI.Button("Error", icon: .cancelCircle, danger: true) {
                    show(.error, "Something went wrong!", "Please try again later.", .cancelCircle)
                }
                NoraUI.Button("Info", icon: .informationCircle) {
                    show(.info, "Information", "Here is some helpful information for you.", .informationCircle)
                }
                NoraUI.Button("Warning", icon: .notification01) {
                    show(.warning, "Warning", "Please review your settings before continuing.", .notification01)
                }
                NoraUI.Button("Loading", icon: .loading03) {
                    show(.loading, "Processing", "Please wait while we process your request...", .loading03)
                }
                NoraUI.Button("Custom") {
                    toast(ToastOptions(
                        title: "Custom Toast",
                        description: "This is a custom toast with title and description. You can customize it with various options.",
                        duration: .milliseconds(duration),
                        closable: closable,
                        placement: placement
                    ))
                }
                NoraUI.Button("Description Only") {
                    toast.info(ToastOptions(
                        description: "Web app has been updated so it needs to be reloaded.",
                        duration: .milliseconds(duration),
                        closable: closable,
                        placement: placement
                    ))
                }
                NoraUI.Button("Dismiss All", variant: .ghost) { toast.dismiss() }
            }
        }
    }

    private func show(_ type: ToastType, _ title: String, _ description: String, _ icon: Hugeicon) {
        let options = ToastOptions(
            title: title,
            description: description,
            duration: .milliseconds(duration),
            closable: closable,
            icon: showIcon ? icon : nil,
            placement: placement
        )
        switch type {
        case .success: toast.success(options)
        case .error: toast.error(options)
        case .info: toast.info(options)
        case .warning: toast.warning(options)
        case .loading: toast.loading(options)
        case .default: toast(options)
        }
    }
}

private struct ToastActionsDemo: View {
    @Environment(\.toast) private var toast
    @State private var hideCloseButton = false

    var body: some View {
        ExampleBlock(title: "Actions & Custom Icon", code: ToastCode.actions) {
            ExampleControl(name: "hideCloseButton", value: $hideCloseButton)
        } content: {
            Flexbox(horizontal: true, gap: 8, wrap: .wrap) {
                NoraUI.Button("Multiple Actions", variant: .primary, icon: .rocket01) {
                    toast(ToastOptions(
                        title: "Multiple Actions",
                        description: "Do you want to proceed with this action?",
                        hideCloseButton: hideCloseButton,
                        actions: [
                            ToastAction("Noop", variant: .text) {},
                            ToastAction("Danger", variant: .danger) { toast.error("Deleted!") },
                            ToastAction("Cancel", variant: .ghost) { toast.dismiss() },
                            ToastAction("Confirm") { toast.success("Confirmed!") },
                        ]
                    ))
                }
                NoraUI.Button("Custom Icon", icon: .aiMagic) {
                    toast(ToastOptions(
                        title: "Custom Icon",
                        description: "Using a custom icon for this toast.",
                        type: .info,
                        hideCloseButton: hideCloseButton,
                        icon: .aiMagic
                    ))
                }
                NoraUI.Button("Hide Close Button", icon: .notification01) {
                    toast(ToastOptions(
                        title: "Hidden Close Button",
                        description: "This toast has no close button but can still be dismissed by swipe.",
                        type: .warning,
                        hideCloseButton: true
                    ))
                }
                NoraUI.Button("Delete Confirm", icon: .delete02, danger: true) {
                    toast(ToastOptions(
                        title: "Delete Confirmation",
                        description: "This action cannot be undone.",
                        type: .error,
                        hideCloseButton: true,
                        icon: .delete02,
                        actions: [
                            ToastAction("Keep", variant: .secondary) { toast.dismiss() },
                            ToastAction("Delete", variant: .danger) { toast.error("Deleted!") },
                        ]
                    ))
                }
            }
        }
    }
}

private struct ToastPromiseDemo: View {
    @Environment(\.toast) private var toast
    @State private var delay = 2000
    @State private var placement = ToastPosition.bottomRight
    @State private var withDescription = true

    private struct NetworkError: LocalizedError {
        var errorDescription: String? { "Network error: Failed to fetch data" }
    }

    private func mockAPICall(succeeds: Bool, delay: Int) async throws -> String {
        try await Task.sleep(for: .milliseconds(delay))
        guard succeeds else { throw NetworkError() }
        return "Data fetched successfully!"
    }

    var body: some View {
        ExampleBlock(title: "Promise", code: ToastCode.promise) {
            ExampleControl(name: "delay", values: [500, 1000, 2000, 3000, 4000, 5000], label: milliseconds, value: $delay)
            ExampleControl(name: "placement", values: ToastPosition.allCases, value: $placement)
            ExampleControl(name: "withDescription", value: $withDescription)
        } content: {
            Flexbox(horizontal: true, gap: 8, wrap: .wrap) {
                NoraUI.Button("Promise Success", variant: .primary, icon: .checkmarkCircle02) { promiseSuccess() }
                NoraUI.Button("Promise Error", icon: .cancelCircle, danger: true) { promiseError() }
                NoraUI.Button("Multiple Promises", icon: .refresh01) { multiplePromises() }
                NoraUI.Button("Long Running Task", icon: .cloudDownload) { longRunningTask() }
                NoraUI.Button("Complex Data", icon: .database01) { complexData() }
            }
        }
    }

    private func promiseSuccess() {
        let delay = delay, described = withDescription, placement = placement
        Task {
            try? await toast.promise(
                { try await mockAPICall(succeeds: true, delay: delay) },
                loading: ToastOptions(title: "Loading", description: described ? "Fetching data from server..." : nil, placement: placement),
                success: { ToastOptions(description: described ? "Success: \($0)" : "Success", placement: placement) },
                error: { ToastOptions(description: described ? "Failed to load: \($0.localizedDescription)" : "Failed to load", placement: placement) }
            )
        }
    }

    private func promiseError() {
        let delay = delay, described = withDescription, placement = placement
        Task {
            try? await toast.promise(
                { try await mockAPICall(succeeds: false, delay: delay) },
                loading: ToastOptions(title: "Processing", description: described ? "Please wait..." : nil, placement: placement),
                success: { _ in ToastOptions(description: "Data loaded!", placement: placement) },
                error: { ToastOptions(description: described ? "Request failed: \($0.localizedDescription)" : "Request failed", placement: placement) }
            )
        }
    }

    private func multiplePromises() {
        for (index, delay) in [1500, 2000, 2500].enumerated() {
            Task {
                try? await toast.promise(
                    { try await mockAPICall(succeeds: true, delay: delay) },
                    loading: "Loading task \(index + 1)...",
                    success: "Task \(index + 1) completed!",
                    error: "Request failed"
                )
            }
        }
    }

    private func longRunningTask() {
        Task {
            try? await toast.promise(
                { try await mockAPICall(succeeds: true, delay: 4000) },
                loading: ToastOptions(title: "Processing Large File", description: "This might take a while..."),
                success: ToastOptions(title: "Process Complete", description: "All data has been successfully processed"),
                error: ToastOptions(title: "Timeout Error", description: "The operation took too long and failed")
            )
        }
    }

    private func complexData() {
        let described = withDescription
        Task {
            try? await toast.promise(
                {
                    _ = try await mockAPICall(succeeds: true, delay: 2000)
                    return (count: 42, items: ["Item 1", "Item 2", "Item 3"])
                },
                loading: "Fetching database records...",
                success: { described ? "Database query complete: found \($0.count) items" : "Database Query Complete" },
                error: { _ in "Failed to fetch" }
            )
        }
    }
}

private struct ToastPositionDemo: View {
    @Environment(\.toast) private var toast
    @State private var duration = 3000
    @State private var placement = ToastPosition.bottomRight
    @State private var toastType = ToastType.success
    @State private var withDescription = true

    var body: some View {
        ExampleBlock(title: "Position", code: ToastCode.position) {
            ExampleControl(name: "duration", values: toastDurations, label: milliseconds, value: $duration)
            ExampleControl(name: "placement", values: ToastPosition.allCases, value: $placement)
            ExampleControl(name: "toastType", values: [ToastType.success, .error, .info, .warning], value: $toastType)
            ExampleControl(name: "withDescription", value: $withDescription)
        } content: {
            Flexbox(horizontal: true, gap: 8, wrap: .wrap) {
                NoraUI.Button("Show Toast at Position", variant: .primary, icon: .location01) { showAtPosition() }
                NoraUI.Button("Show All Positions") { showAllPositions() }
            }
        }
    }

    private func showAtPosition() {
        let options = ToastOptions(
            title: "Toast at \(placement.rawValue)",
            description: withDescription ? "This toast appears at \(placement.rawValue) position" : nil,
            duration: .milliseconds(duration),
            placement: placement
        )
        switch toastType {
        case .error: toast.error(options)
        case .info: toast.info(options)
        case .warning: toast.warning(options)
        default: toast.success(options)
        }
    }

    private func showAllPositions() {
        for (index, position) in ToastPosition.allCases.enumerated() {
            Task {
                try? await Task.sleep(for: .milliseconds(index * 200))
                toast.info(ToastOptions(
                    title: "Toast #\(index + 1)",
                    description: "Position: \(position.rawValue)",
                    duration: .seconds(4),
                    placement: position
                ))
            }
        }
    }
}

private struct ToastDedupeDemo: View {
    @Environment(\.toast) private var toast
    @State private var attempt = 0

    var body: some View {
        Flexbox(horizontal: true, gap: 8, wrap: .wrap) {
            NoraUI.Button("Retry failing request", variant: .primary) {
                attempt += 1
                toast.error(ToastOptions(
                    title: "Connection refused (attempt \(attempt))",
                    description: "Check your firewall, proxy or VPN settings and try again.",
                    id: "network-error"
                ))
            }
            NoraUI.Button("Show another toast") { toast.info("Another notification") }
        }
        .frame(maxWidth: .infinity)
    }
}
