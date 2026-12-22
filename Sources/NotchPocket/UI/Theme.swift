import AppKit
import SwiftUI
import NotchPocketCore

struct NotchPalette {
    let kind: AppThemeKind
    let shellTop: Color
    let shellMid: Color
    let shellBottom: Color
    let surfaceTop: Color
    let surfaceBottom: Color
    let surfaceHoverTop: Color
    let surfaceHoverBottom: Color
    let borderTop: Color
    let borderBottom: Color
    let accent: Color

    var shellGradient: LinearGradient {
        LinearGradient(
            colors: [shellTop, shellMid, shellBottom],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    var specularStroke: LinearGradient {
        LinearGradient(
            colors: [borderTop, borderBottom],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    static let navy = NotchPalette(
        kind: .navy,
        shellTop: Color(hex: "#070F1E"),
        shellMid: Color(hex: "#0C1930"),
        shellBottom: Color(hex: "#102344"),
        surfaceTop: Color(hex: "#1B3159").opacity(0.60),
        surfaceBottom: Color(hex: "#142647").opacity(0.42),
        surfaceHoverTop: Color(hex: "#243E6E").opacity(0.72),
        surfaceHoverBottom: Color(hex: "#1B3159").opacity(0.55),
        borderTop: Color(hex: "#8BB8FF").opacity(0.24),
        borderBottom: Color(hex: "#8BB8FF").opacity(0.06),
        accent: Color(hex: "#4DA3FF")
    )

    static let graphite = NotchPalette(
        kind: .graphite,
        shellTop: Color(hex: "#141820"),
        shellMid: Color(hex: "#181D26"),
        shellBottom: Color(hex: "#1D2430"),
        surfaceTop: Color.white.opacity(0.085),
        surfaceBottom: Color.white.opacity(0.045),
        surfaceHoverTop: Color.white.opacity(0.12),
        surfaceHoverBottom: Color.white.opacity(0.07),
        borderTop: Color.white.opacity(0.18),
        borderBottom: Color.white.opacity(0.05),
        accent: Color(hex: "#64B5F6")
    )

    static let obsidian = NotchPalette(
        kind: .obsidian,
        shellTop: Color(hex: "#050507"),
        shellMid: Color(hex: "#08080B"),
        shellBottom: Color(hex: "#0C0C10"),
        surfaceTop: Color.white.opacity(0.065),
        surfaceBottom: Color.white.opacity(0.032),
        surfaceHoverTop: Color.white.opacity(0.10),
        surfaceHoverBottom: Color.white.opacity(0.055),
        borderTop: Color.white.opacity(0.15),
        borderBottom: Color.white.opacity(0.04),
        accent: Color(hex: "#64D2FF")
    )
}

private struct NotchPaletteKey: EnvironmentKey {
    static let defaultValue: NotchPalette = .navy
}

extension EnvironmentValues {
    var notchPalette: NotchPalette {
        get { self[NotchPaletteKey.self] }
        set { self[NotchPaletteKey.self] = newValue }
    }
}

enum NotchTheme {
    @MainActor static var current: NotchPalette = .navy

    static func palette(for kind: AppThemeKind) -> NotchPalette {
        switch kind {
        case .navy: return .navy
        case .graphite: return .graphite
        case .obsidian: return .obsidian
        }
    }

    static var shellBackground: Color { Color(hex: "#0B172C") }
    static let cardBackground = Color.white.opacity(0.055)
    static let controlBackground = Color.white.opacity(0.09)
    static let border = Color.white.opacity(0.08)
    static let borderStrong = Color.white.opacity(0.15)
    static let primaryText = Color.white.opacity(0.95)
    static let secondaryText = Color.white.opacity(0.65)
    static let tertiaryText = Color.white.opacity(0.42)
    static let specularStroke = LinearGradient(
        colors: [Color(hex: "#8BB8FF").opacity(0.20), Color(hex: "#8BB8FF").opacity(0.05)],
        startPoint: .top,
        endPoint: .bottom
    )
}

extension Color {
    init(hex: String) {
        let rgb = ClipboardAnalyzer.parseRGB(hex: hex) ?? RGBColor(r: 0.5, g: 0.5, b: 0.5)
        self.init(red: rgb.r, green: rgb.g, blue: rgb.b)
    }
}

/// Frosted dark-glass card reacting live to the active Midnight Navy / Graphite / Obsidian palette.
struct CraftedSurface<Content: View>: View {
    var padding: CGFloat = 12
    var cornerRadius: CGFloat = 14
    var tint: Color? = nil
    var interactive: Bool = false
    @Environment(\.notchPalette) private var palette
    @State private var isHovered = false
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                isHovered && interactive ? palette.surfaceHoverTop : palette.surfaceTop,
                                isHovered && interactive ? palette.surfaceHoverBottom : palette.surfaceBottom
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                if let tint {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(tint.opacity(0.09))
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        isHovered && interactive
                            ? AnyShapeStyle(palette.borderTop.opacity(1.2))
                            : AnyShapeStyle(palette.specularStroke),
                        lineWidth: 0.6
                    )
            )
            .onHover { hovering in
                if interactive {
                    withAnimation(.easeOut(duration: 0.12)) {
                        isHovered = hovering
                    }
                }
            }
    }
}

struct NotchCard<Content: View>: View {
    var padding: CGFloat = 11
    var cornerRadius: CGFloat = 14
    @ViewBuilder var content: () -> Content

    var body: some View {
        CraftedSurface(padding: padding, cornerRadius: cornerRadius, content: content)
    }
}

/// Sliding-pill segmented control using matchedGeometryEffect.
struct CraftedSegmentedControl<Option: Hashable>: View {
    let options: [(Option, String)]
    @Binding var selection: Option
    var accent: Color = Color.white.opacity(0.18)
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, pair in
                let isSelected = (selection == pair.0)
                Button {
                    withAnimation(.spring(response: 0.22, dampingFraction: 0.86)) {
                        selection = pair.0
                    }
                } label: {
                    Text(pair.1)
                        .font(.system(size: 10.5, weight: isSelected ? .semibold : .medium))
                        .foregroundStyle(isSelected ? .white : NotchTheme.secondaryText)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background {
                            if isSelected {
                                Capsule(style: .continuous)
                                    .fill(accent)
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .strokeBorder(Color.white.opacity(0.16), lineWidth: 0.5)
                                    )
                                    .matchedGeometryEffect(id: "seg-pill", in: namespace)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2.5)
        .background(Capsule(style: .continuous).fill(Color.white.opacity(0.06)))
        .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(0.09), lineWidth: 0.5))
    }
}

