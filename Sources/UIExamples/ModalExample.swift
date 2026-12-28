import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// Modal, laid out as LobeHub UI documents it: everyday modals, business scenarios, imperative
/// and nested modals, the layering cases, the atom parts, then the parameters.
struct ModalExample: View {
    var body: some View {
        ExamplePage(title: "Modal", summary: "A dialog over the window, with a draggable title bar, a fullscreen toggle, imperative calls and parts to compose your own.") {
            ExampleBlock(title: "Default", code: ModalCode.basic) {
                VStack(alignment: .leading, spacing: 14) {
                    ModalBasicDemo()
                    ModalCustomFooterDemo()
                    ModalNoFooterDemo()
                    ModalConfirmLoadingDemo()
                    ModalDraggableDemo()
                }
                .frame(maxWidth: 560).padding(16).frame(maxWidth: .infinity)
            }
            ExampleBlock(title: "Business Scenarios", code: ModalCode.business) {
                ModalBusinessDemo().frame(maxWidth: 600).padding(16).frame(maxWidth: .infinity)
            }
            ExampleBlock(title: "Imperative", code: ModalCode.imperative) {
                ModalImperativeDemo().frame(maxWidth: 560).padding(16).frame(maxWidth: .infinity)
            }
            ExampleBlock(title: "Nested Modals", code: ModalCode.nested) {
                ModalNestedDemo().frame(maxWidth: 560).padding(16).frame(maxWidth: .infinity)
            }
            ExampleBlock(
                title: "Layering with DropdownMenu",
                note: "When a dropdown menu stays open and a modal opens, the modal must sit above the menu.",
                code: ModalCode.overDropdown
            ) {
                ModalOverDropdownDemo().frame(maxWidth: 560).padding(16).frame(maxWidth: .infinity)
            }
            ExampleBlock(
                title: "Layering — DropdownMenu inside Modal",
                note: "A dropdown opened from inside a modal must sit above the modal.",
                code: ModalCode.dropdownInside
            ) {
                ModalDropdownInsideDemo().frame(maxWidth: 560).padding(16).frame(maxWidth: .infinity)
            }
            ExampleBlock(title: "Atom Components", code: ModalCode.atoms) {
                ModalAtomsDemo().frame(maxWidth: 560).padding(16).frame(maxWidth: .infinity)
            }
            ModalAPIs()
        }
    }
}

// MARK: Default

private struct ModalLink: View {
    let title: String
    let action: () -> Void

    var body: some View {
        SwiftUI.Button(title, action: action)
            .buttonStyle(.plain)
            .font(.app(size: 14))
            .foregroundStyle(Color.themed { $0.content.primary })
            .onHover { inside in if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() } }
    }
}

private struct ModalBasicDemo: View {
    @State private var open = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            SwiftUI.Text("Q1 Product Roadmap · Last edited 2 hours ago ·").font(.app(size: 14)).foregroundStyle(.textSecondary)
            ModalLink(title: "Preview") { open = true }
        }
        Modal(open: open, title: "Q1 Product Roadmap", onOk: { open = false }, onCancel: { open = false }) {
            VStack(alignment: .leading, spacing: 12) {
                SwiftUI.Text("Key initiatives and milestones planned for Q1. All teams should align deliverables to the timelines specified below.")
                    .foregroundStyle(.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(["Ship new onboarding flow", "Integrate analytics dashboard", "Beta launch of AI assistant", "Public API v2 docs"], id: \.self) { item in
                    HStack(spacing: 10) {
                        Circle().fill(Color.themed { $0.content.primary }).frame(width: 6, height: 6).opacity(0.7)
                        SwiftUI.Text(item)
                    }
                }
            }
            .font(.app(size: 14))
        }
    }
}

