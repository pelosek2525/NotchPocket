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
                        .background(RoundedRectangle(cornerRadius: 6).fill(NotchTheme.controlBackground))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                // Sidebar note list
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(store.notes) { note in
                            let selected = (active?.id == note.id)
                            Button {
                                store.selectedNoteID = note.id
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(note.title.isEmpty ? "Untitled" : note.title)
                                        .font(.system(size: 11.5, weight: .semibold))
                                        .foregroundStyle(selected ? .white : NotchTheme.primaryText)
                                        .lineLimit(1)
                                    Text(note.previewLine)
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(NotchTheme.tertiaryText)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(7)
                                .background(RoundedRectangle(cornerRadius: 8).fill(selected ? Color(hex: "#FFD60A").opacity(0.16) : NotchTheme.cardBackground))
                                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(selected ? Color(hex: "#FFD60A").opacity(0.4) : NotchTheme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(width: 145)

                // Editor
                if let active {
                    VStack(spacing: 6) {
                        HStack {
                            TextField("Title", text: Binding(
                                get: { active.title },
                                set: { store.updateSelected(title: $0) }
                            ))
                            .textFieldStyle(.plain)
                            .font(.system(size: 12.5, weight: .semibold))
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

                        TextEditor(text: Binding(
                            get: { active.body },
                            set: { store.updateSelected(body: $0) }
                        ))
                        .font(.system(size: 12))
                        .foregroundStyle(.white)
                        .scrollContentBackground(.hidden)
                        .background(Color.clear)
                        .onTapGesture { appState.onRequestFocus?() }

                        HStack {
                            Text("\(active.wordCount) words · \(active.charCount) chars")
                                .font(.system(size: 10))
                                .foregroundStyle(NotchTheme.tertiaryText)
                            Spacer()
                            if !active.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Button {
                                    appState.askAI(prompt: "Polish and tighten this note:\n\n\(active.body)")
                                } label: {
                                    Label("Polish with AI", systemImage: "sparkles")
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundStyle(Color(hex: "#D97757"))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(NotchTheme.cardBackground))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(NotchTheme.border, lineWidth: 1))
                }
            }
        }
        .padding(.horizontal, 14)
    }
}
