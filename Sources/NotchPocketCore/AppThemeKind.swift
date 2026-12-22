import Foundation

public enum AppThemeKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case navy
    case graphite
    case obsidian

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .navy: return "Midnight Navy"
        case .graphite: return "Graphite"
        case .obsidian: return "Obsidian"
        }
    }

    public var swatchHex: String {
        switch self {
        case .navy: return "#17325C"
        case .graphite: return "#252B36"
        case .obsidian: return "#0E0E12"
        }
    }
}