private struct ModalCustomFooterDemo: View {
    @State private var open = false
    @State private var agreed = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Checkbox(isOn: $agreed)
            SwiftUI.Text("I agree to the").font(.app(size: 14)).foregroundStyle(.textSecondary)
            ModalLink(title: "Terms of Service") { open = true }
            SwiftUI.Text("and").font(.app(size: 14)).foregroundStyle(.textSecondary)
            ModalLink(title: "Privacy Policy") { open = true }
        }
        Modal(open: open, title: "Terms of Service", okText: "I Agree", onOk: { open = false }, onCancel: { open = false }) {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(Self.clauses.enumerated()), id: \.offset) { index, clause in
                    SwiftUI.Text("\(index + 1). \(clause)")
                        .font(.app(size: 13)).foregroundStyle(.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        } footer: { buttons in
            NoraUI.Button("Decline") { open = false }
            buttons.ok
        }
    }

    private static let clauses = [
        "You must be at least 13 years old to use this service.",
        "You are responsible for maintaining the confidentiality of your account.",
        "We reserve the right to terminate accounts that violate our policies.",
        "All data is processed in accordance with our Privacy Policy.",
    ]
}

private struct ModalNoFooterDemo: View {
    @State private var open = false

    var body: some View {
        SwiftUI.Button { open = true } label: {
            HStack(spacing: 10) {
                SwiftUI.Text("🎉").font(.app(size: 16))
                (SwiftUI.Text("What's new in v2.4").bold() + SwiftUI.Text(" — Draggable modals, fullscreen support & more"))
                    .font(.app(size: 13)).foregroundStyle(.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Tag("New", color: .orange)
            }
            .padding(.vertical, 8).padding(.horizontal, 12)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color.themed { $0.status.warning }.opacity(0.1)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        Modal(open: open, title: "Release Notes · v2.4.0", noFooter: true, onCancel: { open = false }) {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(Self.notes, id: \.2) { label, color, text in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Tag(label, color: color)
                        SwiftUI.Text(text).font(.app(size: 13))
                    }
                }
            }
        }
    }

    private static let notes: [(String, TagColor, String)] = [
        ("New", .green, "Draggable modal with smooth spring animations."),
        ("New", .green, "Fullscreen toggle for large content modals."),
        ("Improved", .blue, "Footer builder now gets the OK and Cancel buttons."),
        ("Fixed", .red, "Prevent scroll bleed-through when modal is open."),
    ]
}

private struct ModalConfirmLoadingDemo: View {
    @State private var open = false
    @State private var confirmLoading = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                SwiftUI.Text(verbatim: "https://api.example.com/v2/sync")
                    .font(.app(size: 13))
                    .padding(.vertical, 6).padding(.horizontal, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.themed { $0.content.controlBackground }))
                NoraUI.Button("Sync now", variant: .primary) { open = true }
            }
            SwiftUI.Text("Last synced 3 minutes ago").font(.app(size: 12)).foregroundStyle(.textTertiary)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.themed { $0.content.surface }))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.themed { $0.label.separator }))
        Modal(open: open, title: "Sync to Cloud", okText: "Start Sync", confirmLoading: confirmLoading, onOk: sync, onCancel: { open = false }) {
            (SwiftUI.Text("This will upload all local changes to the cloud. Sync may take a few seconds. Click ")
                + SwiftUI.Text("Start Sync").bold() + SwiftUI.Text(" to proceed."))
                .font(.app(size: 14)).foregroundStyle(.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func sync() {
        confirmLoading = true
        Task {
            try? await Task.sleep(for: .seconds(2))
            confirmLoading = false
            open = false
        }
    }
}

private struct ModalDraggableDemo: View {
    @State private var open = false

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(["index.ts", "modal.tsx", "style.ts"].enumerated()), id: \.offset) { index, tab in
                SwiftUI.Text(tab)
                    .font(.app(size: 12))
                    .opacity(index == 1 ? 1 : 0.5)
                    .padding(.vertical, 6).padding(.horizontal, 14)
                    .background(index == 1 ? Color.themed { $0.content.surface } : .clear)
                    .overlay(alignment: .trailing) { Rectangle().fill(Color.themed { $0.label.separator }).frame(width: 1) }
            }
            Spacer()
            NoraUI.Button("Refs", variant: .link, size: .small) { open = true }.padding(.horizontal, 6)
        }
        .background(Color.themed { $0.content.controlBackground })
        .clipShape(RoundedRectangle(cornerRadius: 8))
        Modal(open: open, title: "Quick Reference", draggable: true, onOk: { open = false }, onCancel: { open = false }) {
            VStack(alignment: .leading, spacing: 8) {
                SwiftUI.Text("Drag the title bar to reposition this modal freely.").font(.app(size: 12)).foregroundStyle(.textTertiary)
                SwiftUI.Text("@Environment(\\.modal) var modal\n\nmodal.create { MyContent() }")
                    .font(.system(size: 12, design: .monospaced))
                    .padding(.vertical, 12).padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.themed { $0.content.controlBackground }))
            }
        }
    }
}

