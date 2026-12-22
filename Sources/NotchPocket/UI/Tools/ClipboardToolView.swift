import AppKit
import SwiftUI
import NotchPocketCore

struct ClipboardToolView: View {
    @Bindable var appState: AppState
    @State private var filter = ""

    private var filteredItems: [ClipboardItem] {
        let q = filter.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty { return appState.clipboard.items }
        return appState.clipboard.items.filter { $0.text.lowercased().contains(q) }
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 7) {
                Text("Clipboard")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    pickColorFromScreen()
                } label: {
                    Label("Pick Color", systemImage: "eyedropper.halffull")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color(hex: "#0A84FF").opacity(0.28)))
                        .overlay(Capsule().strokeBorder(Color(hex: "#0A84FF").opacity(0.45), lineWidth: 0.5))
                }
                .buttonStyle(.plain)
                .help("Sample any screen pixel and copy HEX")

                Button(appState.clipboardEnabled ? "Pause" : "Resume") {
                    appState.clipboardEnabled.toggle()
                }
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(appState.clipboardEnabled ? NotchTheme.secondaryText : Color(hex: "#FF9F0A"))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(Color.white.opacity(0.07)))
                .buttonStyle(.plain)

                Button("Clear") {
                    appState.clipboard.clearUnpinned()
                    appState.showToast("Cleared unpinned")
                }
                .font(.system(size: 10.5))
                .foregroundStyle(NotchTheme.tertiaryText)
                .buttonStyle(.plain)
            }

            TextField("Filter clipboard history…", text: $filter)
                .textFieldStyle(.plain)
                .font(.system(size: 12))
                .foregroundStyle(.white)
                .padding(.horizontal, 11)
                .padding(.vertical, 6.5)
                .background(Capsule(style: .continuous).fill(Color.white.opacity(0.055)))
                .overlay(Capsule(style: .continuous).strokeBorder(NotchTheme.specularStroke, lineWidth: 0.5))
                .onTapGesture { appState.onRequestFocus?() }

            if filteredItems.isEmpty {
                VStack(spacing: 5) {
                    Spacer()
                    Image(systemName: "doc.on.clipboard")
                        .font(.system(size: 24))
                        .foregroundStyle(NotchTheme.tertiaryText)
                    Text("Copy text, links, colors (#FF9F0A), files, or images.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(NotchTheme.tertiaryText)
                    Spacer()
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 5) {
                        ForEach(filteredItems) { item in
                            clipboardRow(item)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 15)
    }

    private func pickColorFromScreen() {
        let sampler = NSColorSampler()
        sampler.show { selectedColor in
            guard let srgb = selectedColor?.usingColorSpace(.sRGB) else { return }
            let r = Int(round(srgb.redComponent * 255))
            let g = Int(round(srgb.greenComponent * 255))
            let b = Int(round(srgb.blueComponent * 255))
            let hex = String(format: "#%02X%02X%02X", r, g, b)
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(hex, forType: .string)
            appState.showToast("Picked \(hex)")
        }
    }

    private func clipboardRow(_ item: ClipboardItem) -> some View {
        Button {
            appState.clipboard.copyBack(item)
            appState.showToast("Copied to clipboard")
        } label: {
            CraftedSurface(padding: 8, cornerRadius: 11, interactive: true) {
                HStack(spacing: 9) {
                    leadingBadge(for: item)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.text.replacingOccurrences(of: "\n", with: " "))
                            .font(.system(size: 11.5))
                            .foregroundStyle(NotchTheme.primaryText)
                            .lineLimit(1)
                        Text(item.kind.rawValue.uppercased())
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(NotchTheme.tertiaryText)
                    }
                    Spacer()
                    Button {
                        appState.clipboard.togglePin(item.id)
                    } label: {
                        Image(systemName: item.isPinned ? "pin.fill" : "pin")
                            .font(.system(size: 10))
                            .foregroundStyle(item.isPinned ? Color(hex: "#FF9F0A") : NotchTheme.tertiaryText)
                    }
                    .buttonStyle(.plain)

                    if item.kind == .text || item.kind == .url {
                        Button {
                            appState.askAI(prompt: "Summarize or explain this concisely:\n\n\(item.text)")
                        } label: {
                            Image(systemName: "sparkles")
                                .font(.system(size: 10))
                                .foregroundStyle(Color(hex: "#D97757"))
                        }
                        .buttonStyle(.plain)
                        .help("Ask AI about this")
                    }

                    Button {
                        appState.clipboard.delete(item.id)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10))
                            .foregroundStyle(NotchTheme.tertiaryText)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func leadingBadge(for item: ClipboardItem) -> some View {
        switch item.kind {
        case .color:
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(hex: item.hexColor ?? "#FFFFFF"))
                .frame(width: 24, height: 24)
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.white.opacity(0.28), lineWidth: 0.7))
        case .image:
            if let url = appState.clipboard.thumbnailURL(for: item),
               let img = NSImage(contentsOf: url) {
                Image(nsImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 28, height: 24)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
            } else {
                Image(systemName: "photo").foregroundStyle(Color(hex: "#BF5AF2")).frame(width: 24)
            }
        case .url:
            Image(systemName: "link").foregroundStyle(Color(hex: "#0A84FF")).frame(width: 24)
        case .file:
            Image(systemName: "doc.fill").foregroundStyle(Color(hex: "#FFD60A")).frame(width: 24)
        case .text:
            Image(systemName: "text.alignleft").foregroundStyle(NotchTheme.secondaryText).frame(width: 24)
        }
    }
}
