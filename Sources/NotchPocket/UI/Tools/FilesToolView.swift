import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct FilesToolView: View {
    @Bindable var appState: AppState
    @State private var isDropTargeted = false
    @State private var showConverter = false
    @State private var hoveredID: UUID?

    var body: some View {
        @Bindable var shelf = appState.fileShelf
        VStack(alignment: .leading, spacing: 8) {
            // Header
            HStack(spacing: 8) {
                Text("File Shelf")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                if !shelf.items.isEmpty {
                    Text("\(shelf.items.count)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color(hex: "#BF5AF2"))
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color(hex: "#BF5AF2").opacity(0.18)))
                }
                Spacer()
                Button {
                    pickFiles()
                } label: {
                    Label("Add", systemImage: "plus")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.white.opacity(0.10)))
                }
                .buttonStyle(.plain)

                if !shelf.items.isEmpty {
                    Button {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                            shelf.clearAll()
                        }
                    } label: {
                        Text("Clear")
                            .font(.system(size: 11))
                            .foregroundStyle(NotchTheme.tertiaryText)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Main Shelf Area
            ZStack {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(isDropTargeted ? Color(hex: "#BF5AF2").opacity(0.12) : Color.white.opacity(0.032))
                    .overlay(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .strokeBorder(
                                isDropTargeted ? Color(hex: "#BF5AF2").opacity(0.9) : Color.white.opacity(0.12),
                                style: StrokeStyle(lineWidth: isDropTargeted ? 1.6 : 1, dash: [6, 5])
                            )
                    )

                if shelf.items.isEmpty {
                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(Color(hex: "#BF5AF2").opacity(0.14))
                                .frame(width: 48, height: 48)
                            Image(systemName: "tray.and.arrow.down.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(Color(hex: "#BF5AF2"))
                        }
                        Text("Drop files or folders to hold")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("Drag them back out into Slack, Mail, Finder, or any app anytime.")
                            .font(.system(size: 10.5))
                            .foregroundStyle(NotchTheme.tertiaryText)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 320)
                    }
                    .padding(16)
                } else {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 122), spacing: 8)], spacing: 8) {
                            ForEach(shelf.items) { item in
                                shelfCard(item)
                            }
                        }
                        .padding(10)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
                handleDrop(providers)
            }

            // Optional collapsible quick converter drawer
            if showConverter && !shelf.items.isEmpty {
                CraftedSurface(padding: 9, cornerRadius: 12) {
                    VStack(spacing: 7) {
                        HStack {
                            Text("Convert images / PDFs → Downloads")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(NotchTheme.secondaryText)
                            Spacer()
                            CraftedSegmentedControl(
                                options: FileConversionFormat.allCases.map { ($0, $0.rawValue) },
                                selection: $shelf.targetFormat,
                                accent: Color(hex: "#BF5AF2").opacity(0.55)
                            )
                        }
                        HStack(spacing: 10) {
                            Text("Quality \(Int(shelf.quality * 100))%")
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(NotchTheme.tertiaryText)
                                .frame(width: 72, alignment: .leading)
                            CraftedSlider(value: $shelf.quality, range: 0.2...1.0, tint: Color(hex: "#BF5AF2"), height: 7)
                            Button(shelf.isWorking ? "Working…" : "Run") {
                                shelf.convertImagesAndPDFs()
                            }
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color(hex: "#BF5AF2")))
                            .buttonStyle(.plain)
                            .disabled(shelf.isWorking)
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            // Bottom action bar
            HStack(spacing: 6) {
                if let status = shelf.statusMessage {
                    Text(status)
                        .font(.system(size: 10))
                        .foregroundStyle(NotchTheme.tertiaryText)
                        .lineLimit(1)
                } else {
                    Text("Tip: drag any card out to move or attach")
                        .font(.system(size: 10))
                        .foregroundStyle(NotchTheme.tertiaryText)
                }
                Spacer()

                actionPill("Copy All", icon: "doc.on.doc", enabled: !shelf.items.isEmpty) {
                    shelf.copyFilesToPasteboard(shelf.items.map(\.url))
                    appState.showToast("Copied \(shelf.items.count) file(s)")
                }
                actionPill("Zip", icon: "archivebox", enabled: !shelf.items.isEmpty && !shelf.isWorking) {
                    shelf.zipShelfFiles()
                }
                actionPill("AirDrop", icon: "airplayaudio", enabled: !shelf.items.isEmpty) {
                    shelf.shareViaAirDrop(shelf.items.map(\.url))
                }
                Button {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.85)) {
                        showConverter.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 10))
                        Text("Convert")
                            .font(.system(size: 10.5, weight: .semibold))
                    }
                    .foregroundStyle(showConverter ? .white : NotchTheme.secondaryText)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(showConverter ? Color(hex: "#BF5AF2").opacity(0.4) : Color.white.opacity(0.07)))
                }
                .buttonStyle(.plain)
                .disabled(shelf.items.isEmpty)
            }
        }
        .padding(.horizontal, 15)
    }

    private func shelfCard(_ item: ShelfFileItem) -> some View {
        let hovered = (hoveredID == item.id)
        return ZStack(alignment: .topTrailing) {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.white.opacity(0.05))
                    if let thumb = item.thumbnail {
                        Image(nsImage: thumb)
                            .resizable()
                            .aspectRatio(contentMode: item.isImage ? .fill : .fit)
                            .frame(maxWidth: .infinity, maxHeight: 62)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .padding(item.isImage ? 2 : 6)
                    } else {
                        Image(systemName: item.isDirectory ? "folder.fill" : "doc.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(Color(hex: "#BF5AF2"))
                    }
                }
                .frame(height: 64)

                VStack(spacing: 1.5) {
                    Text(item.name)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text(item.sizeText)
                        .font(.system(size: 9))
                        .foregroundStyle(NotchTheme.tertiaryText)
                }
            }
            .padding(7)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(hovered ? 0.095 : 0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(hovered ? Color.white.opacity(0.22) : Color.white.opacity(0.08), lineWidth: 0.6)
            )
            .contentShape(RoundedRectangle(cornerRadius: 12))
            .onTapGesture(count: 2) {
                appState.fileShelf.openItem(item)
            }
            .onDrag {
                NSItemProvider(object: item.url as NSURL)
            }
            .contextMenu {
                Button("Open") { appState.fileShelf.openItem(item) }
                Button("Reveal in Finder") { appState.fileShelf.revealInFinder(item) }
                Button("Copy File") {
                    appState.fileShelf.copyFilesToPasteboard([item.url])
                    appState.showToast("Copied file")
                }
                Button("AirDrop…") { appState.fileShelf.shareViaAirDrop([item.url]) }
                Divider()
                Button("Remove from Shelf", role: .destructive) {
                    appState.fileShelf.remove(item.id)
                }
            }

            if hovered {
                Button {
                    withAnimation(.spring(response: 0.22, dampingFraction: 0.85)) {
                        appState.fileShelf.remove(item.id)
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.9), Color.black.opacity(0.75))
                }
                .buttonStyle(.plain)
                .offset(x: 4, y: -4)
            }
        }
        .onHover { isOver in
            withAnimation(.easeOut(duration: 0.12)) {
                hoveredID = isOver ? item.id : (hoveredID == item.id ? nil : hoveredID)
            }
        }
    }

    private func actionPill(_ title: String, icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 9.5))
                Text(title)
                    .font(.system(size: 10.5, weight: .semibold))
            }
            .foregroundStyle(enabled ? .white : NotchTheme.tertiaryText)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(Capsule().fill(Color.white.opacity(enabled ? 0.09 : 0.04)))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func pickFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        if panel.runModal() == .OK {
            appState.fileShelf.addFiles(panel.urls)
        }
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        var found = false
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            found = true
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                guard let data = item as? Data,
                      let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
                Task { @MainActor in
                    appState.fileShelf.addFiles([url])
                }
            }
        }
        return found
    }
}
