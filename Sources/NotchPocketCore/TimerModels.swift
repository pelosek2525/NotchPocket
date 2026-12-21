import Foundation

public struct CountdownTimer: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var label: String
    public var totalSeconds: Int
    public var remainingSeconds: Int
    public var isRunning: Bool
    public var colorHex: String
    public var linkedTaskId: UUID?

    public init(
        id: UUID = UUID(),
        label: String,
        totalSeconds: Int,
        remainingSeconds: Int? = nil,
        isRunning: Bool = true,
        colorHex: String = "#FF9F0A",
        linkedTaskId: UUID? = nil
    ) {
        self.id = id
        self.label = label
        self.totalSeconds = max(1, totalSeconds)
        self.remainingSeconds = min(max(0, remainingSeconds ?? totalSeconds), max(1, totalSeconds))
        self.isRunning = isRunning
        self.colorHex = colorHex
        self.linkedTaskId = linkedTaskId
    }

    public var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return min(max(1.0 - Double(remainingSeconds) / Double(totalSeconds), 0), 1)
    }

    public var isFinished: Bool {
        remainingSeconds <= 0
    }

    public var formattedRemaining: String {
        Self.format(seconds: remainingSeconds)
    }

    public static func format(seconds: Int) -> String {
        let clamped = max(0, seconds)
        let h = clamped / 3600
        let m = (clamped % 3600) / 60
        let s = clamped % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }
}

public struct TimerPreset: Identifiable, Equatable, Sendable {
    public let id: String
    public let label: String
    public let seconds: Int
    public let colorHex: String

    public init(label: String, seconds: Int, colorHex: String) {
        self.id = "\(label)-\(seconds)"
        self.label = label
        self.seconds = seconds
        self.colorHex = colorHex
    }

    public static let defaults: [TimerPreset] = [
        TimerPreset(label: "Break", seconds: 5 * 60, colorHex: "#30D158"),
        TimerPreset(label: "Quick", seconds: 10 * 60, colorHex: "#64D2FF"),
        TimerPreset(label: "Sprint", seconds: 15 * 60, colorHex: "#BF5AF2"),
        TimerPreset(label: "Pomodoro", seconds: 25 * 60, colorHex: "#FF9F0A"),
        TimerPreset(label: "Deep Work", seconds: 45 * 60, colorHex: "#FF375F")
    ]
}
