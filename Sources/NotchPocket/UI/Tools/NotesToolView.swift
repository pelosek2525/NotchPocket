import SwiftUI
import NotchPocketCore

struct NotesToolView: View {
    @Bindable var appState: AppState
    @Environment(\.notchPalette) private var palette
    @State private var isPreview = false

    var body: some View {
        let store = appState.notes
        let active = store.selectedNote
        VStack(spacing: 8) {
            HStack {
                Text("Notes")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Label("\(store.writingStreak)d streak", systemImage: "flame.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color(hex: "#FF9F0A"))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color(hex: "#FF9F0A").opacity(0.14)))
                CraftedSegmentedControl(
                    options: [(false, "Edit"), (true, "Preview")],
                    selection: $isPreview,
                    accent: palette.accent.opacity(0.45)
                )
                Button {
                    store.createNote()
                    isPreview = false
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(palette.surfaceHoverTop))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 9) {
                // Sidebar note list
                ScrollView {
                    VStack(spacing: 5) {
                        ForEach(store.notes) { note in
                            let selected = (active?.id == note.id)
                            Button {
                                store.selectedNoteID = note.id
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(note.title.isEmpty ? "Untitled" : note.title)
                                        .font(.system(size: 11.5, weight: selected ? .semibold : .medium))
                                        .foregroundStyle(selected ? .white : NotchTheme.primaryText)
                                        .lineLimit(1)
                                    Text(note.previewLine)
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(NotchTheme.tertiaryText)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 7)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(selected ? palette.accent.opacity(0.24) : palette.surfaceBottom)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(selected ? palette.accent.opacity(0.45) : Color.clear, lineWidth: 0.6)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(width: 146)

                // Editor / Markdown Preview
                if let active {
                    CraftedSurface(padding: 11, cornerRadius: 14) {
                        VStack(spacing: 6) {
                            HStack {
                                TextField("Title", text: Binding(
                                    get: { active.title },
                                    set: { store.updateSelected(title: $0) }
                                ))
                                .textFieldStyle(.plain)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white)
                                .onTapGesture { appState.onRequestFocus?() }

                                Button {
                                    store.delete(active.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(NotchTheme.tertiaryText)
                                }
                                .buttonStyle(.plain)
                            }

                            Rectangle()
                                .fill(Color.white.opacity(0.08))
                                .frame(height: 0.6)

                            if isPreview {
                                NoteMarkdownPreviewView(
                                    markdown: active.body,
                                    accent: palette.accent,
                                    onToggleCheckbox: { lineIndex in
                                        toggleCheckbox(in: active.body, lineIndex: lineIndex)
                                    }
                                )
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            } else {
                                CraftedTextView(
                                    text: Binding(
                                        get: { active.body },
                                        set: { store.updateSelected(body: $0) }
                                    ),
                                    font: .systemFont(ofSize: 12.5, weight: .regular)
                                )
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                            }

                            // Footer: minimal Markdown quick-insert bar + stats
                            HStack(spacing: 5) {
                                if !isPreview {
                                    mdButton("H") { insertMarkdown(prefix: "## ", into: active.body) }
                                    mdButton("B") { insertMarkdown(prefix: "**bold**", into: active.body) }
                                    mdButton("I") { insertMarkdown(prefix: "*italic*", into: active.body) }
                                    mdButton("•") { insertMarkdown(prefix: "- ", into: active.body) }
                                    mdButton("☐") { insertMarkdown(prefix: "- [ ] ", into: active.body) }
                                    mdButton("</>") { insertMarkdown(prefix: "`code`", into: active.body) }
                                } else {
                                    Text("\(active.wordCount) words · \(active.charCount) chars")
                                        .font(.system(size: 10))
                                        .foregroundStyle(NotchTheme.tertiaryText)
                                }
                                Spacer()
                                if !active.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    Button {
                                        appState.askAI(prompt: "Polish and tighten this note while keeping the same language:\n\n\(active.body)")
                                    } label: {
                                        Label("Polish", systemImage: "sparkles")
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(palette.accent)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 15)
    }

    private func mdButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(NotchTheme.secondaryText)
                .padding(.horizontal, 6)
                .padding(.vertical, 2.5)
                .background(RoundedRectangle(cornerRadius: 5).fill(Color.white.opacity(0.07)))
        }
        .buttonStyle(.plain)
    }

    private func insertMarkdown(prefix: String, into current: String) {
        let sep = (current.isEmpty || current.hasSuffix("\n") || prefix.hasPrefix("*") || prefix.hasPrefix("`")) ? (current.isEmpty || current.hasSuffix("\n") ? "" : " ") : "\n"
        appState.notes.updateSelected(body: current + sep + prefix)
    }

    private func toggleCheckbox(in text: String, lineIndex: Int) {
        var lines = text.components(separatedBy: "\n")
        guard lines.indices.contains(lineIndex) else { return }
        if lines[lineIndex].hasPrefix("- [ ] ") {
            lines[lineIndex] = "- [x] " + lines[lineIndex].dropFirst(6)
        } else if lines[lineIndex].hasPrefix("- [x] ") || lines[lineIndex].hasPrefix("- [X] ") {
            lines[lineIndex] = "- [ ] " + lines[lineIndex].dropFirst(6)
        }
        appState.notes.updateSelected(body: lines.joined(separator: "\n"))
    }
}

private struct NoteMarkdownPreviewView: View {
    let markdown: String
    let accent: Color
    let onToggleCheckbox: (Int) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 5) {
                if markdown.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("Nothing to preview yet.")
                        .font(.system(size: 12))
                        .foregroundStyle(NotchTheme.tertiaryText)
                } else {
                    let lines = markdown.components(separatedBy: "\n")
                    ForEach(Array(lines.enumerated()), id: \.offset) { idx, line in
                        renderLine(line, index: idx)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 4)
        }
    }

    @ViewBuilder
    private func renderLine(_ line: String, index: Int) -> some View {
        if line.hasPrefix("### ") {
            inlineText(String(line.dropFirst(4)), size: 12.5, weight: .semibold)
        } else if line.hasPrefix("## ") {
            inlineText(String(line.dropFirst(3)), size: 14, weight: .bold)
        } else if line.hasPrefix("# ") {
            inlineText(String(line.dropFirst(2)), size: 16, weight: .bold)
        } else if line.hasPrefix("- [ ] ") || line.hasPrefix("- [x] ") || line.hasPrefix("- [X] ") {
            let checked = line.hasPrefix("- [x] ") || line.hasPrefix("- [X] ")
            Button {
                onToggleCheckbox(index)
            } label: {
                HStack(alignment: .top, spacing: 7) {
                    Image(systemName: checked ? "checkmark.square.fill" : "square")
                        .font(.system(size: 12))
                        .foregroundStyle(checked ? Color(hex: "#30D158") : NotchTheme.secondaryText)
                        .padding(.top, 1.5)
                    inlineText(String(line.dropFirst(6)), size: 12, weight: .regular)
                        .strikethrough(checked)
                        .foregroundStyle(checked ? NotchTheme.tertiaryText : .white)
                }
            }
            .buttonStyle(.plain)
        } else if line.hasPrefix("- ") || line.hasPrefix("* ") {
            HStack(alignment: .top, spacing: 7) {
                Circle().fill(accent).frame(width: 4, height: 4).padding(.top, 6)
                inlineText(String(line.dropFirst(2)), size: 12, weight: .regular)
            }
        } else if line.hasPrefix("> ") {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 2).fill(accent.opacity(0.65)).frame(width: 2.5)
                inlineText(String(line.dropFirst(2)), size: 12, weight: .regular)
                    .foregroundStyle(NotchTheme.secondaryText)
            }
        } else if line.trimmingCharacters(in: .whitespaces).isEmpty {
            Spacer().frame(height: 4)
        } else {
            inlineText(line, size: 12, weight: .regular)
        }
    }

    private func inlineText(_ raw: String, size: CGFloat, weight: Font.Weight) -> Text {
        if let attr = try? AttributedString(
            markdown: raw,
            options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return Text(attr).font(.system(size: size, weight: weight))
        }
        return Text(raw).font(.system(size: size, weight: weight))
    }
}