// MARK: Business scenarios

private struct ModalBusinessDemo: View {
    @State private var center = ModalCenter()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ModalShareDemo()
            ModalConfigDemo()
            ModalProfileDemo()
            ModalFiltersDemo()
            ModalDangerDemo()
            ModalUnsavedDemo()
        }
        .modalHost(center)
    }
}

private struct ModalShareDemo: View {
    @State private var open = false

    var body: some View {
        HStack(spacing: 8) {
            SwiftUI.Text("Design System · v2.4").font(.app(size: 13, weight: .medium)).frame(maxWidth: .infinity, alignment: .leading)
            Tooltip("Copy link") {
                NoraUI.Button("Share", size: .small, icon: .share08) { open = true }
            }
        }
        .padding(.vertical, 6).padding(.horizontal, 10)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.themed { $0.content.controlBackground }))
        Modal(
            open: open, title: "Share Preview", width: .capped(1024, fraction: 0.9), height: .fraction(0.7),
            noFooter: true, allowFullscreen: true, contentPadding: EdgeInsets(), onCancel: { open = false }
        ) {
            SwiftUI.Text("Live preview renders here")
                .foregroundStyle(.textTertiary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.themed { $0.content.controlBackground })
        }
    }
}

private struct ModalConfigDemo: View {
    @State private var open = false

    var body: some View {
        SwiftUI.Button { open = true } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    SwiftUI.Text("MCP Server").font(.app(size: 14, weight: .medium))
                    SwiftUI.Text(verbatim: "local-mcp · http://localhost:3100").font(.app(size: 12)).foregroundStyle(.textTertiary)
                }
                Spacer()
                Tag("Connected", color: .green)
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        Modal(open: open, title: "MCP Server Settings", width: 600, okText: "Save", onOk: { open = false }, onCancel: { open = false }) {
            VStack(spacing: 16) {
                ForEach(Self.rows, id: \.0) { label, value in
                    HStack {
                        SwiftUI.Text(label).font(.app(size: 13)).foregroundStyle(.textSecondary)
                        Spacer()
                        SwiftUI.Text(value).font(.app(size: 13, weight: .medium))
                    }
                }
            }
        }
    }

    private static let rows = [
        ("Server Name", "local-mcp"), ("Endpoint", "http://localhost:3100"),
        ("Status", "Connected"), ("Protocol", "MCP v1.2"),
    ]
}

private struct ModalProfileDemo: View {
    @State private var open = false
    @State private var loading = false
    @State private var name = ""

    var body: some View {
        HStack(spacing: 12) {
            Avatar("?", size: 36, background: Color.themed { $0.content.primary })
            VStack(alignment: .leading, spacing: 1) {
                SwiftUI.Text("Complete your profile").font(.app(size: 14, weight: .semibold))
                SwiftUI.Text("Set a display name and avatar to personalize your workspace").font(.app(size: 12)).foregroundStyle(.textTertiary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            NoraUI.Button("Set up", variant: .primary, size: .small) { open = true }
        }
        .padding(.vertical, 12).padding(.horizontal, 16)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.themed { $0.content.primary }.opacity(0.08)))
        Modal(
            open: open, width: 640, okText: "Get Started", cancelHidden: true, confirmLoading: loading,
            closable: false, maskClosable: false, keyboard: false, onOk: start
        ) {
            VStack(alignment: .leading, spacing: 16) {
                SwiftUI.Text("Welcome! Set up your profile").font(.app(size: 20, weight: .bold))
                SwiftUI.Text("Choose a display name to get started.").font(.app(size: 14)).foregroundStyle(.textSecondary)
                Input(value: $name, placeholder: "Display Name", size: .large)
            }
            .padding(.vertical, 8)
        }
    }

