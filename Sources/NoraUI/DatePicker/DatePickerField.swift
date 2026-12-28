import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

/// What a picker is kept in step with outside, and who it tells.
struct DatePickerLinks {
    var value: Binding<[Date?]>?
    var open: Binding<Bool>?
    var defaultOpen = false
    var mode: Binding<[DatePanelMode]>?
    var page: Binding<[Date]>?
    var onChange: ([Date?]) -> Void = { _ in }
    var onCalendarChange: ([Date?], Int) -> Void = { _, _ in }
    var onOk: ([Date?]) -> Void = { _ in }
    var onClear: () -> Void = {}
    var onOpenChange: (Bool) -> Void = { _ in }
    var onPanelChange: ([Date], [DatePanelMode]) -> Void = { _, _ in }
    var onFocus: (Int) -> Void = { _ in }
    var onBlur: (Int) -> Void = { _ in }
}

/// The field of every picker: one input, a range's two, or tags; it opens the card and keeps the keyboard while it is up.
struct DatePickerField: View {
    let setup: DatePickerSetup
    let links: DatePickerLinks

    @State private var model: DatePickerModel
    @State private var presenter = PopupCardPresenter()
    @State private var inputs = DateInputAnchors()
    @State private var isHovered = false
    @FocusState private var focus: Int?
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.formLink) private var formLink

    init(setup: DatePickerSetup, links: DatePickerLinks, initial: [Date?]) {
        self.setup = setup
        self.links = links
        _model = State(initialValue: DatePickerModel(setup: setup, value: links.value?.wrappedValue ?? initial))
    }

    var body: some View {
        InputField(label: setup.label) {
            box
                .overlayPreferenceValue(DateInputBounds.self) { bounds in
                    if setup.isRange { DateActiveBar(bounds: bounds, active: model.active, isShown: focus != nil && isOn) }
                }
                .background(SelectAnchor { view in
                    presenter.anchor = view
                    // Once the update is over: what is read during it would have it run again.
                    DispatchQueue.main.async { connect() }
                })
                .onHover { isHovered = $0 }
                .disabled(setup.isOff)
        }
        .onChange(of: links.value?.wrappedValue) { _, value in if let value { model.take(value) } }
        .onChange(of: links.mode?.wrappedValue) { _, modes in if let modes { model.modes = modes } }
        .onChange(of: links.page?.wrappedValue) { _, pages in if let pages { model.pages = pages } }
        .onChange(of: links.open?.wrappedValue) { _, now in
            guard let now, now != presenter.isOpen else { return }
            now ? show(focus ?? first) : presenter.close()
        }
        .onChange(of: layout) { _, _ in
            guard presenter.isOpen else { return }
            model.take(setup)
            place()
        }
        .onChange(of: focus) { old, now in focusMoved(from: old, to: now) }
        .onChange(of: isOn) { _, now in if !now { presenter.close() } }
        .onChange(of: formLink?.focusRequest) { _, _ in focus = first }
        .onAppear(perform: appear)
        .onDisappear {
            presenter.stopWatchingClicks()
            presenter.dismiss()
        }
    }

    // MARK: The box

    private var box: some View {
        HStack(spacing: 8) {
            if let prefix = setup.prefix { InputSlotView(slot: prefix, size: setup.size) }
            if setup.isMultiple {
                DateTags(model: model, setup: setup, isOn: isOn, clicks: inputs)
                    .modifier(DateReadOnlyInput(field: 0, focus: $focus, isOn: isOn, show: show))
            } else {
                input(0)
                if setup.isRange {
                    InputSlotView(slot: setup.separator ?? .icon(.arrowRight02), size: setup.size)
                    input(1)
                }
            }
            suffix
        }
        .inputShell(
            variant: shellVariant, size: setup.size, shadow: setup.shadow, focused: focus != nil,
            horizontalPadding: setup.isMultiple && !model.draft.isEmpty ? InputMetrics.padding(setup.size) - 6 : nil,
            mark: shellVariant == .borderless ? nil : mark
        )
        .overlay(alignment: .bottom) {
            if setup.variant == .underlined {
                Rectangle()
                    .fill(mark ?? (focus != nil || isHovered && isOn ? Color.themed { $0.content.primary } : .themed { $0.content.border }))
                    .frame(height: 1)
                    .allowsHitTesting(false)
            }
        }
        // Tags wrap or fold where there is less room than they take.
        .fixedSize(horizontal: !setup.block && !setup.isMultiple, vertical: false)
    }

    private func input(_ field: Int) -> some View {
        DateInput(
            model: model, field: field, setup: setup, isOn: isOn && !setup.disabled[field],
            ink: shellVariant == .borderless ? mark : nil, focus: $focus, show: show
        )
        .background(SelectAnchor { inputs.views[field] = DateInputAnchors.Weak(view: $0) })
        .anchorPreference(key: DateInputBounds.self, value: .bounds) { [field: $0] }
    }

    private var suffix: some View {
        let showsClear = setup.allowClear && isOn && isHovered && model.draft.contains { $0 != nil }
        return ZStack {
            Icon(setup.suffixIcon ?? (setup.picker == .time ? .clock01 : .calendar03), size: 14, color: .textTertiary)
                .opacity(showsClear ? 0 : 1)
            InputClearButton {
                model.clear()
                links.onClear()
            }
            .onHover { inputs.isOnButton = $0 }
            .opacity(showsClear ? 1 : 0)
            .allowsHitTesting(showsClear)
            .accessibilityHidden(!showsClear)
        }
        .frame(width: 16, height: 16)
        .animation(.easeOut(duration: 0.15), value: showsClear)
    }

    private var isOn: Bool { isEnabled && !setup.isOff }

    private var shellVariant: InputVariant? {
        switch setup.variant {
        case .outlined: .outlined
        case .filled: .filled
        case .borderless, .underlined: .borderless
        case nil: nil
        }
    }

    private var mark: Color? {
        switch setup.status {
        case .error: .themed { $0.status.error }
        case .warning: .themed { $0.status.warning }
        case nil: nil
        }
    }

    /// The first field that can be picked.
    private var first: Int { setup.disabled.firstIndex(of: false) ?? 0 }

    // MARK: Opening

    /// What the card's size depends on.
    private struct Layout: Equatable {
        var mode: DatePanelMode
        var rows: Int
        var picker: DatePickerMode
        var flags: [Bool]
        var presets: [String]
    }

    private var layout: Layout {
        Layout(
            mode: model.mode, rows: model.rows, picker: setup.picker,
            flags: [setup.hasTime, setup.confirms, setup.showNow, setup.weekNumbers, setup.fixedWeeks, setup.time.panel == .clock],
            presets: setup.presets.map(\.label)
        )
    }

    private func appear() {
        formLink?.tracksFocus = true
        presenter.watchClicks(clicked)
        // Once the field is in a window, which the card opens from.
        if links.open?.wrappedValue ?? links.defaultOpen { DispatchQueue.main.async { DispatchQueue.main.async { show(first) } } }
    }

    /// A click on the field focuses the input it is on, or the one nearest, and opens the card.
    private func clicked(_ point: NSPoint) {
        guard isOn, !inputs.isOnButton else { return }
        let field = setup.isRange ? inputs.nearest(to: point, of: setup.disabled) : 0
        focus = field
        show(field)
    }

    private func focusMoved(from old: Int?, to now: Int?) {
        if let now {
            if old == nil || old != now { links.onFocus(now) }
            if presenter.isOpen { model.enterField(now) } else if NSApp.currentEvent?.type == .keyDown { show(now) }
        }
        if let old { links.onBlur(old) }
        guard now == nil else { return }
        // The focus passes from one input to the other through neither.
        DispatchQueue.main.async {
            guard focus == nil else { return }
            presenter.close()
            formLink?.blurred()
        }
    }

    private func show(_ field: Int) {
        guard isOn else { return }
        guard !presenter.isOpen else { return model.enterField(field) }
        guard presenter.anchor?.window != nil else { return }
        if let value = links.value { model.take(value.wrappedValue) }
        if let modes = links.mode?.wrappedValue { model.modes = modes }
        if let pages = links.page?.wrappedValue { model.pages = pages }
        model.open(field)
        place()
        guard presenter.isOpen else { return model.closed() }
        if links.open?.wrappedValue == false { links.open?.wrappedValue = true }
        links.onOpenChange(true)
    }

    private func place() {
        let card = DatePickerCard(model: model, card: presenter.model)
        presenter.open(AnyView(card), placement: setup.placement, gap: PopoverMetrics.gap)
    }

    /// Gives the model and the card what the picker was given last, each time it is given anew.
    private func connect() {
        model.take(setup)
        model.keepsMode = links.mode != nil
        model.keepsPage = links.page != nil
        model.focus = { focus = $0 }
        model.close = { [presenter] in presenter.close() }
        model.changed = tell
        model.calendarChanged = links.onCalendarChange
        model.confirmed = links.onOk
        model.panelChanged = { [model] in
            if model.modes != links.mode?.wrappedValue { links.mode?.wrappedValue = model.modes }
            links.onPanelChange(model.pages, model.modes)
        }
        model.pageChanged = { [model] source in
            if source == .panel { links.page?.wrappedValue = model.pages }
        }
        presenter.closesOnHoverEnd = false
        presenter.onKey = { [model] in model.handleKey($0) }
        presenter.onEscape = { [model] in model.trigger(model.active, .escape) }
        presenter.onClose = { [model] in
            model.closed()
            if links.open?.wrappedValue == true { links.open?.wrappedValue = false }
            links.onOpenChange(false)
            if focus == nil { formLink?.blurred() }
        }
    }

    private func tell(_ value: [Date?]) {
        links.value?.wrappedValue = value
        links.onChange(value)
        guard let kept = links.value else { return }
        // One kept outside that turned the change down shows again.
        DispatchQueue.main.async { model.take(kept.wrappedValue) }
    }
}

