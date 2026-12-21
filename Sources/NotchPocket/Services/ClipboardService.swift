import AppKit
import Foundation
import Observation
import NotchPocketCore

@MainActor
@Observable
final class ClipboardService {
    private let filename = "clipboard.json"
    private let maxItems = 50
    var items: [ClipboardItem] = []
    private var timer: Timer?
    private var lastChangeCount = NSPasteboard.general.changeCount
    private var isEnabled = true
    private var ignoreNextChange = false

    init() {
        if let loaded = AppStorageDirectory.load([ClipboardItem].self, from: filename) {
            items = ClipboardAnalyzer.sortPinnedFirst(loaded)
        }
    }

    func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
        timer?.invalidate()
        timer = nil
        if enabled {
            lastChangeCount = NSPasteboard.general.changeCount
            timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    self?.pollPasteboard()
                }
            }
        }
    }

    func copyBack(_ item: ClipboardItem) {
        let pb = NSPasteboard.general
        pb.clearContents()
        ignoreNextChange = true
        switch item.kind {
        case .file:
            if let path = item.filePath {
                pb.writeObjects([URL(fileURLWithPath: path) as NSURL])
            } else {
                pb.setString(item.text, forType: .string)
            }
        case .image:
            if let name = item.thumbnailFileName {
                let url = AppStorageDirectory.clipboardThumbnails.appendingPathComponent(name)
                if let img = NSImage(contentsOf: url) {
                    pb.writeObjects([img])
                }
            }
        case .text, .url, .color:
            pb.setString(item.text, forType: .string)
        }
    }

    func togglePin(_ id: UUID) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        items[idx].isPinned.toggle()
        items = ClipboardAnalyzer.sortPinnedFirst(items)
        persist()
    }

    func delete(_ id: UUID) {
        if let item = items.first(where: { $0.id == id }), let name = item.thumbnailFileName {
            removeThumbnail(name)
        }
        items.removeAll { $0.id == id }
        persist()
    }

    func clearUnpinned() {
        let removed = items.filter { !$0.isPinned }
        for item in removed {
            if let name = item.thumbnailFileName {
                removeThumbnail(name)
            }
        }
        items = items.filter { $0.isPinned }
        persist()
    }

    func thumbnailURL(for item: ClipboardItem) -> URL? {
        guard let name = item.thumbnailFileName else { return nil }
        return AppStorageDirectory.clipboardThumbnails.appendingPathComponent(name)
    }

    func latestText() -> String? {
        items.first(where: { $0.kind == .text || $0.kind == .url })?.text
    }

    private func pollPasteboard() {
        guard isEnabled else { return }
        let pb = NSPasteboard.general
        guard pb.changeCount != lastChangeCount else { return }
        lastChangeCount = pb.changeCount
        if ignoreNextChange {
            ignoreNextChange = false
            return
        }

        // Check file URLs first
        if let urls = pb.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL],
           let first = urls.first {
            let item = ClipboardItem(kind: .file, text: first.lastPathComponent, filePath: first.path)
            insertItem(item)
            return
        }

        // Check text
        if let string = pb.string(forType: .string) {
            let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            let clipped = trimmed.count > 4000 ? String(trimmed.prefix(4000)) : trimmed
            let detected = ClipboardAnalyzer.detectKind(text: clipped)
            let item = ClipboardItem(kind: detected.kind, text: clipped, hexColor: detected.hex)
            insertItem(item)
            return
        }

        // Check image (save compact JPEG thumbnail to disk instead of keeping bitmaps in RAM)
        if let img = NSImage(pasteboard: pb) {
            autoreleasepool {
                if let fileName = saveCompactThumbnail(from: img) {
                    let sizeDesc = "\(Int(img.size.width))×\(Int(img.size.height)) image"
                    let item = ClipboardItem(kind: .image, text: sizeDesc, thumbnailFileName: fileName)
                    insertItem(item)
                }
            }
        }
    }

    private func insertItem(_ item: ClipboardItem) {
        let updated = ClipboardAnalyzer.insert(item, into: items, maxItems: maxItems)
        items = updated.items
        for evicted in updated.evicted {
            if let name = evicted.thumbnailFileName {
                removeThumbnail(name)
            }
        }
        persist()
    }

    private func saveCompactThumbnail(from image: NSImage) -> String? {
        let maxSide: CGFloat = 320
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }
        let scale = min(1.0, maxSide / max(size.width, size.height))
        let targetSize = NSSize(width: round(size.width * scale), height: round(size.height * scale))

        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(targetSize.width),
            pixelsHigh: Int(targetSize.height),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )
        guard let rep else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(origin: .zero, size: targetSize), from: .zero, operation: .copy, fraction: 1.0)
        NSGraphicsContext.restoreGraphicsState()

        guard let jpegData = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.72]) else {
            return nil
        }
        let name = "\(UUID().uuidString).jpg"
        let url = AppStorageDirectory.clipboardThumbnails.appendingPathComponent(name)
        do {
            try jpegData.write(to: url, options: .atomic)
            return name
        } catch {
            return nil
        }
    }

    private func removeThumbnail(_ name: String) {
        let url = AppStorageDirectory.clipboardThumbnails.appendingPathComponent(name)
        try? FileManager.default.removeItem(at: url)
    }

    private func persist() {
        AppStorageDirectory.save(items, to: filename)
    }
}
