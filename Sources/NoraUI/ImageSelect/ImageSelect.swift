import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's ImageSelect (MIT, see LICENSE). Its class names, styles and
// `unoptimized` belong to the web.

/// One picture of an `ImageSelect`.
public struct ImageSelectItem<Value: Hashable & Sendable>: Sendable {
    public var value: Value
    /// The line under the picture.
    public var label: String?
    public var img: ImageSource
    /// Before the label.
    public var icon: Hugeicon?
    /// What the picture shows, for those who cannot see it. With no label, a tooltip says it too.
    public var alt: String?

    public init(value: Value, label: String? = nil, img: ImageSource, icon: Hugeicon? = nil, alt: String? = nil) {
        self.value = value
        self.label = label
        self.img = img
        self.icon = icon
        self.alt = alt
    }

    /// What it is read out as: what the picture shows, then its label.
    var name: String {
        let words = [alt, label].compactMap(\.self).filter { !$0.isEmpty }
        return words.isEmpty ? String(describing: value) : words.joined(separator: ", ")
    }

    var tooltip: String? { (label ?? "").isEmpty ? alt : nil }
}

/// One choice of several shown as pictures, for what is easier seen than read, such as a theme or a
/// layout. The chosen picture has a ring round it; choosing it again does nothing, and the arrow keys
/// move the choice while the pictures have focus. It is as wide as its pictures, which go on to
/// another line where there is no room for them.
public struct ImageSelect<Value: Hashable & Sendable>: View {
    private let options: [ImageSelectItem<Value>]
    private let binding: Binding<Value>?
    private let width: CGFloat
    private let height: CGFloat
    private let objectFit: ImageObjectFit
    private let gap: CGFloat
    private let onChange: ((Value) -> Void)?

    @State private var own: Value?
    /// The chosen picture shows that it has the focus only when the keys gave it or are used, as the
    /// web's focus-visible does.
    @State private var usedKeys = false
    @FocusState private var focused: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.formFieldLabel) private var fieldLabel

    /// - Parameters:
    ///   - options: The pictures.
    ///   - value: The chosen value, when you keep it.
    ///   - width: Each picture's width.
    ///   - height: Each picture's height.
    ///   - objectFit: How a picture of another shape sits in it.
    ///   - gap: Between the pictures.
    ///   - onChange: Called with a new choice.
    public init(
        options: [ImageSelectItem<Value>],
        value: Binding<Value>,
        width: CGFloat = 144,
        height: CGFloat = 86,
        objectFit: ImageObjectFit = .cover,
        gap: CGFloat = 16,
        onChange: ((Value) -> Void)? = nil
    ) {
        self.options = options
        binding = value
        self.width = width
        self.height = height
        self.objectFit = objectFit
        self.gap = gap
        self.onChange = onChange
        _own = State(initialValue: value.wrappedValue)
    }

    /// Pictures that keep their own choice, starting at `defaultValue`, or at none.
    public init(
        options: [ImageSelectItem<Value>],
        defaultValue: Value? = nil,
        width: CGFloat = 144,
        height: CGFloat = 86,
        objectFit: ImageObjectFit = .cover,
        gap: CGFloat = 16,
        onChange: ((Value) -> Void)? = nil
    ) {
        self.options = options
        binding = nil
        self.width = width
        self.height = height
        self.objectFit = objectFit
        self.gap = gap
        self.onChange = onChange
        _own = State(initialValue: defaultValue)
    }

    public var body: some View {
        TooltipGroup {
            FlexLayout(direction: .horizontal, align: .start, wrap: .wrap, gap: gap, hugs: true) {
                ForEach(options, id: \.value) { item in
                    ImageSelectChoice(
                        item: item, size: CGSize(width: width, height: height), objectFit: objectFit,
                        isChosen: item.value == chosen, isKeyed: focused && usedKeys
                    ) {
                        usedKeys = false
                        choose(item.value)
                    }
                }
            }
        }
        .focusable(isEnabled)
        .focused($focused)
        .focusEffectDisabled()
        .onChange(of: focused) { _, now in usedKeys = now && NSApp.currentEvent?.type == .keyDown }
        .onKeyPress(keys: [.leftArrow, .rightArrow, .upArrow, .downArrow]) { press in
            let step = press.key == .leftArrow || press.key == .upArrow ? -1 : 1
            guard let next = ButtonGroupLogic.step(from: chosen, by: step, in: options.map(\.value)) else { return .ignored }
            usedKeys = true
            choose(next)
            return .handled
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(fieldLabel ?? "")
    }

    private var chosen: Value? { binding?.wrappedValue ?? own }

    private func choose(_ value: Value) {
        guard value != chosen else { return }
        if let binding { binding.wrappedValue = value } else { own = value }
        onChange?(value)
    }
}

/// A picture with its label under it, all of which can be clicked. The picture alone answers the
/// pointer, with a stronger fill and ring.
private struct ImageSelectChoice<Value: Hashable & Sendable>: View {
    let item: ImageSelectItem<Value>
    let size: CGSize
    let objectFit: ImageObjectFit
    let isChosen: Bool
    let isKeyed: Bool
    let choose: () -> Void

    @State private var isPointed = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        SwiftUI.Button(action: choose) {
            VStack(spacing: 4) {
                picture
                if item.icon != nil || item.label != nil { label }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { inside in
            if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
        .animation(.easeOut(duration: 0.15), value: isLit)
        .animation(.easeOut(duration: 0.15), value: isChosen)
        .accessibilityLabel(item.name)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    private var picture: some View {
        let shape = RoundedRectangle(cornerRadius: ImageMetrics.radius, style: .continuous)
        return NoraUI.Image(item.img, width: size.width, height: size.height, objectFit: objectFit, variant: .borderless, preview: false)
            // The choice takes the clicks and the pointer, not the picture.
            .allowsHitTesting(false)
            .frame(width: size.width, height: size.height)
            .background { shape.fill(fill) }
            // The ring goes on a little under the picture's edge, so the page does not show between them.
            .background {
                RoundedRectangle(cornerRadius: ImageMetrics.radius + 2, style: .continuous)
                    .strokeBorder(ring, lineWidth: 2.5)
                    .padding(-2)
                    .opacity(isChosen || isLit ? 1 : 0)
            }
            // One picture to the button, which fades it while it is pressed or disabled.
            .compositingGroup()
            .contentShape(shape)
            .onHover { isPointed = $0 }
            .tooltip(item.tooltip)
            // The button is read out by the choice's name.
            .accessibilityHidden(true)
    }

    private var label: some View {
        HStack(spacing: 4) {
            if let icon = item.icon { Icon(icon, size: 14) }
            if let label = item.label { SwiftUI.Text(verbatim: label).multilineTextAlignment(.center) }
        }
        .font(.app(size: 14))
        .foregroundStyle(isChosen ? Color.textPrimary : .textSecondary)
    }

    private var isLit: Bool { isPointed && isEnabled }

    private var fill: Color {
        if isChosen, isLit { return .themed { $0.content.controlActive } }
        return isChosen || isLit ? .themed { $0.content.controlHover } : .themed { $0.content.controlBackground }
    }

    private var ring: Color {
        if isLit { return .textPrimary }
        return isKeyed ? .themed { $0.content.primary } : .textSecondary
    }
}