    private func start() {
        loading = true
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            loading = false
            open = false
        }
    }
}

private struct ModalFiltersDemo: View {
    @State private var open = false

    var body: some View {
        HStack(spacing: 6) {
            SwiftUI.Text("Filters:").font(.app(size: 12)).foregroundStyle(.textTertiary)
            ForEach(["Status: All", "Assignee: Any", "Priority: High"], id: \.self) { Tag($0) }
            SwiftUI.Button("+ Advanced") { open = true }
                .buttonStyle(.plain).font(.app(size: 12))
                .foregroundStyle(Color.themed { $0.content.primary })
        }
        Modal(open: open, title: "Advanced Filters", onOk: { open = false }, onCancel: { open = false }) {
            VStack(alignment: .leading, spacing: 8) {
                SwiftUI.Text("COMPONENTS").font(.app(size: 12, weight: .semibold)).foregroundStyle(.textTertiary)
                HStack(spacing: 8) {
                    Tooltip("Filter by assignee") { NoraUI.Button("Assignee", size: .small) {} }
                    Popover {
                        SwiftUI.Text("Pick a status").font(.app(size: 14))
                    } label: {
                        NoraUI.Button("Status", size: .small) {}
                    }
                    Select(options: Self.people, defaultValue: "lucy", size: .small).frame(width: 120)
                }
            }
            .frame(minHeight: 120, alignment: .top)
        }
    }

    private static let people: SelectOptions<String> = [
        .option("Jack", value: "jack"), .option("Lucy", value: "lucy"),
        .option("Disabled", value: "disabled", disabled: true),
    ]
}

private struct ModalDangerDemo: View {
    @Environment(\.modal) private var modal

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Icon(.alert02, size: 13, color: Color.themed { $0.status.error })
                SwiftUI.Text("Danger Zone").font(.app(size: 12, weight: .semibold)).foregroundStyle(Color.themed { $0.status.error })
                Spacer()
            }
            .padding(.vertical, 8).padding(.horizontal, 14)
            .overlay(alignment: .bottom) { Rectangle().fill(Color.themed { $0.status.error }.opacity(0.3)).frame(height: 1) }
            row(title: "Delete Account", detail: "Permanently remove your account and all data", button: "Delete", danger: true) {
                modal.confirm(
                    title: "Delete Account",
                    content: "This action cannot be undone. Your account and all data will be permanently deleted.",
                    okText: "Delete Account", okDanger: true,
                    onOk: { try? await Task.sleep(for: .seconds(1)) }
                )
            }
            Rectangle().fill(Color.themed { $0.status.error }.opacity(0.3)).frame(height: 1)
            row(title: "Apply .gitignore Filter", detail: "Exclude 12 tracked files from future commits", button: "Apply", danger: false) {
                modal.confirm(
                    title: "Apply .gitignore Filter",
                    content: "Are you sure? 12 tracked files will be excluded from future commits.",
                    okText: "Apply Filter"
                )
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.themed { $0.status.error }.opacity(0.3)))
    }

    private func row(title: String, detail: String, button: String, danger: Bool, action: @escaping () -> Void) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                SwiftUI.Text(title).font(.app(size: 13, weight: .medium))
                SwiftUI.Text(detail).font(.app(size: 12)).foregroundStyle(.textTertiary)
            }
            Spacer()
            NoraUI.Button(button, size: .small, danger: danger, action: action)
        }
        .padding(.vertical, 10).padding(.horizontal, 14)
    }
}

private struct ModalUnsavedDemo: View {
    @State private var open = false
    @State private var text = ""
    @State private var hasChanges = false

