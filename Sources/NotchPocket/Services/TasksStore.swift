import Foundation
import Observation
import NotchPocketCore

@MainActor
@Observable
final class TasksStore {
    private let filename = "tasks.json"
    var items: [TaskItem] = []

    init() {
        if let loaded = AppStorageDirectory.load([TaskItem].self, from: filename) {
            items = TaskAnalytics.sorted(loaded)
        } else {
            items = [
                TaskItem(title: "Try hovering the notch or pressing ⌥Space", estimatedMinutes: 5),
                TaskItem(title: "Add an API key for Quick AI Chat", estimatedMinutes: 10)
            ]
        }
    }

    var todoCount: Int { TaskAnalytics.todoCount(in: items) }
    var doneCount: Int { TaskAnalytics.doneCount(in: items) }
    var todayItems: [TaskItem] { TaskAnalytics.sorted(TaskAnalytics.todayTasks(from: items)) }

    func add(title: String, minutes: Int = 25) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        items.insert(TaskItem(title: trimmed, estimatedMinutes: minutes), at: 0)
        persist()
    }

    func toggle(_ id: UUID) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        items[idx].isDone.toggle()
        items[idx].completedAt = items[idx].isDone ? Date() : nil
        items = TaskAnalytics.sorted(items)
        persist()
    }

    func delete(_ id: UUID) {
        items.removeAll { $0.id == id }
        persist()
    }

    func clearDone() {
        items.removeAll { $0.isDone }
        persist()
    }

    private func persist() {
        AppStorageDirectory.save(items, to: filename)
    }
}
