import AppKit
import Foundation
import ImageIO
import Observation
import PDFKit
import UniformTypeIdentifiers

enum FileConversionFormat: String, CaseIterable, Identifiable {
    case jpg = "JPG"
    case png = "PNG"
    case heic = "HEIC"
    case tiff = "TIFF"
    case pdf = "PDF"

    var id: String { rawValue }
    var fileExtension: String { rawValue.lowercased() }

    var utType: UTType {
        switch self {
        case .jpg: return .jpeg
        case .png: return .png
        case .heic: return .heic
        case .tiff: return .tiff
        case .pdf: return .pdf
        }
    }
}

struct ShelfFileItem: Identifiable, Equatable {
    let id: UUID
    let url: URL
    let name: String
    let sizeText: String
    let ext: String
    let isImage: Bool
    let isDirectory: Bool
    let thumbnail: NSImage?

    static func == (lhs: ShelfFileItem, rhs: ShelfFileItem) -> Bool {
        lhs.id == rhs.id && lhs.url == rhs.url
    }
}

@MainActor
@Observable
final class FileShelfService {
    var items: [ShelfFileItem] = []
    var statusMessage: String?
    var isWorking = false

    // Optional converter drawer settings
    var targetFormat: FileConversionFormat = .png
    var quality: Double = 0.85
    var maxWidth: Int = 0

    func addFiles(_ urls: [URL]) {
        var added = 0
        for url in urls {
            let standardized = url.standardizedFileURL
            if items.contains(where: { $0.url.standardizedFileURL == standardized }) {
                continue
            }
            let item = Self.makeItem(from: standardized)
            items.insert(item, at: 0)
            added += 1
        }
        if added > 0 {
            statusMessage = "\(items.count) item(s) on shelf"
        }
    }

    func remove(_ id: UUID) {
        items.removeAll { $0.id == id }
        statusMessage = items.isEmpty ? nil : "\(items.count) item(s) on shelf"
    }

    func clearAll() {
        items.removeAll()
        statusMessage = nil
    }

    func openItem(_ item: ShelfFileItem) {
        NSWorkspace.shared.open(item.url)
    }

    func revealInFinder(_ item: ShelfFileItem) {
        NSWorkspace.shared.activateFileViewerSelecting([item.url])
    }

    func copyFilesToPasteboard(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.writeObjects(urls.map { $0 as NSURL })
    }

    func shareViaAirDrop(_ urls: [URL]) {
        guard !urls.isEmpty, let service = NSSharingService(named: .sendViaAirDrop) else {
            statusMessage = "AirDrop unavailable."
            return
        }
        service.perform(withItems: urls)
    }

