import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// Popover, laid out as LobeHub UI documents it: the playground, the group, the header, the
/// placements, a menu inside, hover-only, controlled, context and the tooltip cases, then the
/// parameters.
struct PopoverExample: View {
    @State private var arrow = true
    @State private var content = "This is the popover content"
    @State private var disabled = false
    @State private var placement = Placement.top
    @State private var trigger = PopoverTrigger.hover

    var body: some View {
        ExamplePage(title: "Popover", summary: "A floating card that displays additional content when triggered by hover or click.") {
            ExampleBlock(title: "Default", code: PopoverCode.playground(arrow: arrow, content: content, disabled: disabled, placement: placement, trigger: trigger)) {
                ExampleControl(name: "arrow", value: $arrow)
                ExampleTextControl(name: "content", value: $content)
                ExampleControl(name: "disabled", value: $disabled)
                ExampleControl(name: "placement", values: Placement.allCases, value: $placement)
                ExampleControl(name: "trigger", values: [PopoverTrigger.hover, .click], value: $trigger)
            } content: {
                VStack(spacing: 16) {
                    HStack(spacing: 12) {
                        Icon(.slidersHorizontal, size: 20, color: Color.themed { $0.content.primary })
                        SwiftUI.Text("Interactive Playground").font(.app(size: 15, weight: .semibold))
                        Tag("Customizable", color: .blue)
                    }
                    SwiftUI.Text("Use the controls panel on the right to customize the popover properties")
                        .font(.app(size: 13)).foregroundStyle(.textTertiary)
                    Popover(content, trigger: trigger, placement: placement, arrow: arrow, disabled: disabled) {
                        NoraUI.Button(trigger == .hover ? "Hover me" : "Click me", variant: .primary, size: .large, icon: .slidersHorizontal) {}
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 220)
            }
            ExampleBlock(
                title: "Popover Group (Singleton)",
                note: "Wrap multiple popovers in PopoverGroup to share a single floating card. When you hover different triggers, the card only updates its anchor and content.",
                code: PopoverCode.group
            ) {
                PopoverGroupDemo().frame(maxWidth: .infinity, alignment: .leading)
            }
            ExampleBlock(
                title: "Header Navigation",
                note: "A typical use case: navigation menus, notification panel, and user dropdown in a header.",
                code: PopoverCode.header
            ) {
                PopoverHeaderDemo()
            }
            ExampleBlock(title: "Placement", note: "Popover supports 12 placement positions arranged in a visual grid layout.", code: PopoverCode.placement) {
                PopoverPlacementDemo()
            }
            ExampleBlock(title: "Dropdown Menu", code: PopoverCode.dropdown) {
                PopoverDropdownDemo().frame(maxWidth: .infinity).padding(.vertical, 32)
            }
            ExampleBlock(
                title: "Hover-only (no click pin)",
                note: "trigger: .hover must not pin open after a click on the trigger. Hover to open, click the trigger, then move away: the card should close on mouse leave.",
                code: PopoverCode.hoverOnly
            ) {
                PopoverHoverOnlyDemo()
            }
            ExampleBlock(
                title: "Controlled Mode",
                note: "Use open for confirmation dialogs, inline editing, and external control.",
                code: PopoverCode.controlled
            ) {
                PopoverControlledDemo().frame(maxWidth: .infinity).padding(.vertical, 32)
            }
            ExampleBlock(
                title: "Context (Imperative)",
                note: "Popover provides an internal context so that content can close the current popover without switching to controlled mode.",
                code: PopoverCode.context
            ) {
                Popover(trigger: .click, placement: .bottom) {
                    PopoverContextContent()
                } label: {
                    NoraUI.Button("Show Context Demo", variant: .primary, size: .large, icon: .codeSquare) {}
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
            }
            ExampleBlock(
                title: "Tooltip Inside Popover",
                note: "Tooltips work inside a popover: they open above its card.",
                code: PopoverCode.tooltipInside
            ) {
                PopoverTooltipInsideDemo().frame(maxWidth: .infinity, minHeight: 200)
            }
            ExampleBlock(
                title: "Tooltip Hover Stay",
                note: "Hovering a tooltip inside a hover popover should not close the popover.",
                code: PopoverCode.tooltipStay
            ) {
                PopoverTooltipStayDemo().frame(maxWidth: .infinity, minHeight: 200)
            }
            ExampleBlock(
                title: "Popover wrapping Tooltip (Edge Case)",
                note: "The popover's trigger is a tooltip-wrapped button. Hover shows the tooltip; click opens the popover.",
                code: PopoverCode.wrapping
            ) {
                Popover(trigger: .click, placement: .bottom, arrow: true) {
                    PopoverNote(title: "Popover wrapping Tooltip", text: "The trigger is a button wrapped by Tooltip. Tooltip shows on hover; click opens this popover.")
                } label: {
                    Tooltip("Hover: tooltip · Click: popover") {
                        NoraUI.Button("Hover for tooltip / Click for popover", variant: .primary, size: .large, icon: .helpCircle) {}
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 160)
            }
            ExampleBlock(
                title: "Popover wrapping Tooltip in Group (Edge Case)",
                note: "Same as above, but with TooltipGroup. Hovering between buttons moves the shared tooltip; clicking opens each button's own popover.",
                code: PopoverCode.wrappingGroup
            ) {
                PopoverWrappingGroupDemo().frame(maxWidth: .infinity, minHeight: 160)
            }
            PopoverAPIs()
        }
    }
}

/// A title and a muted paragraph, as most of LobeHub UI's popover demos fill the card.
private struct PopoverNote: View {
    let title: String
    let text: String
    var width: CGFloat = 260

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SwiftUI.Text(title).font(.app(size: 15, weight: .semibold))
            SwiftUI.Text(text).font(.app(size: 13)).foregroundStyle(.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .frame(width: width, alignment: .leading)
    }
}

private struct PopoverGroupDemo: View {
    var body: some View {
        PopoverGroup {
            HStack(spacing: 4) {
                item("Dashboard", icon: .dashboardSquare01, tone: Color.themed { $0.status.success }, tag: nil, width: 280,
                     text: "Get a comprehensive overview of your activity with quick actions and real-time metrics.")
                item("Analytics", icon: .analytics01, tone: Color.themed { $0.content.primary }, tag: ("Popular", .green), width: 280,
                     text: "Deep dive into reports, user cohorts, and conversion funnel insights to optimize your strategy.")
                item("Automation", icon: .magicWand01, tone: Color.themed { $0.status.warning }, tag: ("New", .purple), width: 260,
                     text: "Create smart rules, schedule tasks, and build powerful workflows to save time.")
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.themed { $0.content.controlHover }))
        }
    }

    private func item(_ title: String, icon: Hugeicon, tone: Color, tag: (String, TagColor)?, width: CGFloat, text: String) -> some View {
        Popover(placement: .bottom) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Icon(icon, size: 18, color: tone)
                    SwiftUI.Text(title).font(.app(size: 15, weight: .semibold))
                    if let tag { Tag(tag.0, color: tag.1) }
                }
                SwiftUI.Text(text).font(.app(size: 13)).foregroundStyle(.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .frame(width: width, alignment: .leading)
        } label: {
            NoraUI.Button(title, variant: .ghost, icon: icon) {}
        }
    }
}

private struct PopoverHeaderDemo: View {
    private static let nav: [(String, Hugeicon, [(String, Hugeicon, String?)])] = [
        ("Products", .robot01, [("Chat", .message01, "New"), ("Agents", .robot01, nil), ("Plugins", .plug01, nil)]),
        ("Resources", .book02, [("Documentation", .file01, nil), ("Blog", .news01, nil), ("Changelog", .chartIncrease, nil)]),
        ("Company", .globe02, [("Enterprise", .briefcase01, nil), ("Pricing", .dollar01, nil), ("Contact Us", .mail01, nil)]),
    ]

