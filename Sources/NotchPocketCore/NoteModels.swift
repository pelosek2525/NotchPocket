import Foundation

public struct NoteItem: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var title: String
    public var body: String
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        title: String = "Quick Note",
        body: String = "",
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.updatedAt = updatedAt
    }

    public var wordCount: Int {
        body.split { $0.isWhitespace || $0.isNewline }.count
    }

    public var charCount: Int {
        body.count
    }

    public var previewLine: String {
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "Empty note" }
        return trimmed.components(separatedBy: .newlines).first ?? trimmed
    }
}

public enum WritingStreakCalculator {
    public static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        let y = comps.year ?? 1970
        let m = comps.month ?? 1
        let d = comps.day ?? 1
        return String(format: "%04d-%02d-%02d", y, m, d)
    }

    public static func streak(activeDayKeys: Set<String>, today: Date = Date(), calendar: Calendar = .current) -> Int {
        guard !activeDayKeys.isEmpty else { return 0 }
        var cursor = calendar.startOfDay(for: today)
        if !activeDayKeys.contains(dayKey(for: cursor, calendar: calendar)) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor),
                  activeDayKeys.contains(dayKey(for: yesterday, calendar: calendar)) else {
                return 0
            }
            cursor = yesterday
        }

        var count = 0
        while activeDayKeys.contains(dayKey(for: cursor, calendar: calendar)) {
            count += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prev
        }
        return count
    }
}
