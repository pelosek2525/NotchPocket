import AppKit
import SwiftUI
import NotchPocketCore

struct CommandPaletteView: View {
    @Bindable var appState: AppState
    @State private var query = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13))
                    .foregroundStyle(NotchTheme.secondaryText)
                TextField("Search tools, calculate (e.g. 2490*1.21), or ask AI…", text: $query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .foregroundStyle(.white)
                    .focused($isFocused)
                    .onSubmit {
                        handleSubmit()
                    }
                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(NotchTheme.tertiaryText)
                    }
                    .buttonStyle(.plain)
                }
                Button("Esc") {
                    withAnimation(.spring(response: 0.22, dampingFraction: 0.88)) {
                        appState.isSearchOpen = false
                    }
                }
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(NotchTheme.secondaryText)
                .padding(.horizontal, 6)
                .padding(.vertical, 2.5)
                .background(RoundedRectangle(cornerRadius: 5).fill(Color.white.opacity(0.08)))
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Capsule(style: .continuous).fill(Color.white.opacity(0.07)))
            .overlay(Capsule(style: .continuous).strokeBorder(NotchTheme.specularStroke, lineWidth: 0.6))

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 4) {
                    if let mathValue = mathResult {
                        let formatted = QuickMathEvaluator.format(mathValue)
                        Button {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(formatted, forType: .string)
                            appState.showToast("Copied \(formatted)")
                            appState.isSearchOpen = false
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "equal.circle.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(Color(hex: "#30D158"))
                                    .frame(width: 24)
                                Text(formatted)
                                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                                    .foregroundStyle(.white)
                                Spacer()
                                Text("Enter to copy")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(Color(hex: "#30D158"))
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 9)
                            .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Color(hex: "#30D158").opacity(0.14)))
                            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Color(hex: "#30D158").opacity(0.35), lineWidth: 0.6))
                        }
                        .buttonStyle(.plain)
                    }

                    if !trimmedQuery.isEmpty && mathResult == nil {
                        paletteRow(
                            icon: "sparkles",
                            tint: Color(hex: "#D97757"),
                            title: "Ask AI: \"\(trimmedQuery)\"",
                            subtitle: appState.aiChat.selectedProvider.displayName
                        ) {
                            appState.askAI(prompt: trimmedQuery)
                        }
                    }

                    ForEach(matchingTools) { tool in
                        paletteRow(
                            icon: tool.symbolName,
                            tint: Color(hex: tool.accentHex),
                            title: tool.title,
                            subtitle: "Tool"
                        ) {
                            appState.openTool(tool)
                        }
                    }

                    ForEach(matchingTasks.prefix(4)) { task in
                        paletteRow(
                            icon: task.isDone ? "checkmark.circle.fill" : "circle",
                            tint: task.isDone ? Color(hex: "#34C759") : NotchTheme.secondaryText,
                            title: task.title,
                            subtitle: "Task"
                        ) {
                            appState.openTool(.tasks)
                        }
                    }

                    ForEach(matchingNotes.prefix(3)) { note in
                        paletteRow(
                            icon: "note.text",
                            tint: Color(hex: "#FFD60A"),
                            title: note.title,
                            subtitle: "Note"
                        ) {
                            appState.notes.selectedNoteID = note.id
                            appState.openTool(.notes)
                        }
                    }

                    ForEach(matchingClipboard.prefix(3)) { item in
                        paletteRow(
                            icon: "doc.on.clipboard",
                            tint: Color(hex: "#0A84FF"),
                            title: item.text.replacingOccurrences(of: "\n", with: " "),
                            subtitle: "Copy from history"
                        ) {
                            appState.clipboard.copyBack(item)
                            appState.showToast("Copied")
                            appState.isSearchOpen = false
                        }
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(NotchTheme.shellBackground.opacity(0.985))
        .onAppear {
            appState.onRequestFocus?()
            isFocused = true
        }
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var mathResult: Double? {
        QuickMathEvaluator.evaluate(trimmedQuery)
    }

    private var matchingTools: [NotchTool] {
        if trimmedQuery.isEmpty { return appState.enabledTools }
        let q = trimmedQuery.lowercased()
        return NotchTool.allCases.filter { tool in
            tool.title.lowercased().contains(q) || tool.searchKeywords.contains(where: { $0.contains(q) })
        }
    }

    private var matchingTasks: [TaskItem] {
        guard !trimmedQuery.isEmpty else { return [] }
        let q = trimmedQuery.lowercased()
        return appState.tasks.items.filter { $0.title.lowercased().contains(q) }
    }

    private var matchingNotes: [NoteItem] {
        guard !trimmedQuery.isEmpty else { return [] }
        let q = trimmedQuery.lowercased()
        return appState.notes.notes.filter {
            $0.title.lowercased().contains(q) || $0.body.lowercased().contains(q)
        }
    }

    private var matchingClipboard: [ClipboardItem] {
        guard !trimmedQuery.isEmpty else { return [] }
        let q = trimmedQuery.lowercased()
        return appState.clipboard.items.filter { $0.text.lowercased().contains(q) }
    }

    private func handleSubmit() {
        if let value = mathResult {
            let formatted = QuickMathEvaluator.format(value)
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(formatted, forType: .string)
            appState.showToast("Copied \(formatted)")
            appState.isSearchOpen = false
        } else if let firstTool = matchingTools.first, !trimmedQuery.isEmpty {
            appState.openTool(firstTool)
        } else if !trimmedQuery.isEmpty {
            appState.askAI(prompt: trimmedQuery)
        }
    }

    @ViewBuilder
    private func paletteRow(icon: String, tint: Color, title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 22)
                Text(title)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(NotchTheme.primaryText)
                    .lineLimit(1)
                Spacer()
                Text(subtitle)
                    .font(.system(size: 10.5))
                    .foregroundStyle(NotchTheme.tertiaryText)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.white.opacity(0.035)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