    var body: some View {
        HStack(spacing: 16) {
            SwiftUI.Text("Nora").font(.app(size: 17, weight: .bold))
            PopoverGroup {
                HStack(spacing: 4) {
                    ForEach(Self.nav, id: \.0) { entry in
                        navItem(entry.0, icon: entry.1, items: entry.2)
                    }
                }
            }
            Spacer()
            PopoverGroup {
                HStack(spacing: 12) {
                    Popover(trigger: .click, placement: .bottomRight) {
                        notifications
                    } label: {
                        ActionIcon(icon: .notification01, size: .large)
                            .overlay(alignment: .topTrailing) {
                                Circle().fill(Color.themed { $0.status.error }).frame(width: 8, height: 8).padding(8)
                            }
                    }
                    Popover(trigger: .click, placement: .bottomRight) {
                        profile
                    } label: {
                        Avatar(title: "John Doe", size: 36, shape: .circle, fallbackVariant: .initials, onClick: {})
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 64)
        .frame(maxWidth: .infinity)
    }

    private func navItem(_ title: String, icon: Hugeicon, items: [(String, Hugeicon, String?)]) -> some View {
        Popover(placement: .bottomLeft) {
            VStack(alignment: .leading, spacing: 6) {
                SwiftUI.Text(title.uppercased())
                    .font(.app(size: 11, weight: .semibold)).tracking(0.5)
                    .foregroundStyle(.textTertiary)
                    .padding(.vertical, 4).padding(.horizontal, 8)
                ForEach(items, id: \.0) { item in
                    HStack(spacing: 10) {
                        Icon(item.1, size: 16)
                        SwiftUI.Text(item.0).font(.app(size: 14))
                        Spacer(minLength: 0)
                        if let tag = item.2 { Tag(tag, color: tag == "New" ? .purple : .blue) }
                    }
                    .padding(.vertical, 8).padding(.horizontal, 12)
                }
            }
            .padding(8)
            .frame(minWidth: 200)
        } label: {
            NoraUI.Button(variant: .ghost, icon: icon) {} label: {
                HStack(spacing: 6) {
                    SwiftUI.Text(title)
                    Icon(.arrowDown01, size: 14).opacity(0.6)
                }
            }
        }
    }

    private var notifications: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Icon(.notification01, size: 18, color: Color.themed { $0.content.primary })
                SwiftUI.Text("Notifications").font(.app(size: 15, weight: .semibold))
                Spacer()
                NoraUI.Button("Clear all", variant: .ghost, size: .small) {}
            }
            ForEach(Self.alerts, id: \.0) { alert in
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 8) {
                        SwiftUI.Text(alert.0).font(.app(size: 13, weight: .medium))
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        if alert.2 { Tag("New", color: .purple) }
                    }
                    SwiftUI.Text(alert.1).font(.app(size: 11)).foregroundStyle(.textTertiary)
                }
                .padding(.vertical, 12).padding(.horizontal, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.themed { $0.content.controlBackground }))
            }
        }
        .padding(12)
        .frame(width: 340)
    }

    private static let alerts = [
        ("New AI model released with improved capabilities", "2m ago", true),
        ("Your export is ready for download", "1h ago", false),
        ("Welcome to Nora! Check out our documentation", "2d ago", false),
    ]

    private var profile: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Avatar(title: "John Doe", size: 44, shape: .circle, fallbackVariant: .initials)
                VStack(alignment: .leading, spacing: 4) {
                    SwiftUI.Text("John Doe").font(.app(size: 15, weight: .semibold))
                    HStack(spacing: 6) {
                        Tag("Pro", color: .purple)
                        SwiftUI.Text("Premium Member").font(.app(size: 11)).foregroundStyle(.textTertiary)
                    }
                }
            }
            .padding(.vertical, 12).padding(.horizontal, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.themed { $0.content.controlBackground }))
            Divider()
            NoraUI.Button("My Profile", variant: .ghost, icon: .userCircle, block: true) {}
            NoraUI.Button("Settings", variant: .ghost, icon: .settings02, block: true) {}
            Divider()
            NoraUI.Button("Sign out", variant: .ghost, icon: .logout01, danger: true, block: true) {}
        }
        .padding(8)
        .frame(width: 240)
    }
}