    func zipShelfFiles() {
        guard !items.isEmpty, !isWorking else { return }
        isWorking = true
        statusMessage = "Creating ZIP…"
        let urls = items.map(\.url)

        Task.detached(priority: .userInitiated) {
            let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Downloads")
            let fm = FileManager.default
            let staging = fm.temporaryDirectory.appendingPathComponent("NotchPocketZip-\(UUID().uuidString)", isDirectory: true)
            try? fm.createDirectory(at: staging, withIntermediateDirectories: true)
            defer { try? fm.removeItem(at: staging) }

            for url in urls {
                let dst = staging.appendingPathComponent(url.lastPathComponent)
                try? fm.copyItem(at: url, to: dst)
            }

            let outURL = Self.uniqueOutputURL(in: downloads, baseName: "NotchPocket_Shelf", ext: "zip")
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
            proc.arguments = ["-c", "-k", "--keepParent", staging.path, outURL.path]
            try? proc.run()
            proc.waitUntilExit()

            let ok = (proc.terminationStatus == 0 && fm.fileExists(atPath: outURL.path))
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.isWorking = false
                if ok {
                    self.addFiles([outURL])
                    self.statusMessage = "ZIP added to shelf & Downloads"
                } else {
                    self.statusMessage = "Could not create ZIP."
                }
            }
        }
    }

    func convertImagesAndPDFs() {
        guard !items.isEmpty, !isWorking else { return }
        isWorking = true
        statusMessage = "Converting…"
        let inputs = items.map(\.url)
        let format = targetFormat
        let qualityVal = quality
        let widthCap = maxWidth

        Task.detached(priority: .userInitiated) {
            let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Downloads")
            var outputs: [URL] = []

            if format == .pdf {
                let doc = PDFDocument()
                var pageIndex = 0
                for url in inputs {
                    autoreleasepool {
                        if let img = NSImage(contentsOf: url), let page = PDFPage(image: img) {
                            doc.insert(page, at: pageIndex)
                            pageIndex += 1
                        }
                    }
                }
                if doc.pageCount > 0 {
                    let outURL = Self.uniqueOutputURL(in: downloads, baseName: "NotchPocket_Combined", ext: "pdf")
                    if doc.write(to: outURL) {
                        outputs.append(outURL)
                    }
                }
            } else {
                for url in inputs {
                    autoreleasepool {
                        if url.pathExtension.lowercased() == "pdf" {
                            outputs.append(contentsOf: Self.renderPDFToImages(url: url, format: format, quality: qualityVal, maxWidth: widthCap, outputDir: downloads))
                        } else if let out = Self.convertImage(url: url, format: format, quality: qualityVal, maxWidth: widthCap, outputDir: downloads) {
                            outputs.append(out)
                        }
                    }
                }
            }

            let created = outputs
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.isWorking = false
                if !created.isEmpty {
                    self.addFiles(created)
                    self.statusMessage = "Converted \(created.count) file(s) → Downloads & shelf"
                } else {
                    self.statusMessage = "No compatible image/PDF files found."
                }
            }
        }
    }

    private static func makeItem(from url: URL) -> ShelfFileItem {
        let keys: Set<URLResourceKey> = [.fileSizeKey, .isDirectoryKey]
        let vals = try? url.resourceValues(forKeys: keys)
        let isDir = vals?.isDirectory ?? false
        let ext = url.pathExtension.lowercased()
        let imageExts: Set<String> = ["png", "jpg", "jpeg", "heic", "webp", "gif", "tiff", "bmp"]
        let isImg = !isDir && imageExts.contains(ext)

        let sizeText: String
        if isDir {
            sizeText = "Folder"
        } else if let bytes = vals?.fileSize {
            sizeText = ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
        } else {
            sizeText = ext.isEmpty ? "File" : ext.uppercased()
        }

        let thumb: NSImage?
        if isImg {
            thumb = loadThumbnail(url: url, maxPixel: 140) ?? NSWorkspace.shared.icon(forFile: url.path)
        } else {
            let icon = NSWorkspace.shared.icon(forFile: url.path)
            icon.size = NSSize(width: 96, height: 96)
            thumb = icon
        }

        return ShelfFileItem(
            id: UUID(),
            url: url,
            name: url.lastPathComponent,
            sizeText: sizeText,
            ext: ext.uppercased(),
            isImage: isImg,
            isDirectory: isDir,
            thumbnail: thumb
        )
    }

    private static func loadThumbnail(url: URL, maxPixel: Int) -> NSImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
            kCGImageSourceCreateThumbnailWithTransform: true
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else { return nil }
        return NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
    }

    private nonisolated static func convertImage(url: URL, format: FileConversionFormat, quality: Double, maxWidth: Int, outputDir: URL) -> URL? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let cgImage: CGImage?
        if maxWidth > 0 {
            let opts: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: maxWidth,
                kCGImageSourceCreateThumbnailWithTransform: true
            ]
            cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, opts as CFDictionary)
        } else {
            cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil)
        }
        guard let image = cgImage else { return nil }
        let outURL = uniqueOutputURL(in: outputDir, baseName: url.deletingPathExtension().lastPathComponent, ext: format.fileExtension)
        guard let dest = CGImageDestinationCreateWithURL(outURL as CFURL, format.utType.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(dest, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        return CGImageDestinationFinalize(dest) ? outURL : nil
    }

    private nonisolated static func renderPDFToImages(url: URL, format: FileConversionFormat, quality: Double, maxWidth: Int, outputDir: URL) -> [URL] {
        guard let doc = PDFDocument(url: url) else { return [] }
        let baseName = url.deletingPathExtension().lastPathComponent
        var saved: [URL] = []
        for index in 0..<min(doc.pageCount, 20) {
            autoreleasepool {
                guard let page = doc.page(at: index) else { return }
                let bounds = page.bounds(for: .mediaBox)
                let scale: CGFloat = maxWidth > 0 ? min(2.0, CGFloat(maxWidth) / max(1, bounds.width)) : 2.0
                let img = page.thumbnail(of: NSSize(width: bounds.width * scale, height: bounds.height * scale), for: .mediaBox)
                var rect = NSRect(origin: .zero, size: img.size)
                guard let cg = img.cgImage(forProposedRect: &rect, context: nil, hints: nil) else { return }
                let outURL = uniqueOutputURL(in: outputDir, baseName: "\(baseName)_p\(index + 1)", ext: format.fileExtension)
                guard let dest = CGImageDestinationCreateWithURL(outURL as CFURL, format.utType.identifier as CFString, 1, nil) else { return }
                CGImageDestinationAddImage(dest, cg, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
                if CGImageDestinationFinalize(dest) { saved.append(outURL) }
            }
        }
        return saved
    }

    private nonisolated static func uniqueOutputURL(in dir: URL, baseName: String, ext: String) -> URL {
        var candidate = dir.appendingPathComponent("\(baseName).\(ext)")
        var counter = 1
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = dir.appendingPathComponent("\(baseName)_\(counter).\(ext)")
            counter += 1
        }
        return candidate
    }
}