/// Where the inputs of a field are, so a click on it finds the one it is on.
@MainActor
final class DateInputAnchors {
    struct Weak { weak var view: NSView? }

    var views: [Int: Weak] = [:]
    /// Whether the pointer is on a button in the field, whose click is not the field's.
    var isOnButton = false

    func nearest(to point: NSPoint, of disabled: [Bool]) -> Int {
        let open = disabled.indices.filter { !disabled[$0] }
        return open.min { distance($0, point) < distance($1, point) } ?? 0
    }

    private func distance(_ field: Int, _ point: NSPoint) -> CGFloat {
        guard let view = views[field]?.view else { return .infinity }
        let x = view.convert(point, from: nil).x
        return max(view.bounds.minX - x, x - view.bounds.maxX, 0)
    }
}

struct DateInputBounds: PreferenceKey {
    static let defaultValue: [Int: Anchor<CGRect>] = [:]
    static func reduce(value: inout [Int: Anchor<CGRect>], nextValue: () -> [Int: Anchor<CGRect>]) {
        value.merge(nextValue()) { $1 }
    }
}

/// The bar under the end of a range being picked, which slides to the other as it is next.
private struct DateActiveBar: View {
    let bounds: [Int: Anchor<CGRect>]
    let active: Int
    let isShown: Bool

