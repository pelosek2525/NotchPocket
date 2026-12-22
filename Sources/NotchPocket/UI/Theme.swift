import AppKit
import SwiftUI
import NotchPocketCore

enum NotchTheme {
    static let shellBackground = Color(hex: "#040406")
    static let surfaceTop = Color.white.opacity(0.065)
    static let surfaceBottom = Color.white.opacity(0.032)
    static let controlFill = Color.white.opacity(0.075)
    static let controlHover = Color.white.opacity(0.12)
    static let specularStroke = LinearGradient(
        colors: [Color.white.opacity(0.15), Color.white.opacity(0.05), Color.white.opacity(0.03)],
        startPoint: .top,
        endPoint: .bottom
    )
    static let cardBackground = Color.white.opacity(0.048)
    static let controlBackground = Color.white.opacity(0.085)
    static let border = Color.white.opacity(0.07)
    static let borderStrong = Color.white.opacity(0.14)
    static let primaryText = Color.white.opacity(0.95)
    static let secondaryText = Color.white.opacity(0.62)
    static let tertiaryText = Color.white.opacity(0.38)
}

extension Color {
    init(hex: String) {
        let rgb = ClipboardAnalyzer.parseRGB(hex: hex) ?? RGBColor(r: 0.5, g: 0.5, b: 0.5)
        self.init(red: rgb.r, green: rgb.g, blue: rgb.b)
    }
}

/// Apple-like dark glass squircle surface with top-lit specular hairline bevel.
struct CraftedSurface<Content: View>: View {
    var padding: CGFloat = 12
    var cornerRadius: CGFloat = 15
    var tint: Color? = nil
    var interactive: Bool = false
    @State private var isHovered = false
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    isHovered && interactive ? Color.white.opacity(0.09) : NotchTheme.surfaceTop,
                                    isHovered && interactive ? Color.white.opacity(0.05) : NotchTheme.surfaceBottom
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    if let tint {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(tint.opacity(0.08))
                    }
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        isHovered && interactive
                            ? AnyShapeStyle(Color.white.opacity(0.20))
                            : AnyShapeStyle(NotchTheme.specularStroke),
                        lineWidth: 0.65
                    )
            )
            .onHover { hovering in
                if interactive {
                    withAnimation(.easeOut(duration: 0.14)) {
                        isHovered = hovering
                    }
                }
            }
    }
}

/// Backwards-compatible alias styled with CraftedSurface.
struct NotchCard<Content: View>: View {
    var padding: CGFloat = 11
    var cornerRadius: CGFloat = 14
    @ViewBuilder var content: () -> Content

    var body: some View {
        CraftedSurface(padding: padding, cornerRadius: cornerRadius, content: content)
    }
}

/// Smooth sliding-pill segmented control using matchedGeometryEffect.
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
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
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
        .background(
            Capsule(style: .continuous)
                .fill(Color.white.opacity(0.055))
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
        )
    }
}

/// Control Center-style interactive rounded capsule slider.
struct CraftedSlider: View {
    @Binding var value: Double
    var range: ClosedRange<Double> = 0...1
    var tint: Color = .white
    var height: CGFloat = 10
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
                    .fill(Color.white.opacity(0.12))
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.85), tint],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(height, geo.size.width * normalized))
                    .shadow(color: isDragging ? tint.opacity(0.35) : .clear, radius: 5)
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
            .animation(.spring(response: 0.2, dampingFraction: 0.8), value: isDragging)
        }
        .frame(height: max(16, height + 6))
    }
}

/// Rich macOS app-icon style gradient squircle glyph with soft glass top sheen.
struct ToolGlyph: View {
    let tool: NotchTool
    var size: CGFloat = 26
    var isSelected: Bool = false

    var body: some View {
        let accent = Color(hex: tool.accentHex)
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            accent.opacity(isSelected ? 0.95 : 0.78),
                            accent.opacity(isSelected ? 0.68 : 0.46)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.28), Color.clear],
                        startPoint: .top,
                        endPoint: .center
                    )
                )
            Image(systemName: tool.symbolName)
                .font(.system(size: size * 0.48, weight: .semibold))
                .foregroundStyle(.white)
                .shadow(color: Color.black.opacity(0.28), radius: 1, y: 0.5)
        }
        .frame(width: size, height: size)
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(isSelected ? 0.55 : 0.28), Color.white.opacity(0.06)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 0.6
                )
        )
        .shadow(color: isSelected ? accent.opacity(0.42) : Color.black.opacity(0.22), radius: isSelected ? 5 : 2, y: 1)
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
    var placeholder: String = ""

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
