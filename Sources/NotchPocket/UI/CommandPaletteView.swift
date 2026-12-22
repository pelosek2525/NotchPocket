import AppKit
import SwiftUI
import NotchPocketCore

private struct CommandSearchField: NSViewRepresentable {
    @Binding var text: String
    var placeholder: String
    var onMoveSelection: (Int) -> Void
    var onSubmit: () -> Void
    var onEscape: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        field.delegate = context.coordinator
        field.isBordered = false
        field.isBezeled = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 13.5, weight: .regular)
        field.textColor = .white
        field.placeholderAttributedString = NSAttributedString(
            string: placeholder,
            attributes: [.foregroundColor: NSColor.white.withAlphaComponent(0.42)]
        )
        field.stringValue = text

        // Guarantee immediate first-responder focus in non-activating NSPanel so typing never beeps!
        DispatchQueue.main.async {
            NSApp.activate(ignoringOtherApps: true)
            if let win = field.window {
                win.makeKeyAndOrderFront(nil)
                win.makeFirstResponder(field)
            }
        }
        return field
    }

    func updateNSView(_ nsView: NSTextField, context: Context) {
        if nsView.stringValue != text {
            nsView.stringValue = text
        }
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: CommandSearchField

        init(_ parent: CommandSearchField) {
            self.parent = parent
        }

        func controlTextDidChange(_ obj: Notification) {
            guard let field = obj.object as? NSTextField else { return }
            let val = field.stringValue
            if parent.text != val {
                parent.text = val
            }
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            switch commandSelector {
            case #selector(NSResponder.moveDown(_:)):
                parent.onMoveSelection(1)
                return true
            case #selector(NSResponder.moveUp(_:)):
                parent.onMoveSelection(-1)
                return true
            case #selector(NSResponder.insertNewline(_:)):
                parent.onSubmit()
                return true
            case #selector(NSResponder.cancelOperation(_:)):
                parent.onEscape()
                return true
            default:
                return false
            }
        }
    }
}

private struct PaletteEntry: Identifiable {
    let id: String
    let icon: String
    let tint: Color
    let title: String
    let subtitle: String
    let action: () -> Void
}

struct CommandPaletteView: View {
    @Bindable var appState: AppState
    @Environment(\.notchPalette) private var palette
    @State private var query = ""
    @State private var selectedIndex = 0

