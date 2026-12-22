import AppKit
import SwiftUI
import NotchPocketCore

struct ClipboardToolView: View {
    @Bindable var appState: AppState
    @Environment(\.notchPalette) private var palette
    @State private var tab = 0 // 0 = History, 1 = Snippets
    @State private var filter = ""
    @State private var showNewSnippet = false
    @State private var snipTitle = ""
    @State private var snipKeyword = ""
    @State private var snipBody = ""

    private var filteredItems: [ClipboardItem] {
        let q = filter.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty { return appState.clipboard.items }
        return appState.clipboard.items.filter { $0.text.lowercased().contains(q) }
    }

    private var filteredSnippets: [SnippetItem] {
        appState.snippets.search(filter)
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 7) {
                CraftedSegmentedControl(
                    options: [(0, "History"), (1, "Snippets")],
                    selection: $tab,
                    accent: palette.accent.opacity(0.45)
                )
                Spacer()

                Button {
                    appState.runScreenOCR(sendToAI: false)
                } label: {
                    Label("OCR", systemImage: "text.viewfinder")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(palette.surfaceHoverTop))
                }
                .buttonStyle(.plain)
                .help("Capture screen area & extract text (CZ + EN)")

                Button {
                    pickColorFromScreen()
                } label: {
                    Image(systemName: "eyedropper.halffull")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 26, height: 24)
                        .background(Circle().fill(palette.surfaceHoverTop))
                }
                .buttonStyle(.plain)
                .help("Pick screen color HEX")

                if tab == 0 {
                    Button(appState.clipboardEnabled ? "Pause" : "Resume") {
                        appState.clipboardEnabled.toggle()
                    }
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(appState.clipboardEnabled ? NotchTheme.secondaryText : Color(hex: "#FF9F0A"))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.white.opacity(0.07)))
                    .buttonStyle(.plain)
                } else {
                    Button {
                        showNewSnippet.toggle()
                    } label: {
                        Label("New", systemImage: "plus")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(palette.accent.opacity(0.55)))
                    }
                    .buttonStyle(.plain)
                }
            }

            TextField(tab == 0 ? "Filter clipboard history…" : "Search snippets by title or keyword…", text: $filter)
                .textFieldStyle(.plain)
                .font(.system(size: 12))
                .foregroundStyle(.white)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(Capsule(style: .continuous).fill(palette.surfaceTop))
                .overlay(Capsule(style: .continuous).strokeBorder(palette.specularStroke, lineWidth: 0.5))
                .onTapGesture { appState.onRequestFocus?() }

            if tab == 0 {
                historyList
            } else {
                snippetsList
            }
        }
        .padding(.horizontal, 15)
        .animation(.easeOut(duration: 0.14), value: showNewSnippet)
    }

    @ViewBuilder
    private var historyList: some View {
        if filteredItems.isEmpty {
            VStack(spacing: 5) {
                Spacer()
                Image(systemName: "doc.on.clipboard")
                    .font(.system(size: 24))
                    .foregroundStyle(NotchTheme.tertiaryText)
                Text("Copy text, links, colors, files, or use OCR above.")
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

    @ViewBuilder
    private var snippetsList: some View {
        if showNewSnippet {
            CraftedSurface(padding: 10, cornerRadius: 12) {
                VStack(spacing: 6) {
                    HStack(spacing: 6) {
                        TextField("Title (e.g. Email sign-off)", text: $snipTitle)
                            .textFieldStyle(.plain)
                            .font(.system(size: 11.5))
                            .foregroundStyle(.white)
                            .padding(6)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.06)))
                        TextField("Keyword (e.g. sig)", text: $snipKeyword)
                            .textFieldStyle(.plain)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.white)
                            .frame(width: 120)
                            .padding(6)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.06)))
                    }
                    TextField("Snippet text…", text: $snipBody, axis: .vertical)
                        .lineLimit(2...4)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.white)
                        .padding(6)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.06)))
                    HStack {
                        Spacer()
                        Button("Cancel") { showNewSnippet = false }
                            .font(.system(size: 10.5))
                            .foregroundStyle(NotchTheme.tertiaryText)
                            .buttonStyle(.plain)
                        Button("Save Snippet") {
                            appState.snippets.add(title: snipTitle, keyword: snipKeyword, body: snipBody)
                            snipTitle = ""; snipKeyword = ""; snipBody = ""
                            showNewSnippet = false
                            appState.showToast("Snippet saved")
                        }
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4.5)
                        .background(Capsule().fill(Color(hex: "#30D158").opacity(0.85)))
                        .buttonStyle(.plain)
                    }
                }
            }
        }

        ScrollView {
            LazyVStack(spacing: 5) {
                ForEach(filteredSnippets) { snippet in
                    Button {
                        appState.snippets.copy(snippet)
                        appState.showToast("Copied \"\(snippet.title)\"")
                    } label: {
                        CraftedSurface(padding: 9, cornerRadius: 11, interactive: true) {
                            HStack(spacing: 9) {
                                Image(systemName: "text.quote")
                                    .font(.system(size: 12))
                                    .foregroundStyle(palette.accent)
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(snippet.title)
                                            .font(.system(size: 11.5, weight: .semibold))
                                            .foregroundStyle(.white)
                                        if !snippet.keyword.isEmpty {
                                            Text("/\(snippet.keyword)")
                                                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                                .foregroundStyle(palette.accent)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1)
                                                .background(Capsule().fill(palette.accent.opacity(0.18)))
                                        }
                                    }
                                    Text(snippet.body.replacingOccurrences(of: "\n", with: " "))
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(NotchTheme.secondaryText)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Button {
                                    appState.snippets.delete(snippet.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 10))
                                        .foregroundStyle(NotchTheme.tertiaryText)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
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
                                .foregroundStyle(palette.accent)
                        }
                        .buttonStyle(.plain)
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
                Image(systemName: "photo").foregroundStyle(palette.accent).frame(width: 24)
            }
        case .url:
            Image(systemName: "link").foregroundStyle(palette.accent).frame(width: 24)
        case .file:
            Image(systemName: "doc.fill").foregroundStyle(Color(hex: "#FFD60A")).frame(width: 24)
        case .text:
            Image(systemName: "text.alignleft").foregroundStyle(NotchTheme.secondaryText).frame(width: 24)
        }
    }
}
