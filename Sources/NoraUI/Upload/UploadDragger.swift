import AppKit
import Hugeicons
import SwiftUI
import ThemeKit
import UniformTypeIdentifiers

/// A dashed area that takes files dropped on it and opens the file dialog when clicked, after
/// LobeHub UI's UploadDragger: an icon, a title and a line under it, or content of your own.
public struct UploadDragger<Content: View>: View {
    private let intake: UploadIntake
    private let disabled: Bool
    private let openFileDialogOnClick: Bool
    private let content: Content

    @State private var hovered = false
    @State private var isDragOver = false
    /// Focus came by the keyboard, so it shows, as the web's focus-visible does.
    @State private var showsFocus = false
    @FocusState private var focused: Bool
    @Environment(\.popoverContext) private var popover

    /// - Parameters:
    ///   - accept: The types it takes, such as `.image` or `.pdf`; any when empty.
    ///   - multiple: Takes more than one file at once; without it only the first is taken.
    ///   - directory: Takes folders and hands over the files in them.
    ///   - maxCount: The most files taken at once, after `beforeUpload` has had its say.
    ///   - disabled: Greys the area out and stops it.
    ///   - openFileDialogOnClick: Opens the file dialog when the area is clicked; false leaves dropping.
    ///   - beforeUpload: Asked of each file, with all that were given; false, or an error, drops it.
    ///   - onChange: Called for each accepted file.
    ///   - onFiles: Called once with the accepted files.
    ///   - content: What the area shows.
    public init(
        accept: [UTType] = [],
        multiple: Bool = false,
        directory: Bool = false,
        maxCount: Int? = nil,
        disabled: Bool = false,
        openFileDialogOnClick: Bool = true,
        beforeUpload: (@MainActor (URL, [URL]) async throws -> Bool)? = nil,
        onChange: ((UploadChange) -> Void)? = nil,
        onFiles: (([URL]) -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        intake = UploadIntake(
            accept: accept, multiple: multiple, directory: directory, maxCount: maxCount,
            beforeUpload: beforeUpload, onFiles: onFiles, onChange: onChange
        )
        self.disabled = disabled
        self.openFileDialogOnClick = openFileDialogOnClick
        self.content = content()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        let dashes = StrokeStyle(lineWidth: 1, dash: [3, 3])
        VStack(spacing: 6) { content }
            .multilineTextAlignment(.center)
            .padding(.vertical, 28)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity)
            .background { shape.fill(Color.themed { $0.content.controlBackground }).opacity(lit ? 1 : 0.5) }
            .overlay {
                // The theme's border can be the very colour of the fill under it, so a stronger one.
                // Two borders that fade past each other: one animated between their colours flashes.
                shape.strokeBorder(Color.themed { $0.content.controlActive }, style: dashes).opacity(lit ? 0 : 1)
                shape.strokeBorder(Color.textTertiary, style: dashes).opacity(lit ? 1 : 0)
            }
            .overlay {
                shape
                    .inset(by: -4)
                    .strokeBorder(Color.themed { $0.content.primary }, lineWidth: 2)
                    .opacity(focused && showsFocus ? 1 : 0)
                    .allowsHitTesting(false)
            }
            .contentShape(shape)
            .onTapGesture(perform: open)
            .opacity(disabled ? 0.5 : 1)
            // Not dropDestination: it hands several files over in no set order, so a single upload would
            // take any of them, and it cannot refuse a drag while disabled.
            .onDrop(of: disabled ? [] : [.fileURL], isTargeted: $isDragOver) { providers in
                Task { await intake.accepted(from: UploadFiles.urls(from: providers)) }
                return true
            }
            .onHover { inside in
                hovered = inside
                if inside { (disabled ? NSCursor.operationNotAllowed : NSCursor.pointingHand).push() } else { NSCursor.pop() }
            }
            .animation(.easeInOut(duration: 0.15), value: lit)
            .focusable(!disabled && openFileDialogOnClick)
            .focused($focused)
            .focusEffectDisabled()
            .onChange(of: focused) { _, now in
                showsFocus = now && NSApp.currentEvent?.type == .keyDown
            }
            .onKeyPress(keys: [.space, .return]) { _ in
                open()
                return .handled
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default, open)
    }

    private var lit: Bool { !disabled && (hovered || isDragOver) }

    private func open() {
        guard !disabled, openFileDialogOnClick else { return }
        var intake = intake
        intake.whileChoosing = popover.hold
        intake.choose()
    }
}

public extension UploadDragger where Content == UploadDraggerPrompt {
    /// The area with an icon, a title and a line under it.
    init(
        title: String = "Click or drag file to this area to upload",
        description: String? = nil,
        accept: [UTType] = [],
        multiple: Bool = false,
        directory: Bool = false,
        maxCount: Int? = nil,
        disabled: Bool = false,
        openFileDialogOnClick: Bool = true,
        beforeUpload: (@MainActor (URL, [URL]) async throws -> Bool)? = nil,
        onChange: ((UploadChange) -> Void)? = nil,
        onFiles: (([URL]) -> Void)? = nil
    ) {
        self.init(
            accept: accept, multiple: multiple, directory: directory, maxCount: maxCount, disabled: disabled,
            openFileDialogOnClick: openFileDialogOnClick, beforeUpload: beforeUpload, onChange: onChange, onFiles: onFiles
        ) {
            UploadDraggerPrompt(title: title, description: description)
        }
    }
}

/// What a drop area says when it has no content of its own.
public struct UploadDraggerPrompt: View {
    let title: String
    let description: String?

    public var body: some View {
        Icon(.upload01, size: 24, color: .textTertiary)
        SwiftUI.Text(title)
            .font(.app(size: 14, weight: .medium))
            .foregroundStyle(.textPrimary)
        if let description {
            SwiftUI.Text(description)
                .font(.app(size: 12))
                .foregroundStyle(.textTertiary)
        }
    }
}
