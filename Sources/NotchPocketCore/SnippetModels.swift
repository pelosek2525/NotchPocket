import Foundation

public struct SnippetItem: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var title: String
    public var keyword: String
    public var body: String
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        keyword: String = "",
        body: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.keyword = keyword
        self.body = body
        self.createdAt = createdAt
    }

    public static let defaults: [SnippetItem] = [
        SnippetItem(
            title: "Email sign-off",
            keyword: "sig",
            body: "Díky moc a hezký den!\n\nS pozdravem,"
        ),
        SnippetItem(
            title: "Bank / IBAN",
            keyword: "iban",
            body: "CZ00 0000 0000 0000 0000 0000"
        ),
        SnippetItem(
            title: "Quick meeting reply",
            keyword: "call",
            body: "Jsem teď na krátkém callu, ozvu se hned potom."
        )
    ]
}

public enum SnippetSearch {
    public static func filter(_ snippets: [SnippetItem], query: String) -> [SnippetItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return snippets }
        return snippets.filter { snippet in
            snippet.title.lowercased().contains(q)
                || snippet.keyword.lowercased().contains(q)
                || snippet.body.lowercased().contains(q)
        }
    }
}
