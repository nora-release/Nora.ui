/// One go at a picker, from entering a field to having its value, or both of a range's: what each
/// thing done comes to, whether the value changes, goes to the next field, is taken or is undone.
///
/// After rc-picker's `useRangeValueChange`, but that a field left as it was never holds the focus,
/// and that closing the card ends the go rather than opening it again at the next field.
struct DateFieldTurn: Equatable {
    enum Source {
        /// Typed.
        case input
        /// Return in the field.
        case submit
        /// Tab out of the field.
        case leave
        /// A cell that is a step on the way, as a date still to have its time.
        case step
        /// The cell that is the value.
        case pick
        /// The OK button, or Now.
        case confirm
        case closed
        case escape
        /// Another field was entered.
        case enter
    }

    enum Action: Equatable {
        case modify
        /// The field is done; the next one is not entered yet.
        case submitCurrent
        case submitAndGoOn
        case finish
        case none
        /// The field was left as it was and has no value: the go starts over at the one entered.
        case startOver
        /// What was not confirmed is undone, and the field entered is next.
        case resetCurrentAndGoOn
        case resetAll
    }

    struct Rules {
        var fieldCount = 1
        var needConfirm = false
        var allowEmpty = [false]
    }

    /// The field being picked; nil between goes.
    private(set) var current: Int?
    /// The fields this go has been through, in order.
    private(set) var visited: [Int] = []
    private var modified: Set<Int> = []
    private var confirmed: Int?

    /// Starts a go at the first thing done, but for a close.
    mutating func begin(_ index: Int, _ source: Source) {
        guard current == nil, source != .closed, source != .escape else { return }
        visit(index)
    }

    /// Enters a field, whose value has not changed yet.
    mutating func visit(_ index: Int) {
        current = index
        modified.remove(index)
        if !visited.contains(index) { visited.append(index) }
    }

    mutating func modify(_ index: Int) {
        if !visited.contains(index) { visited.append(index) }
        modified.insert(index)
        if confirmed == index { confirmed = nil }
    }

    mutating func confirm(_ index: Int) { confirmed = index }

    /// Forgets a field that was entered and left as it was.
    mutating func forget(_ index: Int) {
        visited.removeAll { $0 == index }
        modified.remove(index)
        if confirmed == index { confirmed = nil }
    }

    func isDone(_ rules: Rules) -> Bool { visited.count >= rules.fieldCount }

    /// What `source` at the field `index` comes to; `isEmpty` is whether the field being picked has no value then.
    func resolve(_ index: Int, _ source: Source, isEmpty: Bool, _ rules: Rules) -> Action {
        if source == .escape { return .resetAll }
        guard let current else { return source == .closed ? .resetAll : .none }
        let mayStayEmpty = rules.allowEmpty[current]
        let canGoOn = !isEmpty || mayStayEmpty
        switch source {
        case .enter:
            guard index != current, rules.fieldCount > 1 else { return .none }
            if rules.needConfirm, modified.contains(current), confirmed != current {
                return mayStayEmpty ? .resetCurrentAndGoOn : .none
            }
            return canGoOn ? .submitAndGoOn : .startOver
        case .closed:
            guard index == current else { return .none }
            return closing(current, canGoOn: canGoOn, mayStayEmpty: mayStayEmpty, rules)
        case .input, .step:
            return index == current ? .modify : .none
        case .pick:
            guard index == current else { return .none }
            return rules.needConfirm ? .modify : .submitAndGoOn
        case .leave:
            return index == current && canGoOn ? .submitCurrent : .none
        case .submit, .confirm:
            return index == current && canGoOn ? .submitAndGoOn : .none
        case .escape:
            return .resetAll
        }
    }

    private func closing(_ current: Int, canGoOn: Bool, mayStayEmpty: Bool, _ rules: Rules) -> Action {
        guard !modified.isEmpty else { return .finish }
        guard rules.needConfirm else { return canGoOn ? .submitAndGoOn : .resetAll }
        guard isDone(rules), canGoOn else { return .resetAll }
        guard modified.contains(current) else { return .submitAndGoOn }
        return mayStayEmpty ? .resetCurrentAndGoOn : .resetAll
    }
}