    var body: some View {
        HStack(spacing: 10) {
            Icon(.file01, size: 16, color: .textSecondary)
            VStack(alignment: .leading, spacing: 1) {
                SwiftUI.Text("System Prompt").font(.app(size: 14, weight: .medium))
                SwiftUI.Text("Last edited 2 hours ago").font(.app(size: 12)).foregroundStyle(.textTertiary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            NoraUI.Button("Edit", size: .small) { open = true }
        }
        .padding(.vertical, 10).padding(.horizontal, 14)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.themed { $0.content.controlBackground }))
        Modal(
            open: open, title: "Edit System Prompt", width: 560, okText: hasChanges ? "Save" : "Done",
            cancelText: "Discard", cancelHidden: !hasChanges, closable: !hasChanges,
            maskClosable: !hasChanges, keyboard: !hasChanges, onOk: close, onCancel: close
        ) {
            VStack(alignment: .leading, spacing: 12) {
                TextArea(value: $text, placeholder: "Type your system prompt here...", autoSize: .rows(min: 5, max: 5))
                if hasChanges {
                    SwiftUI.Text("Unsaved changes — click backdrop to see deny animation")
                        .font(.app(size: 12)).foregroundStyle(Color.themed { $0.status.warning })
                }
            }
            .onChange(of: text) { if !hasChanges { hasChanges = true } }
        }
    }

    private func close() {
        hasChanges = false
        text = ""
        open = false
    }
}

// MARK: Imperative and nested

private struct ModalImperativeDemo: View {
    @State private var center = ModalCenter()
    @State private var running = false

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle().fill(running ? Color.themed { $0.status.warning }.opacity(0.12) : Color.themed { $0.content.controlBackground })
                if running {
                    Icon(.loading03, size: 15, color: Color.themed { $0.status.warning }, spin: true)
                } else {
                    SwiftUI.Text("🤖").font(.app(size: 15))
                }
            }
            .frame(width: 32, height: 32)
            .animation(.easeOut(duration: 0.3), value: running)
            VStack(alignment: .leading, spacing: 2) {
                SwiftUI.Text("Summarize Documents").font(.app(size: 14, weight: .medium))
                SwiftUI.Text(running ? "Running…" : "Ready · title updates when task completes").font(.app(size: 12)).foregroundStyle(.textTertiary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Tag("Imperative")
            NoraUI.Button("Run", variant: .primary, size: .small, disabled: running, action: run)
        }
        .modalHost(center)
    }

    private func run() {
        running = true
        let instance = center.create(title: "AI Task · Running…") { ModalTaskContent() }
        Task {
            try? await Task.sleep(for: .milliseconds(1200))
            instance.update(title: "AI Task · Completed ✓")
            try? await Task.sleep(for: .milliseconds(200))
            running = false
        }
    }
}

private struct ModalTaskContent: View {
    @Environment(\.modalContext) private var modal

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                SwiftUI.Text("OUTPUT").font(.app(size: 12, weight: .semibold)).foregroundStyle(.textTertiary)
                SwiftUI.Text("Summarized 3 documents · Identified 12 action items · Generated report in 4.2s")
                    .font(.app(size: 13)).lineSpacing(4)
                    .padding(.vertical, 10).padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.themed { $0.content.controlBackground }))
            }
            VStack(alignment: .leading, spacing: 6) {
                ForEach(["Fetched context from knowledge base", "Parsed document structure", "Ran summarization model", "Formatted output as Markdown"], id: \.self) { step in
                    HStack(spacing: 8) {
                        Icon(.checkmarkCircle02, size: 14, color: Color.themed { $0.status.success })
                        SwiftUI.Text(step).font(.app(size: 13))
                    }
                }
            }
            HStack(spacing: 8) {
                Spacer()
                NoraUI.Button("Dismiss", icon: .cancelCircle) { modal.close() }
                NoraUI.Button("View Report", variant: .primary) { modal.close() }
            }
        }
    }
}

private struct ModalNestedDemo: View {
    @State private var center = ModalCenter()

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                SwiftUI.Text("Nested Modal Stacking").font(.app(size: 14, weight: .medium))
                SwiftUI.Text("create → confirm — verify overlay order").font(.app(size: 12)).foregroundStyle(.textTertiary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            NoraUI.Button("Open", variant: .primary) {
                center.create(title: "Edit document", width: 480) { ModalNestedBody() }
            }
        }
        .modalHost(center)
    }
}

