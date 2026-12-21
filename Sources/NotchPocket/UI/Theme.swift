import SwiftUI
import NotchPocketCore

enum NotchTheme {
    static let shellBackground = Color(hex: "#0A0A0C")
    static let cardBackground = Color(hex: "#151518")
    static let controlBackground = Color(hex: "#1E1E24")
    static let border = Color.white.opacity(0.08)
    static let borderStrong = Color.white.opacity(0.14)
    static let primaryText = Color.white.opacity(0.95)
    static let secondaryText = Color.white.opacity(0.60)
    static let tertiaryText = Color.white.opacity(0.38)
}

extension Color {
    init(hex: String) {
        let rgb = ClipboardAnalyzer.parseRGB(hex: hex) ?? RGBColor(r: 0.5, g: 0.5, b: 0.5)
        self.init(red: rgb.r, green: rgb.g, blue: rgb.b)
    }
}

struct NotchCard<Content: View>: View {
    var padding: CGFloat = 11
    var cornerRadius: CGFloat = 12
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(NotchTheme.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(NotchTheme.border, lineWidth: 1)
            )
    }
}

struct ToolGlyph: View {
    let tool: NotchTool
    var size: CGFloat = 24
    var isSelected: Bool = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(Color(hex: tool.accentHex).opacity(isSelected ? 0.30 : 0.16))
            Image(systemName: tool.symbolName)
                .font(.system(size: size * 0.48, weight: .semibold))
                .foregroundStyle(Color(hex: tool.accentHex))
        }
        .frame(width: size, height: size)
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .strokeBorder(isSelected ? Color(hex: tool.accentHex).opacity(0.65) : Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}
