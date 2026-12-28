import SwiftUI

/// What a select does: the values it holds, choosing and clearing them, tags, and the popup.
extension Select {
    var values: [Value] {
        switch selection {
        case let .single(binding, _):
            guard let binding else { return uncontrolled }
            return binding.wrappedValue.map { [$0] } ?? []
        case let .multiple(binding, _, _, _):
            return binding?.wrappedValue ?? uncontrolled
        }
    }

    var mode: SelectMode? {
        guard case let .multiple(_, mode, _, _) = selection else { return nil }
        return mode
    }

    var isInteractive: Bool {
        !isOff && !config.readOnly
    }

    var isOff: Bool { config.disabled || !isEnabled }

    var options: [SelectOption<Value>] {
        config.options.flattenedOptions()
    }

    func option(for value: Value) -> SelectOption<Value>? {
        options.first { $0.value == value }
    }

    /// The text a value shows as: its option's, else the value itself, as a typed tag is.
    func text(for value: Value) -> String {
        if let option = option(for: value) { return option.searchText }
        return (value as? String) ?? String(describing: value)
    }

    func set(_ values: [Value]) {
        guard values != self.values else { return }
        switch selection {
        case let .single(binding, onChange):
            if let binding { binding.wrappedValue = values.first } else { uncontrolled = values }
            onChange?(values.first)
        case let .multiple(binding, _, _, onChange):
            if let binding { binding.wrappedValue = values } else { uncontrolled = values }
            onChange?(values)
        }
        model.selected = values
    }

    /// Chooses `value`: the one value of a single select, which then closes; a value added or
    /// taken away in a multiple one, which stays open.
    func choose(_ value: Value) {
        guard mode != nil else {
            if !values.contains(value) { config.onSelect?(value) }
            set([value])
            popup.close()
            return
        }
        if values.contains(value) {
            set(values.filter { $0 != value })
        } else {
            config.onSelect?(value)
            set(values + [value])
        }
        if mode == .tags { model.search = "" }
    }

    func clear() {
        set([])
        model.search = ""
    }

    func remove(_ value: Value) {
        set(values.filter { $0 != value })
    }

    // MARK: Tags

    /// Adds what was typed as a tag, when typed tags can be values.
    func addTag(_ text: String) {
        let tag = text.trimmingCharacters(in: .whitespaces)
        guard !tag.isEmpty, let value = tag as? Value else {
            model.search = ""
            return
        }
        if !values.contains(value) {
            config.onSelect?(value)
            set(values + [value])
        }
        model.search = ""
    }

    /// Ends a tag at each separator as it is typed, keeping what follows the last one.
    func typed(_ text: String) {
        guard case let .multiple(_, .tags, separators, _) = selection,
              let split = SelectTags.split(text, separators: separators) else { return }
        split.tags.forEach(addTag)
        model.search = split.rest
    }

    // MARK: Popup

    func toggle() {
        popup.isShown ? popup.close() : show()
    }

    func show() {
        guard isInteractive, config.open != false, !popup.isShown else { return }
        model.options = config.options
        model.filter = config.filterOption
        model.indicator = config.selectedIndicatorVariant
        model.searchInPopup = config.showSearch && mode != .tags
        model.isMultiple = mode != nil
        model.isTags = mode == .tags
        model.optionRender = config.optionRender
        model.selected = values
        if mode != .tags { model.search = "" }
        model.resetHighlight()
        model.choose = { choose($0) }
        model.searchChanged = { config.onSearch?($0) }

        let placement = SelectPopupWindow<Value>.Placement(
            behavior: mode == nil ? config.behaviorVariant : .default,
            width: config.popupMatchSelectWidth,
            listHeight: config.listHeight,
            size: config.size
        )
        popup.show(model, placement: placement) {
            model.isOpen = false
            if mode != .tags { model.search = "" }
            config.onOpenChange?(false)
        }
        guard popup.isShown else { return }
        model.isOpen = true
        config.onOpenChange?(true)
    }
}