private struct ModalNestedBody: View {
    @Environment(\.modalContext) private var modal
    @Environment(\.modal) private var modals

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            (SwiftUI.Text("Trigger a nested ") + SwiftUI.Text("confirm").font(.system(size: 12, design: .monospaced))
                + SwiftUI.Text(" from within this modal. The nested overlay must stack above the parent, not beneath it."))
                .font(.app(size: 13)).lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Spacer()
                NoraUI.Button("Cancel") { modal.close() }
                NoraUI.Button("Discard…", variant: .primary, danger: true) {
                    let parent = modal
                    modals.confirm(
                        title: "Discard changes?",
                        content: "Discarding will lose unsaved changes. The confirm overlay should sit above this modal.",
                        okText: "Discard", cancelText: "Keep editing", okDanger: true,
                        onOk: { parent.close() }
                    )
                }
            }
        }
    }
}

// MARK: Layering

private struct ModalOverDropdownDemo: View {
    @State private var menuOpen = false
    @State private var modalOpen = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                SwiftUI.Text("Layering: Modal vs DropdownMenu").font(.app(size: 14, weight: .medium))
                SwiftUI.Text("Open the dropdown, then click \"Open Modal\". Both should remain up. Expected: the modal sits above the dropdown.")
                    .font(.app(size: 12)).foregroundStyle(.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            DropdownMenu(items: [
                DropdownMenuItem(key: "open", label: "Open Modal (keep menu open)", closeOnClick: false) { modalOpen = true },
                DropdownMenuItem(key: "stay", label: "Stay here", closeOnClick: false),
            ], open: $menuOpen) {
                NoraUI.Button("Open Dropdown") {}
            }
            ModalRoot(open: modalOpen, onOpenChange: { if !$0 { modalOpen = false } }, width: 420) {
                ModalHeader {
                    ModalTitle("Modal from Dropdown")
                    ModalClose()
                }
                ModalContent {
                    SwiftUI.Text("If you can read this, the modal is on top. If the dropdown menu covers this content, the layering is broken.")
                        .font(.app(size: 14)).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

private struct ModalDropdownInsideDemo: View {
    @State private var modalOpen = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                SwiftUI.Text("Layering: DropdownMenu inside Modal").font(.app(size: 14, weight: .medium))
                SwiftUI.Text("Open the modal, then click its \"Open Dropdown\" button. Expected: the dropdown sits above the modal.")
                    .font(.app(size: 12)).foregroundStyle(.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            NoraUI.Button("Open Modal") { modalOpen = true }
            ModalRoot(open: modalOpen, onOpenChange: { if !$0 { modalOpen = false } }, width: 420) {
                ModalHeader {
                    ModalTitle("Modal with inner Dropdown")
                    ModalClose()
                }
                ModalContent {
                    VStack(alignment: .leading, spacing: 12) {
                        SwiftUI.Text("Click the button below to open a dropdown inside this modal.").font(.app(size: 14))
                        DropdownMenu(items: [
                            DropdownMenuItem(key: "a", label: "Item A"),
                            DropdownMenuItem(key: "b", label: "Item B"),
                            DropdownMenuItem(key: "c", label: "Item C"),
                        ]) {
                            NoraUI.Button("Open Dropdown") {}
                        }
                    }
                }
            }
        }
    }
}

// MARK: Atoms

private struct ModalAtomsDemo: View {
    @State private var open = false
    @State private var prefs: [String: Bool] = ["mention": true, "task": true, "digest": false]

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                SwiftUI.Text("Notification Preferences").font(.app(size: 14, weight: .medium))
                SwiftUI.Text("\(prefs.values.filter { $0 }.count) of \(Self.items.count) channels enabled")
                    .font(.app(size: 12)).foregroundStyle(.textTertiary)
            }
            Spacer()
            NoraUI.Button("Configure", size: .small) { open = true }
        }
        ModalRoot(open: open, onOpenChange: { if !$0 { open = false } }, width: 480) {
            ModalHeader {
                ModalTitle("Notification Preferences")
                ModalClose()
            }
            ModalContent {
                VStack(spacing: 0) {
                    ForEach(Array(Self.items.enumerated()), id: \.element.key) { index, item in
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                SwiftUI.Text(item.label).font(.app(size: 14, weight: .medium))
                                SwiftUI.Text(item.desc).font(.app(size: 12)).foregroundStyle(.textTertiary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            Switch(isOn: binding(item.key), size: .small)
                        }
                        .padding(.vertical, 12)
                        .overlay(alignment: .bottom) {
                            if index < Self.items.count - 1 {
                                Rectangle().fill(Color.themed { $0.label.separator }).frame(height: 1)
                            }
                        }
                    }
                }
            }
            ModalFooter {
                ModalClose { NoraUI.Button("Cancel") {} }
                NoraUI.Button("Save Preferences", variant: .primary) { open = false }
            }
        }
    }