/// Control Center-style interactive capsule slider.
struct CraftedSlider: View {
    @Binding var value: Double
    var range: ClosedRange<Double> = 0...1
    var tint: Color = .white
    var height: CGFloat = 9
    var onEditingEnded: ((Double) -> Void)? = nil

    @State private var isDragging = false

    private var normalized: Double {
        let span = range.upperBound - range.lowerBound
        guard span > 0 else { return 0 }
        return min(1, max(0, (value - range.lowerBound) / span))
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule(style: .continuous)
                    .fill(Color.white.opacity(0.13))
                Capsule(style: .continuous)
                    .fill(tint)
                    .frame(width: max(height, geo.size.width * normalized))
            }
            .frame(height: isDragging ? height + 2 : height)
            .frame(maxHeight: .infinity, alignment: .center)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        isDragging = true
                        let ratio = min(1, max(0, drag.location.x / max(1, geo.size.width)))
                        value = range.lowerBound + ratio * (range.upperBound - range.lowerBound)
                    }
                    .onEnded { _ in
                        isDragging = false
                        onEditingEnded?(value)
                    }
            )
            .animation(.easeOut(duration: 0.12), value: isDragging)
        }
        .frame(height: max(16, height + 6))
    }
}

/// Clean modern Apple SF Symbol icon (hierarchical monochrome/tinted macOS toolbar style — zero glossy boxes or drop shadows).
struct ToolGlyph: View {
    let tool: NotchTool
    var size: CGFloat = 26
    var isSelected: Bool = false
    var isHovered: Bool = false
    @Environment(\.notchPalette) private var palette

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                .fill(
                    isSelected
                        ? palette.accent.opacity(0.24)
                        : (isHovered ? Color.white.opacity(0.10) : Color.clear)
                )
            Image(systemName: tool.symbolName)
                .symbolRenderingMode(.hierarchical)
                .font(.system(size: size * 0.56, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? palette.accent : Color.white.opacity(isHovered ? 0.96 : 0.70))
        }
        .frame(width: size, height: size)
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                .strokeBorder(isSelected ? palette.accent.opacity(0.45) : Color.clear, lineWidth: 0.6)
        )
    }
}

struct LiveEqualizerView: View {
    var color: Color = Color(hex: "#30D158")
    var barWidth: CGFloat = 2.5
    var maxHeight: CGFloat = 11

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            HStack(spacing: 2) {
                ForEach(0..<3, id: \.self) { i in
                    let wave = 0.35 + 0.65 * abs(sin(t * 3.8 + Double(i) * 1.15))
                    Capsule()
                        .fill(color)
                        .frame(width: barWidth, height: max(3, maxHeight * wave))
                }
            }
            .frame(height: maxHeight, alignment: .center)
        }
    }
}

/// Native AppKit NSTextView wrapper guaranteeing rock-solid ⌘C, ⌘V, ⌘X, ⌘A, ⌘Z and cursor stability.
struct CraftedTextView: NSViewRepresentable {
    @Binding var text: String
    var font: NSFont = .systemFont(ofSize: 12.5, weight: .regular)
    var textColor: NSColor = NSColor.white.withAlphaComponent(0.92)

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder

        let textView = NSTextView()
        textView.delegate = context.coordinator
        textView.isRichText = false
        textView.importsGraphics = false
        textView.allowsUndo = true
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.font = font
        textView.textColor = textColor
        textView.insertionPointColor = .white
        textView.drawsBackground = false
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.textContainerInset = NSSize(width: 2, height: 4)
        textView.textContainer?.widthTracksTextView = true

        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 3
        textView.defaultParagraphStyle = paragraph

        textView.string = text
        scrollView.documentView = textView
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        if textView.string != text {
            textView.string = text
        }
        textView.font = font
        textView.textColor = textColor
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: CraftedTextView

        init(_ parent: CraftedTextView) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            let updated = textView.string
            if parent.text != updated {
                parent.text = updated
            }
        }
    }
}