    var body: some View {
        GeometryReader { room in
            if let anchor = bounds[active] {
                let frame = room[anchor]
                Rectangle()
                    .fill(Color.themed { $0.content.primary })
                    .frame(width: frame.width, height: 2)
                    .offset(x: frame.minX, y: room.size.height - 1)
                    .opacity(isShown ? 1 : 0)
                    .animation(.easeOut(duration: 0.2), value: active)
                    .animation(.easeOut(duration: 0.2), value: isShown)
            }
        }
        .allowsHitTesting(false)
    }
}

/// One date to type, as wide as what it is written with.
private struct DateInput: View {
    let model: DatePickerModel
    let field: Int
    let setup: DatePickerSetup
    let isOn: Bool
    let ink: Color?
    let focus: FocusState<Int?>.Binding
    let show: (Int) -> Void

    var body: some View {
        let preview = model.preview(field)
        ZStack(alignment: .leading) {
            // What it has room for: its placeholder, a date, and what it says.
            ForEach([placeholder, sample, text], id: \.self) { SwiftUI.Text(verbatim: $0).lineLimit(1) }
                .padding(.trailing, 6)
                .hidden()
                .accessibilityHidden(true)
            input.opacity(preview == nil ? 1 : 0)
            if let preview {
                SwiftUI.Text(verbatim: preview).lineLimit(1).foregroundStyle(.textPlaceholder).allowsHitTesting(false)
            }
        }
        .monospacedDigit()
        .foregroundStyle(ink ?? (isOn ? .textPrimary : .textQuaternary))
        .frame(maxWidth: setup.block ? .infinity : nil, alignment: .leading)
    }

    @ViewBuilder private var input: some View {
        if setup.inputReadOnly {
            SwiftUI.Text(verbatim: text.isEmpty ? placeholder : text)
                .lineLimit(1)
                .foregroundStyle(text.isEmpty ? Color.textPlaceholder : ink ?? (isOn ? .textPrimary : .textQuaternary))
                .frame(maxWidth: .infinity, alignment: .leading)
                .modifier(DateReadOnlyInput(field: field, focus: focus, isOn: isOn, show: show))
        } else {
            TextField("", text: Binding(get: { text }, set: typed), prompt: inputPrompt(placeholder))
                .textFieldStyle(.plain)
                .labelsHidden()
                .focused(focus, equals: field)
                .disabled(!isOn)
                .onSubmit { show(field) }
                .onKeyPress(.downArrow) {
                    guard !model.isOpen else { return .ignored }
                    show(field)
                    return .handled
                }
                .accessibilityLabel(setup.label ?? placeholder)
        }
    }