private struct PopoverPlacementDemo: View {
    var body: some View {
        PopoverGroup {
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    SwiftUI.Text("12 Placement Options").font(.app(size: 16, weight: .semibold))
                    Tag("Interactive", color: .blue)
                }
                .padding(.bottom, 16)
                HStack(spacing: 6) { ForEach([Placement.topLeft, .top, .topRight], id: \.self, content: button) }
                HStack {
                    VStack(spacing: 6) { ForEach([Placement.leftTop, .left, .leftBottom], id: \.self, content: button) }
                    Spacer()
                    SwiftUI.Text("Hover any\nbutton")
                        .font(.app(size: 13)).foregroundStyle(.textTertiary).multilineTextAlignment(.center)
                        .frame(width: 120, height: 120)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.themed { $0.content.controlBackground }))
                    Spacer()
                    VStack(spacing: 6) { ForEach([Placement.rightTop, .right, .rightBottom], id: \.self, content: button) }
                }
                .frame(width: 420)
                HStack(spacing: 6) { ForEach([Placement.bottomLeft, .bottom, .bottomRight], id: \.self, content: button) }
            }
            .padding(48)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color.themed { $0.content.controlHover }))
        }
    }

    private func button(_ placement: Placement) -> some View {
        Popover(placement: placement) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Icon(arrow(placement), size: 14)
                    SwiftUI.Text("Placement").font(.app(size: 13, weight: .semibold))
                }
                SwiftUI.Text(placement.rawValue)
                    .font(.system(size: 12, design: .monospaced))
                    .padding(.vertical, 6).padding(.horizontal, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.themed { $0.content.controlBackground }))
            }
            .padding(.vertical, 8).padding(.horizontal, 12)
            .frame(minWidth: 180)
        } label: {
            NoraUI.Button(variant: .outline, size: .small) {} label: {
                SwiftUI.Text(placement.rawValue).font(.app(size: 12)).frame(width: 75)
            }
        }
    }

    private func arrow(_ placement: Placement) -> Hugeicon {
        switch placement.side {
        case .top: .arrowUp01
        case .bottom: .arrowDown01
        case .left: .arrowLeft01
        case .right: .arrowRight01
        }
    }
}

