import AppKit
import SwiftUI
import NotchPocketCore

struct EmojiToolView: View {
    @Bindable var appState: AppState
    @State private var query = ""
    @State private var selectedCategory: EmojiCategory?
    @State private var recents: [String] = []

    private var entries: [EmojiEntry] {
        EmojiCatalog.filter(query: query, category: selectedCategory)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("Emoji")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                TextField("Search emoji (English / Czech)…", text: $query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 8).fill(NotchTheme.cardBackground))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(NotchTheme.border, lineWidth: 1))
                    .onTapGesture { appState.onRequestFocus?() }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    catChip("All", nil)
                    ForEach(EmojiCategory.allCases) { cat in
                        catChip(cat.rawValue, cat)
                    }
                }
            }

            if !recents.isEmpty && query.isEmpty {
                HStack(spacing: 6) {
                    Text("Recent:")
                        .font(.system(size: 10))
                        .foregroundStyle(NotchTheme.tertiaryText)
                    ForEach(recents.prefix(8), id: \.self) { char in
                        Button { copy(char) } label: {
                            Text(char).font(.system(size: 17))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 38), spacing: 6)], spacing: 6) {
                    ForEach(entries) { entry in
                        Button {
                            copy(entry.char)
                        } label: {
                            Text(entry.char)
                                .font(.system(size: 21))
                                .frame(width: 38, height: 34)
                                .background(RoundedRectangle(cornerRadius: 7).fill(NotchTheme.cardBackground))
                        }
                        .buttonStyle(.plain)
                        .help(entry.name)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
    }

    private func catChip(_ label: String, _ cat: EmojiCategory?) -> some View {
        let selected = (selectedCategory == cat)
        return Button {
            selectedCategory = cat
        } label: {
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(selected ? .white : NotchTheme.secondaryText)
                .padding(.horizontal, 8)
                .padding(.vertical, 3.5)
                .background(Capsule().fill(selected ? Color.white.opacity(0.16) : NotchTheme.cardBackground))
        }
        .buttonStyle(.plain)
    }

    private func copy(_ char: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(char, forType: .string)
        recents.removeAll { $0 == char }
        recents.insert(char, at: 0)
        appState.showToast("Copied \(char)")
    }
}
