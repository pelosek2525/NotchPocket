import SwiftUI
import NotchPocketCore

struct NotesToolView: View {
    @Bindable var appState: AppState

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
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(Color(hex: "#FF9F0A"))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color(hex: "#FF9F0A").opacity(0.14)))
                Button {
                    store.createNote()
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.white.opacity(0.09)))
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
                                        .fill(selected ? Color(hex: "#FFD60A").opacity(0.16) : Color.white.opacity(0.035))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(selected ? Color(hex: "#FFD60A").opacity(0.45) : Color.clear, lineWidth: 0.6)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(width: 150)

                // Editor powered by native AppKit NSTextView for rock-solid ⌘C/⌘V/⌘X/⌘A/⌘Z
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
                                .fill(Color.white.opacity(0.07))
                                .frame(height: 0.6)

                            CraftedTextView(
                                text: Binding(
                                    get: { active.body },
                                    set: { store.updateSelected(body: $0) }
                                ),
                                font: .systemFont(ofSize: 12.5, weight: .regular)
                            )
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                            HStack {
                                Text("\(active.wordCount) words · \(active.charCount) chars")
                                    .font(.system(size: 10))
                                    .foregroundStyle(NotchTheme.tertiaryText)
                                Spacer()
                                if !active.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    Button {
                                        appState.askAI(prompt: "Polish and tighten this note while keeping the same language:\n\n\(active.body)")
                                    } label: {
                                        Label("Polish with AI", systemImage: "sparkles")
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(Color(hex: "#D97757"))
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
}