private struct PopoverDropdownDemo: View {
    var body: some View {
        Popover(trigger: .click, placement: .bottomLeft) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Icon(.folder01, size: 18, color: Color.themed { $0.content.primary })
                    SwiftUI.Text("Project Actions").font(.app(size: 15, weight: .semibold))
                    Spacer()
                    DropdownMenu(items: DropdownMenuSamples.items, placement: .bottomRight) {
                        ActionIcon(icon: .moreHorizontal, size: .small)
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Tag("Tip", color: .purple)
                        SwiftUI.Text("Nested Components").font(.app(size: 13, weight: .medium))
                    }
                    SwiftUI.Text("Click the action button to open a dropdown menu from within a popover. Components compose seamlessly.")
                        .font(.app(size: 12)).foregroundStyle(.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.themed { $0.content.controlBackground }))
            }
            .padding(.vertical, 12).padding(.horizontal, 16)
            .frame(width: 300)
        } label: {
            NoraUI.Button("Open Project Panel", variant: .primary, size: .large, icon: .folder01) {}
        }
    }
}

private struct PopoverHoverOnlyDemo: View {
    @State private var open = false
    @State private var clicks = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 10) {
                step(.cursorPointer01, "1. Hover the button — card opens")
                step(.mouseLeftClick01, "2. Click the button — card must not pin")
                step(.move01, "3. Move the pointer away — card closes")
            }
            HStack(spacing: 16) {
                Popover(placement: .right, mouseEnterDelay: 0.15, mouseLeaveDelay: 0.1, onOpenChange: { open = $0 }) {
                    VStack(alignment: .leading, spacing: 8) {
                        SwiftUI.Text("Meta card").font(.app(size: 14, weight: .semibold))
                        SwiftUI.Text("Hover-only content. Clicking the trigger must not disable mouseleave dismiss.")
                            .font(.app(size: 12)).foregroundStyle(.textTertiary)
                            .fixedSize(horizontal: false, vertical: true)
                        Tag(open ? "open (hover)" : "closed", color: open ? .green : nil)
                    }
                    .padding(12)
                    .frame(width: 220, alignment: .leading)
                } label: {
                    NoraUI.Button("Hover then click me", variant: .primary, size: .large) { clicks += 1 }
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        SwiftUI.Text("open").font(.app(size: 12)).foregroundStyle(.textTertiary)
                        Tag(String(open), color: open ? .green : nil)
                    }
                    HStack(spacing: 8) {
                        SwiftUI.Text("trigger clicks").font(.app(size: 12)).foregroundStyle(.textTertiary)
                        Tag("\(clicks)")
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func step(_ icon: Hugeicon, _ label: String) -> some View {
        HStack(spacing: 8) {
            Icon(icon, size: 14, color: .textTertiary)
            SwiftUI.Text(label).font(.app(size: 13)).foregroundStyle(.textSecondary)
        }
    }
}

private struct PopoverControlledDemo: View {
    @State private var deleteOpen = false
    @State private var editOpen = false
    @State private var name = "My Awesome Project"

    var body: some View {
        HStack(spacing: 32) {
            VStack(spacing: 12) {
                Popover(trigger: .click, placement: .bottom, open: $deleteOpen) {
                    deleteCard
                } label: {
                    ActionIcon(icon: .delete02, size: .large)
                }
                Tag("Danger", color: .red)
            }
            VStack(spacing: 12) {
                Popover(trigger: .click, placement: .bottom, open: $editOpen) {
                    editCard
                } label: {
                    NoraUI.Button(name, size: .large, icon: .edit02) {}
                        .frame(maxWidth: 200)
                }
                Tag("Editable", color: .blue)
            }
            VStack(spacing: 12) {
                NoraUI.Button("Edit Externally", variant: .ghost, size: .large, icon: .edit02) { editOpen = true }
                Tag("External")
            }
        }
    }

    private var deleteCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Icon(.alert02, size: 20, color: Color.themed { $0.status.error })
                    .frame(width: 40, height: 40)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.themed { $0.status.error }.opacity(0.12)))
                VStack(alignment: .leading, spacing: 6) {
                    SwiftUI.Text("Confirm Deletion").font(.app(size: 15, weight: .semibold))
                    SwiftUI.Text("This action cannot be undone").font(.app(size: 12)).foregroundStyle(.textTertiary)
                }
            }
            SwiftUI.Text("Are you sure you want to permanently delete this item? All associated data will be lost.")
                .font(.app(size: 13)).foregroundStyle(.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Spacer()
                NoraUI.Button("Cancel", size: .small, icon: .cancel01) { deleteOpen = false }
                NoraUI.Button("Delete", variant: .primary, size: .small, icon: .delete02) { deleteOpen = false }
            }
        }
        .padding(.vertical, 12).padding(.horizontal, 16)
        .frame(width: 280)
    }

    private var editCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Icon(.edit02, size: 18, color: Color.themed { $0.content.primary })
                SwiftUI.Text("Rename Project").font(.app(size: 15, weight: .semibold))
            }
            VStack(alignment: .leading, spacing: 8) {
                SwiftUI.Text("Enter a new name for your project").font(.app(size: 12)).foregroundStyle(.textTertiary)
                Input(value: $name, placeholder: "Enter project name", size: .large, onPressEnter: { editOpen = false })
            }
            HStack(spacing: 8) {
                Spacer()
                NoraUI.Button("Cancel", size: .small) { editOpen = false }
                NoraUI.Button("Save", variant: .primary, size: .small, icon: .tick02) { editOpen = false }
            }
        }
        .padding(.vertical, 12).padding(.horizontal, 16)
        .frame(width: 300)
    }
}

