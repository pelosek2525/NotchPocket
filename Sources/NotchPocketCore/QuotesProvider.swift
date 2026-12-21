import Foundation

public struct DailyQuote: Equatable, Sendable {
    public let text: String
    public let author: String

    public init(_ text: String, _ author: String) {
        self.text = text
        self.author = author
    }
}

public enum QuotesProvider {
    public static let quotes: [DailyQuote] = [
        DailyQuote("Education is the most powerful weapon you can use to change the world.", "Nelson Mandela"),
        DailyQuote("Simplicity is about subtracting the obvious and adding the meaningful.", "John Maeda"),
        DailyQuote("Focus is saying no to a hundred good ideas.", "Steve Jobs"),
        DailyQuote("Small daily improvements over time lead to stunning results.", "Robin Sharma"),
        DailyQuote("Make it work, make it right, make it fast.", "Kent Beck"),
        DailyQuote("What gets measured gets managed.", "Peter Drucker"),
        DailyQuote("The secret of getting ahead is getting started.", "Mark Twain"),
        DailyQuote("Less, but better.", "Dieter Rams"),
        DailyQuote("Discipline is choosing between what you want now and what you want most.", "Abraham Lincoln"),
        DailyQuote("Work smart enough that your tools carry half the weight.", "NotchPocket"),
        DailyQuote("Done is better than perfect.", "Sheryl Sandberg"),
        DailyQuote("Clarity precedes mastery.", "Robin Sharma")
    ]

    public static func thoughtOfTheDay(for date: Date = Date(), calendar: Calendar = .current) -> DailyQuote {
        let day = calendar.ordinality(of: .day, in: .year, for: date) ?? 1
        return quotes[(day - 1) % quotes.count]
    }

    public static func paceMessage(todoCount: Int, doneCount: Int, activeTimers: Int) -> String {
        if activeTimers > 0 {
            return "Deep focus active — stay in the flow."
        }
        if doneCount >= 5 {
            return "Strong momentum today — \(doneCount) tasks wrapped."
        }
        if todoCount == 0 && doneCount > 0 {
            return "Inbox zero — everything for today is done!"
        }
        return "Steady pace — you've got this."
    }
}
