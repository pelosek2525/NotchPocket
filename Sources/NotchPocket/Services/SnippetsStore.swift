import AppKit
import Foundation
import Observation
import NotchPocketCore

@MainActor
@Observable
final class SnippetsStore {
    private let filename = "snippets.json"
    var items: [SnippetItem] = []

    init() {
        if let loaded = AppStorageDirectory.load([SnippetItem].self, from: filename), !loaded.isEmpty {
            items = loaded
        } else {
            items = SnippetItem.defaults
        }
    }

    func add(title: String, keyword: String, body: String) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanBody = body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanBody.isEmpty else { return }
        let item = SnippetItem(
            title: cleanTitle.isEmpty ? String(cleanBody.prefix(24)) : cleanTitle,
            keyword: keyword.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
            body: cleanBody
        )
        items.insert(item, at: 0)
        persist()
    }

    func delete(_ id: UUID) {
        items.removeAll { $0.id == id }
        persist()
    }

    func copy(_ item: SnippetItem) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(item.body, forType: .string)
    }

    func search(_ query: String) -> [SnippetItem] {
        SnippetSearch.filter(items, query: query)
    }

    private func persist() {
        AppStorageDirectory.save(items, to: filename)
    }
}