private struct PopoverContextContent: View {
    @Environment(\.popoverContext) private var popover

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Icon(.codeSquare, size: 18, color: Color.themed { $0.status.success })
                        .frame(width: 36, height: 36)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.themed { $0.status.success }.opacity(0.12)))
                    SwiftUI.Text("Context API").font(.app(size: 15, weight: .semibold))
                    Tag("Recommended", color: .green)
                }
                SwiftUI.Text("Access popover controls from within the content component. Close imperatively without managing external state.")
                    .font(.app(size: 13)).foregroundStyle(.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            SwiftUI.Text("@Environment(\\.popoverContext) var popover")
                .font(.system(size: 12, design: .monospaced)).foregroundStyle(.textTertiary)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.themed { $0.content.controlBackground }))
            HStack(spacing: 8) {
                Spacer()
                NoraUI.Button("Cancel", variant: .ghost, size: .small) { popover.close() }
                NoraUI.Button("Got it", variant: .primary, size: .small, icon: .tick02) { popover.close() }
            }
        }
        .padding(.vertical, 12).padding(.horizontal, 16)
        .frame(width: 320)
    }
}

private struct PopoverTooltipInsideDemo: View {
    var body: some View {
        Popover(trigger: .click, placement: .bottom, arrow: true) {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    SwiftUI.Text("Nested Tooltips").font(.app(size: 15, weight: .semibold))
                    SwiftUI.Text("Tooltips can work seamlessly inside popovers, providing additional context on hover.")
                        .font(.app(size: 13)).foregroundStyle(.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: 8) {
                    Tooltip("Get detailed information about this feature") {
                        NoraUI.Button("Info", size: .small, icon: .informationCircle) {}
                    }
                    Tooltip("Explore advanced options and settings") {
                        NoraUI.Button("Learn More", variant: .primary, size: .small, icon: .aiMagic) {}
                    }
                }
            }
            .padding(.vertical, 12).padding(.horizontal, 16)
            .frame(width: 300, alignment: .leading)
        } label: {
            NoraUI.Button("Click to Open", variant: .primary, size: .large) {}
        }
    }
}

