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

    var fileExtension: String {
        rawValue.lowercased()
    }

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

@MainActor
@Observable
final class FileConverterService {
    var stagedFiles: [URL] = []
    var targetFormat: FileConversionFormat = .png
    var quality: Double = 0.85
    var maxWidth: Int = 0 // 0 = original size
    var lastOutputURLs: [URL] = []
    var statusMessage: String?
    var isConverting = false

    func addFiles(_ urls: [URL]) {
        for url in urls where !stagedFiles.contains(url) {
            stagedFiles.append(url)
        }
        statusMessage = "\(stagedFiles.count) file(s) ready"
    }

    func removeFile(_ url: URL) {
        stagedFiles.removeAll { $0 == url }
    }

    func clear() {
        stagedFiles.removeAll()
        lastOutputURLs.removeAll()
        statusMessage = nil
    }

    func shareViaAirDrop() {
        let urls = lastOutputURLs.isEmpty ? stagedFiles : lastOutputURLs
        guard !urls.isEmpty, let service = NSSharingService(named: .sendViaAirDrop) else {
            statusMessage = "AirDrop unavailable."
            return
        }
        service.perform(withItems: urls)
    }

    func revealLastOutput() {
        guard let first = lastOutputURLs.first else { return }
        NSWorkspace.shared.activateFileViewerSelecting([first])
    }

    func convertAll() {
        guard !stagedFiles.isEmpty else { return }
        isConverting = true
        statusMessage = "Converting…"

        let inputs = stagedFiles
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

            let count = outputs.count
            await MainActor.run { [weak self] in
                self?.lastOutputURLs = outputs
                self?.isConverting = false
                self?.statusMessage = count > 0 ? "Saved \(count) file(s) to Downloads" : "No files could be converted."
            }
        }
    }

    private nonisolated static func convertImage(
        url: URL,
        format: FileConversionFormat,
        quality: Double,
        maxWidth: Int,
        outputDir: URL
    ) -> URL? {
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
        let baseName = url.deletingPathExtension().lastPathComponent
        let outURL = uniqueOutputURL(in: outputDir, baseName: baseName, ext: format.fileExtension)
        guard let dest = CGImageDestinationCreateWithURL(outURL as CFURL, format.utType.identifier as CFString, 1, nil) else {
            return nil
        }
        let props: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: quality]
        CGImageDestinationAddImage(dest, image, props as CFDictionary)
        return CGImageDestinationFinalize(dest) ? outURL : nil
    }

    private nonisolated static func renderPDFToImages(
        url: URL,
        format: FileConversionFormat,
        quality: Double,
        maxWidth: Int,
        outputDir: URL
    ) -> [URL] {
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
                let props: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: quality]
                CGImageDestinationAddImage(dest, cg, props as CFDictionary)
                if CGImageDestinationFinalize(dest) {
                    saved.append(outURL)
                }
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