    private func binding(_ key: String) -> Binding<Bool> {
        Binding { prefs[key] ?? false } set: { prefs[key] = $0 }
    }

    private static let items = [
        (key: "mention", label: "New mentions & replies", desc: "When someone @mentions you"),
        (key: "task", label: "Task assignments", desc: "When a task is assigned to you"),
        (key: "digest", label: "Weekly digest", desc: "Summary of activity every Monday"),
    ]
}

// MARK: APIs

/// Modal's parameters, the imperative calls and the parts, as LobeHub UI's documentation lists them.
private struct ModalAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            heading("Modal")
            APITable(rows: [
                .init(property: "open", description: "Whether it shows", type: "Bool", defaultValue: "-"),
                .init(property: "title", description: "The title bar's title", type: "String?", defaultValue: "-"),
                .init(property: "width", description: "Its width, never wider than the window less 32", type: "WindowLength?", defaultValue: "520"),
                .init(property: "height", description: "Its height; the body takes what is left", type: "WindowLength?", defaultValue: "-"),
                .init(property: "okText", description: "The OK button's label", type: "String", defaultValue: "\"OK\""),
                .init(property: "cancelText", description: "The Cancel button's label", type: "String", defaultValue: "\"Cancel\""),
                .init(property: "cancelHidden", description: "Leaves the Cancel button out", type: "Bool", defaultValue: "false"),
                .init(property: "okDanger", description: "The OK button is red", type: "Bool", defaultValue: "false"),
                .init(property: "okDisabled", description: "The OK button cannot be used", type: "Bool", defaultValue: "false"),
                .init(property: "confirmLoading", description: "The OK button spins", type: "Bool", defaultValue: "false"),
                .init(property: "noFooter", description: "Leaves the footer out", type: "Bool", defaultValue: "false"),
                .init(property: "footer", description: "A footer of your own, given the OK and Cancel buttons", type: "(ModalFooterButtons) -> some View", defaultValue: "-"),
                .init(property: "footerVariant", description: "The footer on a tinted band, or plain", type: "ModalFooterVariant", defaultValue: ".filled"),
                .init(property: "closable", description: "Shows the close button", type: "Bool", defaultValue: "true"),
                .init(property: "closeIcon", description: "The close button's icon", type: "Hugeicon?", defaultValue: "-"),
                .init(property: "mask", description: "Tints the window behind it", type: "Bool", defaultValue: "true"),
                .init(property: "maskClosable", description: "A click outside closes it; else it shakes", type: "Bool", defaultValue: "true"),
                .init(property: "keyboard", description: "Escape closes it", type: "Bool", defaultValue: "true"),
                .init(property: "draggable", description: "The title bar moves it", type: "Bool", defaultValue: "true"),
                .init(property: "allowFullscreen", description: "Shows a button that fills the window with it", type: "Bool", defaultValue: "false"),
                .init(property: "loading", description: "A spinner in place of the body", type: "Bool", defaultValue: "false"),
                .init(property: "contentPadding", description: "The body's padding", type: "EdgeInsets?", defaultValue: "-"),
                .init(property: "onOk", description: "The OK button", type: "(() -> Void)?", defaultValue: "-"),
                .init(property: "onCancel", description: "Asked to close it", type: "(() -> Void)?", defaultValue: "-"),
                .init(property: "afterClose", description: "Called once it has faded out", type: "(() -> Void)?", defaultValue: "-"),
                .init(property: "afterOpenChange", description: "Called once it has grown in or faded out", type: "((Bool) -> Void)?", defaultValue: "-"),
            ])
            heading("modal.create")
            note("Lay .modalHost() over the window once; @Environment(\\.modal) then opens modals from code. A ModalCenter() of your own, passed to .modalHost, keeps its own stack.")
            APITable(rows: [
                .init(property: "title", description: "Modal title", type: "String?", defaultValue: "-"),
                .init(property: "content", description: "Modal body", type: "() -> some View", defaultValue: "-"),
                .init(property: "footer", description: "Custom footer", type: "() -> some View", defaultValue: "-"),
                .init(property: "footerVariant", description: "The footer on a tinted band, or plain", type: "ModalFooterVariant", defaultValue: ".filled"),
                .init(property: "width", description: "Modal width", type: "WindowLength?", defaultValue: "-"),
                .init(property: "maskClosable", description: "Close on a click outside", type: "Bool", defaultValue: "true"),
                .init(property: "onOpenChange", description: "Called when it opens or closes", type: "((Bool) -> Void)?", defaultValue: "-"),
                .init(property: "onOpenChangeComplete", description: "Called after it has grown in or faded out", type: "((Bool) -> Void)?", defaultValue: "-"),
            ])
            heading("ModalInstance")
            APITable(rows: [
                .init(property: "close()", description: "Fades it out", type: "-", defaultValue: "-"),
                .init(property: "destroy()", description: "Takes it away at once", type: "-", defaultValue: "-"),
                .init(property: "update(title:width:)", description: "Changes its title or width", type: "-", defaultValue: "-"),
                .init(property: "setCanDismissByClickOutside(_:)", description: "Lets a click outside close it, or not", type: "-", defaultValue: "-"),
            ])
            heading("modal.confirm")
            APITable(rows: [
                .init(property: "title", description: "Dialog title", type: "String?", defaultValue: "-"),
                .init(property: "content", description: "Dialog body", type: "String?", defaultValue: "-"),
                .init(property: "okText", description: "OK button label", type: "String", defaultValue: "\"OK\""),
                .init(property: "cancelText", description: "Cancel button label", type: "String", defaultValue: "\"Cancel\""),
                .init(property: "cancelHidden", description: "Leaves out the Cancel button, for a notice with only an OK", type: "Bool", defaultValue: "false"),
                .init(property: "okDanger", description: "The OK button is red", type: "Bool", defaultValue: "false"),
                .init(property: "onOk", description: "OK; one that awaits keeps the button spinning until it is done", type: "(() async -> Void)?", defaultValue: "-"),
                .init(property: "onCancel", description: "Cancel", type: "(() -> Void)?", defaultValue: "-"),
            ])
            heading("Atom Components")
            APITable(rows: [
                .init(property: "ModalRoot", description: "The modal: open, onOpenChange, width, height, mask, maskClosable, keyboard, draggable", type: "View", defaultValue: "-"),
                .init(property: "ModalHeader", description: "The title row; it drags a draggable modal", type: "View", defaultValue: "-"),
                .init(property: "ModalTitle", description: "The title", type: "View", defaultValue: "-"),
                .init(property: "ModalContent", description: "The body, scrolling once the window is too short", type: "View", defaultValue: "-"),
                .init(property: "ModalFooter", description: "The buttons row: .filled or .borderless", type: "View", defaultValue: "-"),
                .init(property: "ModalClose", description: "A × button, or around a view of your own", type: "View", defaultValue: "-"),
            ])
            note("@Environment(\\.modalContext) inside a modal gives close() and setCanDismissByClickOutside(_:).")
        }
    }

    private func heading(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }

    private func note(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 12)).foregroundStyle(.textTertiary).fixedSize(horizontal: false, vertical: true)
    }
}
