import Foundation
import NoraUI

/// The rows LobeHub UI's demos of Table use.
struct UsageRow: Identifiable {
    let id: Int
    let model: String
    let provider: String
    let calls: Int
    let spend: Double
    let description: String

    static let providers = ["OpenAI", "Anthropic", "Google", "DeepSeek", "Qwen"]

    /// More than fifty, so the pager offers other page sizes.
    static let all: [UsageRow] = (0 ..< 60).map { index in
        let provider = providers[index % providers.count]
        return UsageRow(
            id: index,
            model: "\(provider.lowercased())-model-\(String(format: "%02d", index + 1))",
            provider: provider,
            calls: (index * 7919) % 60000 + 1000,
            spend: Double((index * 3571) % 30000 + 500) / 100,
            description: "\(provider) model #\(index + 1), billed per million tokens and routed through the default gateway."
        )
    }
}

struct PersonRow: Identifiable {
    let id: String
    var name: String
    var age: Int
    var address: String
    var tags: [String] = []
    var children: [PersonRow]?

    static let few: [PersonRow] = [
        .init(id: "1", name: "John Brown", age: 32, address: "New York No. 1 Lake Park", tags: ["nice", "developer"]),
        .init(id: "2", name: "Jim Green", age: 42, address: "London No. 1 Lake Park", tags: ["kawaii"]),
        .init(id: "3", name: "Joe Black", age: 32, address: "Sydney No. 1 Lake Park", tags: ["cool", "teacher"]),
        .init(id: "4", name: "Jim Red", age: 32, address: "London No. 2 Lake Park"),
    ]

    static let park: [PersonRow] = (0 ..< 46).map {
        .init(id: "\($0)", name: $0 == 1 ? "Disabled User" : "Edward King \($0)", age: 32 + $0 % 10, address: "London, Park Lane no. \($0)")
    }

    static let family: [PersonRow] = [
        .init(id: "1", name: "John Brown sr.", age: 60, address: "New York No. 1 Lake Park", children: [
            .init(id: "11", name: "John Brown", age: 42, address: "New York No. 2 Lake Park"),
            .init(id: "12", name: "John Brown jr.", age: 30, address: "New York No. 3 Lake Park", children: [
                .init(id: "121", name: "Jimmy Brown", age: 16, address: "New York No. 3 Lake Park"),
            ]),
            .init(id: "13", name: "Jim Green sr.", age: 72, address: "London No. 1 Lake Park", children: [
                .init(id: "131", name: "Jim Green", age: 42, address: "London No. 2 Lake Park", children: [
                    .init(id: "1311", name: "Jim Green jr.", age: 25, address: "London No. 3 Lake Park"),
                    .init(id: "1312", name: "Jimmy Green sr.", age: 18, address: "London No. 4 Lake Park"),
                ]),
            ]),
        ]),
        .init(id: "2", name: "Joe Black", age: 32, address: "Sydney No. 1 Lake Park"),
    ]
}

struct ScoreRow: Identifiable {
    let id: Int
    let name: String
    let math: Int
    let english: Int
    let address: String

    static let all: [ScoreRow] = [
        .init(id: 1, name: "John Brown", math: 60, english: 70, address: "New York No. 1 Lake Park"),
        .init(id: 2, name: "Jim Green", math: 66, english: 89, address: "London No. 1 Lake Park"),
        .init(id: 3, name: "Joe Black", math: 90, english: 70, address: "Sydney No. 1 Lake Park"),
        .init(id: 4, name: "Jim Red", math: 99, english: 89, address: "London No. 2 Lake Park"),
        .init(id: 5, name: "Joe Yellow", math: 60, english: 95, address: "New York No. 2 Lake Park"),
    ]
}

struct UserRow: Identifiable {
    let id: Int
    let name: String
    let gender: String
    let email: String

    private static let first = ["Ada", "Bob", "Cleo", "Dan", "Eve", "Finn", "Gia", "Hugo", "Iris", "Jude", "Kai"]
    private static let last = ["Stone", "Reed", "Hale", "Moss", "Vale", "Lark"]

    static let all: [UserRow] = (0 ..< 46).map { index in
        let name = "\(first[(index * 7) % first.count]) \(last[index % last.count])"
        return UserRow(
            id: index + 1, name: name, gender: index % 3 == 0 ? "male" : "female",
            email: "\(name.lowercased().replacingOccurrences(of: " ", with: "."))\(index)@example.com"
        )
    }

    /// Stands in for a server: sorts, filters and cuts out the page itself, after a while.
    static func fetch(_ query: TableQuery) async throws -> (rows: [UserRow], total: Int) {
        try await Task.sleep(for: .milliseconds(600))
        var rows = all
        if let genders = query.filters["gender"], !genders.isEmpty { rows = rows.filter { genders.contains($0.gender) } }
        if let sort = query.sorts.first {
            let field: (UserRow) -> String = { sort.key == "name" ? $0.name : $0.email }
            rows.sort { sort.order == .ascend ? field($0) < field($1) : field($0) > field($1) }
        }
        return (Array(rows.dropFirst((query.page - 1) * query.pageSize).prefix(query.pageSize)), rows.count)
    }
}

struct SurfaceRow: Identifiable {
    let id: Int
    let model: String
    let provider: String
    let note: String
    let tokens: Int
    let spend: Double

    static let all: [SurfaceRow] = (0 ..< 12).map { index in
        SurfaceRow(
            id: index, model: "model-\(index + 1)", provider: ["OpenAI", "Anthropic", "Google", "Mistral"][index % 4],
            note: index % 3 == 0
                ? "A longer note that wraps onto a second line, so the other cells of this row show the vertical centering."
                : "Short note",
            tokens: 1200 * (index + 3), spend: 12.5 * Double(index + 1)
        )
    }
}

struct RegionRow: Identifiable {
    var id: String { model }
    let model: String
    let provider: String
    let region: String
    let tokens: Int

    static let all: [RegionRow] = [
        .init(model: "gpt-5", provider: "OpenAI", region: "us-east", tokens: 12000),
        .init(model: "gpt-5-mini", provider: "OpenAI", region: "us-east", tokens: 8400),
        .init(model: "o4", provider: "OpenAI", region: "eu-west", tokens: 3100),
        .init(model: "claude-opus", provider: "Anthropic", region: "us-west", tokens: 9800),
        .init(model: "claude-sonnet", provider: "Anthropic", region: "us-west", tokens: 15200),
        .init(model: "gemini-pro", provider: "Google", region: "asia", tokens: 6600),
        .init(model: "gemini-flash", provider: "Google", region: "asia", tokens: 4300),
        .init(model: "gemini-nano", provider: "Google", region: "asia", tokens: 900),
    ]

    /// How many rows a cell takes: all those after it that say the same, and none if one before it does.
    static func span(_ field: KeyPath<RegionRow, String>) -> (RegionRow, Int) -> TableCellSpan {
        { row, index in
            let value = row[keyPath: field]
            if index > 0, all[index - 1][keyPath: field] == value { return .init(rows: 0) }
            return .init(rows: all[index...].prefix { $0[keyPath: field] == value }.count)
        }
    }
}

struct LoanRow: Identifiable {
    var id: String { name }
    let name: String
    let borrow: Int
    let repayment: Int

    static let all: [LoanRow] = [
        .init(name: "John Brown", borrow: 10, repayment: 33), .init(name: "Jim Green", borrow: 100, repayment: 0),
        .init(name: "Joe Black", borrow: 10, repayment: 10), .init(name: "Jim Red", borrow: 75, repayment: 45),
    ]
}
