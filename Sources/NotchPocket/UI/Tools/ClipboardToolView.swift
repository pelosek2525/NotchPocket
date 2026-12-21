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
            HStack(spacing: 8) {
                Text("Clipboard")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Button(appState.clipboardEnabled ? "Pause" : "Resume") {
                    appState.clipboardEnabled.toggle()
                }
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(appState.clipboardEnabled ? NotchTheme.secondaryText : Color(hex: "#FF9F0A"))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 6).fill(NotchTheme.controlBackground))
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
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 8).fill(NotchTheme.cardBackground))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(NotchTheme.border, lineWidth: 1))
                .onTapGesture { appState.onRequestFocus?() }

            if filteredItems.isEmpty {
                VStack {
                    Spacer()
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
        .padding(.horizontal, 14)
    }

    private func clipboardRow(_ item: ClipboardItem) -> some View {
        Button {
            appState.clipboard.copyBack(item)
            appState.showToast("Copied to clipboard")
        } label: {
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
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 9).fill(NotchTheme.cardBackground))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(NotchTheme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func leadingBadge(for item: ClipboardItem) -> some View {
        switch item.kind {
        case .color:
            RoundedRectangle(cornerRadius: 5)
                .fill(Color(hex: item.hexColor ?? "#FFFFFF"))
                .frame(width: 22, height: 22)
                .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Color.white.opacity(0.25), lineWidth: 1))
        case .image:
            if let url = appState.clipboard.thumbnailURL(for: item),
               let img = NSImage(contentsOf: url) {
                Image(nsImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 26, height: 22)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            } else {
                Image(systemName: "photo").foregroundStyle(Color(hex: "#BF5AF2")).frame(width: 22)
            }
        case .url:
            Image(systemName: "link").foregroundStyle(Color(hex: "#0A84FF")).frame(width: 22)
        case .file:
            Image(systemName: "doc.fill").foregroundStyle(Color(hex: "#FFD60A")).frame(width: 22)
        case .text:
            Image(systemName: "text.alignleft").foregroundStyle(NotchTheme.secondaryText).frame(width: 22)
        }
    }
}
