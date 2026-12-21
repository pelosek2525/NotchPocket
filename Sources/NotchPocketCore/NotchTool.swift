import Foundation

public enum NotchTool: String, CaseIterable, Identifiable, Codable, Sendable {
    case home
    case tasks
    case timers
    case calendar
    case stats
    case screenTime
    case weather
    case clipboard
    case files
    case notes
    case units
    case emoji
    case message
    case sounds
    case aiChat

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .home: return "Home"
        case .tasks: return "Tasks"
        case .timers: return "Timers"
        case .calendar: return "Calendar"
        case .stats: return "Stats"
        case .screenTime: return "Screen Time"
        case .weather: return "Weather"
        case .clipboard: return "Clipboard"
        case .files: return "Files"
        case .notes: return "Notes"
        case .units: return "Units"
        case .emoji: return "Emoji"
        case .message: return "LED Message"
        case .sounds: return "Sounds"
        case .aiChat: return "AI Chat"
        }
    }

    public var shortTitle: String {
        switch self {
        case .screenTime: return "Time"
        case .clipboard: return "Clip"
        case .message: return "LED"
        case .aiChat: return "AI"
        default: return title
        }
    }

    public var symbolName: String {
        switch self {
        case .home: return "house.fill"
        case .tasks: return "checklist"
        case .timers: return "timer"
        case .calendar: return "calendar"
        case .stats: return "gauge.with.dots.needle.67percent"
        case .screenTime: return "chart.bar.fill"
        case .weather: return "cloud.sun.fill"
        case .clipboard: return "doc.on.clipboard.fill"
        case .files: return "arrow.triangle.2.circlepath.doc.on.clipboard"
        case .notes: return "note.text"
        case .units: return "ruler.fill"
        case .emoji: return "face.smiling.fill"
        case .message: return "text.bubble.fill"
        case .sounds: return "waveform"
        case .aiChat: return "sparkles"
        }
    }

    public var accentHex: String {
        switch self {
        case .home: return "#F5A623"
        case .tasks: return "#34C759"
        case .timers: return "#FF9F0A"
        case .calendar: return "#FF453A"
        case .stats: return "#30D158"
        case .screenTime: return "#64D2FF"
        case .weather: return "#5AC8FA"
        case .clipboard: return "#0A84FF"
        case .files: return "#BF5AF2"
        case .notes: return "#FFD60A"
        case .units: return "#8E8E93"
        case .emoji: return "#FFD426"
        case .message: return "#FF375F"
        case .sounds: return "#5E5CE6"
        case .aiChat: return "#D97757"
        }
    }

    public var searchKeywords: [String] {
        switch self {
        case .home: return ["home", "dashboard", "now playing", "music", "overview", "domu"]
        case .tasks: return ["tasks", "todo", "to do", "checklist", "ukoly", "úkoly"]
        case .timers: return ["timer", "pomodoro", "focus", "countdown", "casovac", "časovač"]
        case .calendar: return ["calendar", "events", "reminders", "schedule", "kalendar", "kalendář"]
        case .stats: return ["stats", "cpu", "ram", "memory", "battery", "cycles", "disk", "network", "baterie"]
        case .screenTime: return ["screen time", "apps", "usage", "switches", "cas u obrazovky"]
        case .weather: return ["weather", "forecast", "temperature", "rain", "pocasi", "počasí"]
        case .clipboard: return ["clipboard", "copy", "paste", "history", "color", "hex", "schranka", "schránka"]
        case .files: return ["files", "convert", "image", "png", "jpg", "heic", "pdf", "airdrop", "soubory"]
        case .notes: return ["notes", "writing", "streak", "memo", "poznamky", "poznámky"]
        case .units: return ["units", "convert", "currency", "length", "weight", "temperature", "jednotky", "meny", "měny"]
        case .emoji: return ["emoji", "smajliky", "icons", "copy"]
        case .message: return ["led", "message", "marquee", "banner", "call", "zprava", "zpráva"]
        case .sounds: return ["sounds", "ambient", "rain", "waves", "fire", "noise", "zvuky", "dest", "déšť"]
        case .aiChat: return ["ai", "chat", "gpt", "openai", "anthropic", "claude", "gemini", "groq", "ollama", "openrouter", "llm", "prompt", "ask"]
        }
    }

    public var canBeDisabled: Bool {
        self != .home
    }
}