    private var text: String { model.texts.indices.contains(field) ? model.texts[field] : "" }

    private var placeholder: String { setup.placeholders.indices.contains(field) ? setup.placeholders[field] : "" }

    private var sample: String {
        setup.text.write(Date(timeIntervalSince1970: 1_600_000_000), setup.writing)
    }

    /// Typing opens the card, which follows what is typed.
    private func typed(_ text: String) {
        guard text != self.text else { return }
        show(field)
        model.type(text, field)
    }
}

/// Focus and keys for a field that is not typed in.
private struct DateReadOnlyInput: ViewModifier {
    let field: Int
    let focus: FocusState<Int?>.Binding
    let isOn: Bool
    let show: (Int) -> Void

    func body(content: Content) -> some View {
        content
            .focusable(isOn)
            .focused(focus, equals: field)
            .focusEffectDisabled()
            .onKeyPress(keys: [.space, .return, .downArrow]) { _ in
                show(field)
                return .handled
            }
    }
}

/// The dates picked of several, as tags that wrap, or as many as there is room or leave for and a count of the rest.
private struct DateTags: View {
    let model: DatePickerModel
    let setup: DatePickerSetup
    let isOn: Bool
    let clicks: DateInputAnchors

    var body: some View {
        let dates = model.draft.compactMap { $0 }
        Group {
            if dates.isEmpty {
                SwiftUI.Text(verbatim: setup.placeholders.first ?? "").lineLimit(1).foregroundStyle(.textPlaceholder)
            } else {
                switch setup.maxTagCount {
                case nil: wrapped(dates, dates.count)
                case let .count(count): wrapped(dates, min(max(count, 0), dates.count))
                case .responsive:
                    // The most tags that fit on one line.
                    ViewThatFits(in: .horizontal) {
                        ForEach((0 ... dates.count).reversed(), id: \.self) { count in
                            HStack(spacing: 4) { tags(dates, count) }
                        }
                    }
                }
            }
        }
        .padding(.vertical, 3)
        .frame(minWidth: 96, maxWidth: setup.block ? .infinity : nil, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .contain)
        .accessibilityLabel(setup.label ?? setup.placeholders.first ?? "")
    }

    /// One line as wide as its tags, or as many lines as the width takes.
    private func wrapped(_ dates: [Date], _ count: Int) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 4) { tags(dates, count) }
            SelectWrapLayout(spacing: 4) { tags(dates, count) }
        }
    }

    @ViewBuilder private func tags(_ dates: [Date], _ count: Int) -> some View {
        ForEach(dates.prefix(count), id: \.self) { date in
            let text = setup.text.write(date, setup.writing)
            if let own = setup.tagRender {
                own(date, text) { model.remove(date) }
            } else {
                DateTag(text: text, size: setup.size, isOn: isOn, clicks: clicks) { model.remove(date) }
            }
        }
        if count < dates.count {
            DateTag(text: "+ \(dates.count - count) ...", size: setup.size, isOn: false, clicks: clicks) {}
        }
    }
}

private struct DateTag: View {
    let text: String
    let size: InputSize
    let isOn: Bool
    let clicks: DateInputAnchors
    let remove: () -> Void

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 4) {
            SwiftUI.Text(verbatim: text).monospacedDigit().lineLimit(1)
            if isOn {
                SwiftUI.Button(action: remove) {
                    Icon(.cancel01, size: 10, color: isHovered ? .textPrimary : .textTertiary)
                        .contentShape(Rectangle().inset(by: -3))
                }
                .buttonStyle(.plain)
                .focusable(false)
                .onHover { inside in
                    isHovered = inside
                    clicks.isOnButton = inside
                }
                .onDisappear { if isHovered { clicks.isOnButton = false } }
                .accessibilityLabel("Remove \(text)")
            }
        }
        .font(.app(size: size == .large ? 14 : 12))
        .foregroundStyle(.textPrimary)
        .fixedSize()
        .padding(.leading, 8)
        .padding(.trailing, isOn ? 6 : 8)
        .frame(height: height)
        .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(DateCardMetrics.tint))
    }

    /// 8 points less than the field, which one line of tags then leaves as tall as an input.
    private var height: CGFloat {
        switch size {
        case .small: 16
        case .middle: 24
        case .large: 32
        }
    }
}
