/// An icon of the Hugeicons collection (the free stroke-rounded set, MIT), such as `.home01`.
public struct Hugeicon: RawRepresentable, CaseIterable, Hashable, Sendable {
    /// The icon's name in the collection, such as `home-01`.
    public let rawValue: String

    /// The icon of that name, `nil` when the collection has none.
    public init?(rawValue: String) {
        guard HugeiconLibrary.has(rawValue) else { return nil }
        self.rawValue = rawValue
    }

    /// An icon the collection is known to have.
    init(named name: String) {
        rawValue = name
    }

    /// Every icon of the collection, by name.
    public static var allCases: [Hugeicon] {
        HugeiconLibrary.names.map(Self.init(named:))
    }
}