    var body: some View {
        let entries = buildEntries()
        VStack(spacing: 10) {
            HStack(spacing: 9) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(palette.accent)
                CommandSearchField(
                    text: $query,
                    placeholder: "Search tools, snippets, calculate (2490*1.21), ocr, or ask AI…",
                    onMoveSelection: { delta in
                        guard !entries.isEmpty else { return }
                        selectedIndex = (selectedIndex + delta + entries.count) % entries.count
                    },
                    onSubmit: {
                        guard !entries.isEmpty else { return }
                        let idx = min(max(0, selectedIndex), entries.count - 1)
                        entries[idx].action()
                    },
                    onEscape: {
                        withAnimation(.easeOut(duration: 0.12)) {
                            appState.isSearchOpen = false
                        }
                    }
                )
                .frame(height: 22)

                if !query.isEmpty {
                    Button {
                        query = ""
                        selectedIndex = 0
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(NotchTheme.tertiaryText)
                    }
                    .buttonStyle(.plain)
                }

                Text("↑↓ ↵")
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(NotchTheme.tertiaryText)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 4).fill(Color.white.opacity(0.08)))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Capsule(style: .continuous).fill(palette.surfaceTop))
            .overlay(Capsule(style: .continuous).strokeBorder(palette.specularStroke, lineWidth: 0.7))

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 3) {
                        ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                            let isSelected = (index == min(selectedIndex, max(0, entries.count - 1)))
                            Button {
                                entry.action()
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: entry.icon)
                                        .symbolRenderingMode(.hierarchical)
                                        .font(.system(size: 13.5, weight: .medium))
                                        .foregroundStyle(isSelected ? .white : entry.tint)
                                        .frame(width: 22)
                                    Text(entry.title)
                                        .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    Spacer()
                                    Text(entry.subtitle)
                                        .font(.system(size: 10))
                                        .foregroundStyle(isSelected ? .white.opacity(0.85) : NotchTheme.tertiaryText)
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 7.5)
                                .background(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(isSelected ? palette.accent.opacity(0.32) : Color.white.opacity(0.025))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .strokeBorder(isSelected ? palette.accent.opacity(0.55) : Color.clear, lineWidth: 0.6)
                                )
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .id(entry.id)
                            .onHover { hovering in
                                if hovering { selectedIndex = index }
                            }
                        }
                    }
                }
                .onChange(of: selectedIndex) { _, newIdx in
                    if newIdx >= 0 && newIdx < entries.count {
                        proxy.scrollTo(entries[newIdx].id, anchor: .center)
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.shellGradient.opacity(0.985))
        .onChange(of: query) { _, _ in
            selectedIndex = 0
        }
    }

    private func buildEntries() -> [PaletteEntry] {
        var result: [PaletteEntry] = []
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let q = trimmed.lowercased()

        // 1. Live Quick Math
        if let mathVal = QuickMathEvaluator.evaluate(trimmed) {
            let formatted = QuickMathEvaluator.format(mathVal)
            result.append(PaletteEntry(
                id: "math-result",
                icon: "equal.circle.fill",
                tint: Color(hex: "#30D158"),
                title: formatted,
                subtitle: "Copy result"
            ) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(formatted, forType: .string)
                appState.showToast("Copied \(formatted)")
                appState.isSearchOpen = false
            })
        }

        // 2. OCR quick actions
        if q.isEmpty || "ocr screen scan text screenshot".contains(q) {
            result.append(PaletteEntry(
                id: "ocr-screen",
                icon: "text.viewfinder",
                tint: palette.accent,
                title: "OCR Screen Area",
                subtitle: "Extract text"
            ) {
                appState.isSearchOpen = false
                appState.runScreenOCR(sendToAI: false)
            })
        }
        if !q.isEmpty && "ocr clipboard image".contains(q) {
            result.append(PaletteEntry(
                id: "ocr-clip",
                icon: "doc.viewfinder",
                tint: palette.accent,
                title: "OCR Clipboard Image",
                subtitle: "Extract text"
            ) {
                appState.isSearchOpen = false
                appState.runClipboardOCR(sendToAI: false)
            })
        }

        // 3. Matching tools
        let matchingTools: [NotchTool] = q.isEmpty
            ? appState.enabledTools
            : NotchTool.allCases.filter { tool in
                tool.title.lowercased().contains(q) || tool.searchKeywords.contains(where: { $0.contains(q) })
            }
        for tool in matchingTools {
            result.append(PaletteEntry(
                id: "tool-\(tool.rawValue)",
                icon: tool.symbolName,
                tint: palette.accent,
                title: tool.title,
                subtitle: "Tool"
            ) {
                appState.openTool(tool)
            })
        }

        // 4. Snippets (searchable by keyword or title)
        if !q.isEmpty {
            for snippet in appState.snippets.search(q).prefix(4) {
                result.append(PaletteEntry(
                    id: "snippet-\(snippet.id.uuidString)",
                    icon: "text.quote",
                    tint: Color(hex: "#FFD60A"),
                    title: snippet.keyword.isEmpty ? snippet.title : "\(snippet.title) (/\(snippet.keyword))",
                    subtitle: "Copy snippet"
                ) {
                    appState.snippets.copy(snippet)
                    appState.showToast("Snippet copied")
                    appState.isSearchOpen = false
                })
            }
        }

        // 5. Tasks
        if !q.isEmpty {
            for task in appState.tasks.items.filter({ $0.title.lowercased().contains(q) }).prefix(3) {
                result.append(PaletteEntry(
                    id: "task-\(task.id.uuidString)",
                    icon: task.isDone ? "checkmark.circle.fill" : "circle",
                    tint: task.isDone ? Color(hex: "#34C759") : NotchTheme.secondaryText,
                    title: task.title,
                    subtitle: "Task"
                ) {
                    appState.openTool(.tasks)
                })
            }
        }

        // 6. Notes
        if !q.isEmpty {
            for note in appState.notes.notes.filter({ $0.title.lowercased().contains(q) || $0.body.lowercased().contains(q) }).prefix(3) {
                result.append(PaletteEntry(
                    id: "note-\(note.id.uuidString)",
                    icon: "note.text",
                    tint: Color(hex: "#FFD60A"),
                    title: note.title,
                    subtitle: "Note"
                ) {
                    appState.notes.selectedNoteID = note.id
                    appState.openTool(.notes)
                })
            }
        }

        // 7. Clipboard history
        if !q.isEmpty {
            for item in appState.clipboard.items.filter({ $0.text.lowercased().contains(q) }).prefix(3) {
                result.append(PaletteEntry(
                    id: "clip-\(item.id.uuidString)",
                    icon: "doc.on.clipboard",
                    tint: palette.accent,
                    title: item.text.replacingOccurrences(of: "\n", with: " "),
                    subtitle: "Copy"
                ) {
                    appState.clipboard.copyBack(item)
                    appState.showToast("Copied")
                    appState.isSearchOpen = false
                })
            }
        }

        // 8. Ask AI fallback
        if !trimmed.isEmpty && QuickMathEvaluator.evaluate(trimmed) == nil {
            result.append(PaletteEntry(
                id: "ask-ai",
                icon: "sparkles",
                tint: Color(hex: "#D97757"),
                title: "Ask AI: \"\(trimmed)\"",
                subtitle: appState.aiChat.selectedProvider.displayName
            ) {
                appState.askAI(prompt: trimmed)
            })
        }

        return result
    }
}