private struct PopoverTooltipStayDemo: View {
    @State private var popoverOpen = false
    @State private var tooltipOpen = false

    var body: some View {
        TooltipGroup {
            Popover(placement: .bottom, arrow: true, onOpenChange: { popoverOpen = $0 }) {
                VStack(alignment: .leading, spacing: 12) {
                    SwiftUI.Text("Hover Tooltip shouldn't close Popover").font(.app(size: 14, weight: .semibold))
                    SwiftUI.Text("Move mouse onto tooltip content and keep it open.")
                        .font(.app(size: 12)).foregroundStyle(.textTertiary)
                    HStack(spacing: 8) {
                        Tooltip(onOpenChange: { tooltipOpen = $0 }) {
                            SwiftUI.Text("Tooltip content area. Keep hovering here.").frame(maxWidth: 220).padding(4)
                        } trigger: {
                            NoraUI.Button("Hover me", size: .small, icon: .informationCircle) {}
                        }
                        SwiftUI.Text("Popover: \(popoverOpen ? "open" : "closed") / Tooltip: \(tooltipOpen ? "open" : "closed")")
                            .font(.app(size: 12))
                    }
                }
                .padding(.vertical, 12).padding(.horizontal, 16)
                .frame(width: 260, alignment: .leading)
            } label: {
                NoraUI.Button("Hover to Open", variant: .primary, size: .large) {}
            }
        }
    }
}

