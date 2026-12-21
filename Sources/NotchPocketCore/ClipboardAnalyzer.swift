import Foundation

public enum ClipboardKind: String, Codable, Equatable, Sendable {
    case text
    case url
    case color
    case file
    case image
}

public struct RGBColor: Equatable, Sendable {
    public let r: Double
    public let g: Double
    public let b: Double

    public init(r: Double, g: Double, b: Double) {
        self.r = r
        self.g = g
        self.b = b
    }
}

public struct ClipboardItem: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var kind: ClipboardKind
    public var text: String
    public var hexColor: String?
    public var filePath: String?
    public var thumbnailFileName: String?
    public var createdAt: Date
    public var isPinned: Bool

    public init(
        id: UUID = UUID(),
        kind: ClipboardKind,
        text: String,
        hexColor: String? = nil,
        filePath: String? = nil,
        thumbnailFileName: String? = nil,
        createdAt: Date = Date(),
        isPinned: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.text = text
        self.hexColor = hexColor
        self.filePath = filePath
        self.thumbnailFileName = thumbnailFileName
        self.createdAt = createdAt
        self.isPinned = isPinned
    }
}

public enum ClipboardAnalyzer {
    public static func detectKind(text: String) -> (kind: ClipboardKind, hex: String?) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let hex = normalizedHexColor(from: trimmed) {
            return (.color, hex)
        }
        if isLikelyURL(trimmed) {
            return (.url, nil)
        }
        return (.text, nil)
    }

    public static func normalizedHexColor(from string: String) -> String? {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("#") else { return nil }
        let body = String(trimmed.dropFirst())
        let hexChars = CharacterSet(charactersIn: "0123456789abcdefABCDEF")
        guard body.unicodeScalars.allSatisfy({ hexChars.contains($0) }) else { return nil }
        if body.count == 3 {
            let expanded = body.map { "\($0)\($0)" }.joined()
            return "#" + expanded.uppercased()
        }
        if body.count == 6 || body.count == 8 {
            return "#" + String(body.prefix(6)).uppercased()
        }
        return nil
    }

    public static func parseRGB(hex: String) -> RGBColor? {
        guard let normalized = normalizedHexColor(from: hex) else { return nil }
        let raw = String(normalized.dropFirst())
        guard let value = UInt64(raw, radix: 16) else { return nil }
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        return RGBColor(r: r, g: g, b: b)
    }

    public static func isLikelyURL(_ string: String) -> Bool {
        guard !string.contains(" "), !string.contains("\n"),
              let url = URL(string: string),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = url.host, host.contains(".") else {
            return false
        }
        return true
    }

    /// Inserts an item at the top, deduplicates matching text/file entries, and trims unpinned entries past `maxItems`.
    /// Returns the updated list plus any evicted items so image thumbnail files on disk can be deleted.
    public static func insert(
        _ newItem: ClipboardItem,
        into existing: [ClipboardItem],
        maxItems: Int = 50
    ) -> (items: [ClipboardItem], evicted: [ClipboardItem]) {
        var result = existing
        var evicted: [ClipboardItem] = []

        if newItem.kind != .image {
            if let dupIndex = result.firstIndex(where: { $0.kind == newItem.kind && $0.text == newItem.text }) {
                var moved = result.remove(at: dupIndex)
                moved.createdAt = newItem.createdAt
                result.insert(moved, at: 0)
                return (sortPinnedFirst(result), evicted)
            }
        }

        result.insert(newItem, at: 0)
        result = sortPinnedFirst(result)

        while result.count > max(1, maxItems) {
            if let lastUnpinned = result.lastIndex(where: { !$0.isPinned }) {
                evicted.append(result.remove(at: lastUnpinned))
            } else {
                evicted.append(result.removeLast())
            }
        }
        return (result, evicted)
    }

    public static func sortPinnedFirst(_ items: [ClipboardItem]) -> [ClipboardItem] {
        let pinned = items.filter { $0.isPinned }
        let unpinned = items.filter { !$0.isPinned }
        return pinned + unpinned
    }
}
