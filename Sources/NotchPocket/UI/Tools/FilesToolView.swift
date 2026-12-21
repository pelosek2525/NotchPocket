import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct FilesToolView: View {
    @Bindable var appState: AppState
    @State private var isDropTargeted = false

    var body: some View {
        let fc = appState.fileConverter
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("Files & Converter")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Button("Add Files…") { pickFiles() }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 6).fill(NotchTheme.controlBackground))
                    .buttonStyle(.plain)
                if !fc.stagedFiles.isEmpty {
                    Button("Clear") { fc.clear() }
                        .font(.system(size: 10.5))
                        .foregroundStyle(NotchTheme.tertiaryText)
                        .buttonStyle(.plain)
                }
            }

            // Drop zone
            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(isDropTargeted ? Color(hex: "#BF5AF2").opacity(0.14) : NotchTheme.cardBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(
                                isDropTargeted ? Color(hex: "#BF5AF2") : NotchTheme.borderStrong,
                                style: StrokeStyle(lineWidth: 1, dash: [5, 4])
                            )
                    )
                if fc.stagedFiles.isEmpty {
                    VStack(spacing: 4) {
                        Image(systemName: "arrow.down.doc.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(Color(hex: "#BF5AF2"))
                        Text("Drop images or PDFs onto the notch")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(NotchTheme.primaryText)
                        Text("Convert to JPG / PNG / HEIC / TIFF / PDF or AirDrop")
                            .font(.system(size: 10))
                            .foregroundStyle(NotchTheme.tertiaryText)
                    }
                    .padding(.vertical, 16)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 4) {
                            ForEach(fc.stagedFiles, id: \.self) { url in
                                HStack(spacing: 7) {
                                    Image(systemName: "doc.fill")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color(hex: "#BF5AF2"))
                                    Text(url.lastPathComponent)
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    Spacer()
                                    Button { fc.removeFile(url) } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 10))
                                            .foregroundStyle(NotchTheme.tertiaryText)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.04)))
                            }
                        }
                        .padding(8)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
                handleDrop(providers)
            }

            // Conversion controls
            NotchCard(padding: 9) {
                VStack(spacing: 8) {
                    HStack {
                        Text("Format")
                            .font(.system(size: 11))
                            .foregroundStyle(NotchTheme.secondaryText)
                        Spacer()
                        Picker("", selection: $appState.fileConverter.targetFormat) {
                            ForEach(FileConversionFormat.allCases) { fmt in
                                Text(fmt.rawValue).tag(fmt)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 240)
                    }

                    HStack(spacing: 12) {
                        HStack(spacing: 6) {
                            Text("Quality \(Int(fc.quality * 100))%")
                                .font(.system(size: 10.5))
                                .foregroundStyle(NotchTheme.secondaryText)
                                .frame(width: 72, alignment: .leading)
                            Slider(value: $appState.fileConverter.quality, in: 0.2...1.0)
                        }
                        Picker("", selection: $appState.fileConverter.maxWidth) {
                            Text("Original").tag(0)
                            Text("1920px").tag(1920)
                            Text("1280px").tag(1280)
                            Text("800px").tag(800)
                        }
                        .frame(width: 96)
                    }

                    HStack(spacing: 8) {
                        if let status = fc.statusMessage {
                            Text(status)
                                .font(.system(size: 10.5))
                                .foregroundStyle(NotchTheme.secondaryText)
                                .lineLimit(1)
                        }
                        Spacer()
                        if !fc.lastOutputURLs.isEmpty {
                            Button("Show in Finder") { fc.revealLastOutput() }
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(Color(hex: "#64D2FF"))
                                .buttonStyle(.plain)
                        }
                        Button("AirDrop") { fc.shareViaAirDrop() }
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 7).fill(NotchTheme.controlBackground))
                            .buttonStyle(.plain)
                            .disabled(fc.stagedFiles.isEmpty && fc.lastOutputURLs.isEmpty)

                        Button(fc.isConverting ? "Working…" : "Convert → Downloads") {
                            fc.convertAll()
                        }
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(Color(hex: "#BF5AF2")))
                        .buttonStyle(.plain)
                        .disabled(fc.stagedFiles.isEmpty || fc.isConverting)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
    }

    private func pickFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.image, .pdf]
        if panel.runModal() == .OK {
            appState.fileConverter.addFiles(panel.urls)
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
                    appState.fileConverter.addFiles([url])
                }
            }
        }
        return found
    }
}