private struct PopoverWrappingGroupDemo: View {
    var body: some View {
        TooltipGroup {
            HStack(spacing: 12) {
                Popover(trigger: .click, placement: .bottom, arrow: true) {
                    PopoverNote(title: "Popover A", text: "This popover opens on click, while the tooltip (singleton) shows on hover.")
                } label: {
                    Tooltip("Tooltip A (singleton)") {
                        NoraUI.Button("Button A", variant: .primary, icon: .helpCircle) {}
                    }
                }
                Popover(trigger: .click, placement: .bottom, arrow: true) {
                    PopoverNote(title: "Popover B", text: "Hovering between buttons smoothly transitions the shared tooltip. Clicking still opens each button's own popover.")
                } label: {
                    Tooltip("Tooltip B (singleton)") {
                        NoraUI.Button("Button B", icon: .informationCircle) {}
                    }
                }
            }
        }
    }
}

/// Popover's and PopoverGroup's parameters, as LobeHub UI's documentation lists them.
private struct PopoverAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("Popover").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "content", description: "The card's content; a string or a view", type: "String / () -> some View", defaultValue: "-"),
                .init(property: "label", description: "The trigger", type: "() -> some View", defaultValue: "-"),
                .init(property: "trigger", description: "What opens it", type: "PopoverTrigger", defaultValue: ".hover"),
                .init(property: "placement", description: "Where the card sits against the trigger", type: "Placement", defaultValue: ".top"),
                .init(property: "arrow", description: "Show an arrow at the trigger", type: "Bool", defaultValue: "false"),
                .init(property: "open", description: "Controlled open state", type: "Binding<Bool>?", defaultValue: "-"),
                .init(property: "defaultOpen", description: "Open when it first appears", type: "Bool", defaultValue: "false"),
                .init(property: "disabled", description: "Never opens", type: "Bool", defaultValue: "false"),
                .init(property: "mouseEnterDelay", description: "Seconds before hover opens it", type: "Double", defaultValue: "0.1"),
                .init(property: "mouseLeaveDelay", description: "Seconds before leaving closes it", type: "Double", defaultValue: "0.1"),
                .init(property: "openDelay", description: "Milliseconds before hover opens it; wins over mouseEnterDelay", type: "Int?", defaultValue: "-"),
                .init(property: "closeDelay", description: "Milliseconds before leaving closes it; wins over mouseLeaveDelay", type: "Int?", defaultValue: "-"),
                .init(property: "standalone", description: "Keep its own card inside a PopoverGroup", type: "Bool", defaultValue: "false"),
                .init(property: "padding", description: "Around the content, inside the card", type: "CGFloat", defaultValue: "12"),
                .init(property: "onOpenChange", description: "Called when it opens or closes", type: "((Bool) -> Void)?", defaultValue: "-"),
            ])
            SwiftUI.Text("popoverContext").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary)
                .padding(.top, 8)
            note("@Environment(\\.popoverContext) in the content gives close(), which closes the popover it is in.")
            SwiftUI.Text("PopoverPopup").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary)
                .padding(.top, 8)
            note("The same card for an AppKit view, such as a button in a table: keep a PopoverPopup, and call open(from:) with the view and close().")
            SwiftUI.Text("PopoverGroup").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary)
                .padding(.top, 8)
            note("Popovers inside share one card: hovering another trigger moves the card to it and swaps the content at once.")
        }
    }

    private func note(_ text: String) -> some View {
        SwiftUI.Text(text)
            .font(.app(size: 12)).foregroundStyle(.textTertiary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
