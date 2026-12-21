import Foundation
import Observation
import NotchPocketCore

private struct PersistedNotes: Codable {
    var notes: [NoteItem]
    var activeDays: [String]
}

@MainActor
@Observable
final class NotesStore {
    private let filename = "notes.json"
    var notes: [NoteItem] = []
    var selectedNoteID: UUID?
    private var activeDayKeys: Set<String> = []

    init() {
        if let loaded = AppStorageDirectory.load(PersistedNotes.self, from: filename), !loaded.notes.isEmpty {
            notes = loaded.notes
            activeDayKeys = Set(loaded.activeDays)
        } else {
            notes = [NoteItem(title: "Scratchpad", body: "")]
        }
        selectedNoteID = notes.first?.id
    }

    var selectedNote: NoteItem? {
        notes.first { $0.id == selectedNoteID } ?? notes.first
    }

    var writingStreak: Int {
        WritingStreakCalculator.streak(activeDayKeys: activeDayKeys)
    }

    var totalWords: Int {
        notes.reduce(0) { $0 + $1.wordCount }
    }

    func createNote() {
        let note = NoteItem(title: "Note \(notes.count + 1)", body: "")
        notes.insert(note, at: 0)
        selectedNoteID = note.id
        persist()
    }

    func updateSelected(title: String? = nil, body: String? = nil) {
        guard let id = selectedNoteID ?? notes.first?.id,
              let idx = notes.firstIndex(where: { $0.id == id }) else { return }
        if let title { notes[idx].title = title }
        if let body {
            notes[idx].body = body
            if !body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                activeDayKeys.insert(WritingStreakCalculator.dayKey(for: Date()))
            }
        }
        notes[idx].updatedAt = Date()
        persist()
    }

    func delete(_ id: UUID) {
        notes.removeAll { $0.id == id }
        if notes.isEmpty {
            notes.append(NoteItem(title: "Scratchpad", body: ""))
        }
        if selectedNoteID == id {
            selectedNoteID = notes.first?.id
        }
        persist()
    }

    private func persist() {
        let payload = PersistedNotes(notes: notes, activeDays: Array(activeDayKeys).sorted())
        AppStorageDirectory.save(payload, to: filename)
    }
}
