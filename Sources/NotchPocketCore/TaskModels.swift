import Foundation

public struct TaskItem: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var title: String
    public var isDone: Bool
    public var createdAt: Date
    public var completedAt: Date?
    public var estimatedMinutes: Int?

    public init(
        id: UUID = UUID(),
        title: String,
        isDone: Bool = false,
        createdAt: Date = Date(),
        completedAt: Date? = nil,
        estimatedMinutes: Int? = 25
    ) {
        self.id = id
        self.title = title
        self.isDone = isDone
        self.createdAt = createdAt
        self.completedAt = completedAt
        self.estimatedMinutes = estimatedMinutes
    }
}

public enum TaskAnalytics {
    public static func todoCount(in tasks: [TaskItem]) -> Int {
        tasks.filter { !$0.isDone }.count
    }

    public static func doneCount(in tasks: [TaskItem]) -> Int {
        tasks.filter { $0.isDone }.count
    }

    public static func todayTasks(from tasks: [TaskItem], calendar: Calendar = .current, now: Date = Date()) -> [TaskItem] {
        tasks.filter { task in
            if !task.isDone { return true }
            let completed = task.completedAt ?? task.createdAt
            return calendar.isDate(completed, inSameDayAs: now)
        }
    }

    public static func sorted(_ tasks: [TaskItem]) -> [TaskItem] {
        tasks.sorted { lhs, rhs in
            if lhs.isDone != rhs.isDone { return !lhs.isDone }
            return lhs.createdAt > rhs.createdAt
        }
    }
}
