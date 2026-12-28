import SwiftUI

/// When a field is checked.
public enum FormValidateOn: String, CaseIterable, Sendable {
    /// As it loses the focus once edited, or after a submit was tried; then at every change while
    /// it has an error. A field nobody touched says nothing.
    case auto
    /// At every change.
    case change
    /// Whenever it loses the focus.
    case blur
    /// Only as the form is submitted.
    case submit
}

/// Whether a field must be filled in: `true`, or a message of your own.
public enum FormRequired: ExpressibleByBooleanLiteral, ExpressibleByStringLiteral, Equatable, Sendable {
    case optional
    case required(String)

    public init(booleanLiteral value: Bool) {
        self = value ? .required("This field is required") : .optional
    }

    public init(stringLiteral value: String) {
        self = .required(value)
    }

    var message: String? { if case let .required(message) = self { message } else { nil } }
}

/// The rules a whole form is checked by, each naming the field its message belongs to.
public typealias FormSchema<Values> = [FormRule<Values>]

/// One rule of a form's schema. The first message for a field is the one it shows.
@MainActor
public struct FormRule<Values> {
    let check: @MainActor (Values) async -> [(path: PartialKeyPath<Values>, message: String)]

    /// Checks one field.
    public static func rule<Value>(
        _ path: KeyPath<Values, Value>, _ check: @escaping @MainActor (Value) async -> String?
    ) -> Self {
        Self { values in
            guard let message = await check(values[keyPath: path]) else { return [] }
            return [(path, message)]
        }
    }

    /// Checks a field of every row of a list.
    public static func rows<Row, Value>(
        _ list: KeyPath<Values, [Row]>, _ field: KeyPath<Row, Value>, _ check: @escaping @MainActor (Value) async -> String?
    ) -> Self {
        Self { values in
            var problems: [(path: PartialKeyPath<Values>, message: String)] = []
            for (index, row) in values[keyPath: list].enumerated() {
                guard let message = await check(row[keyPath: field]) else { continue }
                problems.append((list.appending(path: \[Row][index]).appending(path: field), message))
            }
            return problems
        }
    }

    /// Checks fields against each other.
    public static func form(_ check: @escaping @MainActor (Values) async -> [PartialKeyPath<Values>: String]) -> Self {
        Self { values in await check(values).map { ($0.key, $0.value) } }
    }
}

/// What checking a form found.
@MainActor
public struct FormValidation<Values> {
    public let errors: [PartialKeyPath<Values>: String]
    public var isValid: Bool { errors.isEmpty }
}

/// Where a field's value is: a property of the form's values, or of a row of one of its lists.
@MainActor
public struct FormPath<Values, Value: Equatable> {
    let path: WritableKeyPath<Values, Value>
    /// The list the value is a row's of, and whether the row is still there.
    var list: PartialKeyPath<Values>?
    var exists: (Values) -> Bool = { _ in true }
    /// Copies the value, or its whole list, from one set of values to another.
    let copy: (Values, inout Values) -> Void

    public init(_ path: WritableKeyPath<Values, Value>) {
        self.path = path
        copy = { $1[keyPath: path] = $0[keyPath: path] }
    }

    init<Row: Equatable>(list: WritableKeyPath<Values, [Row]>, index: Int, field: WritableKeyPath<Row, Value>) {
        path = list.appending(path: \[Row][index]).appending(path: field)
        self.list = list
        exists = { $0[keyPath: list].indices.contains(index) }
        copy = { $1[keyPath: list] = $0[keyPath: list] }
    }

    func read(_ values: Values) -> Value? {
        exists(values) ? values[keyPath: path] : nil
    }

    func differs(_ old: Values, _ new: Values) -> Bool { read(old) != read(new) }
}

/// Whether a required field was left out: nil, no text, or nothing in a list.
func isEmptyFormValue(_ value: Any) -> Bool {
    let mirror = Mirror(reflecting: value)
    if mirror.displayStyle == .optional {
        guard let wrapped = mirror.children.first?.value else { return true }
        return isEmptyFormValue(wrapped)
    }
    if let collection = value as? any Collection { return collection.isEmpty }
    return false
}
