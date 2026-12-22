import AppKit
import Foundation
import Observation
import Vision

@MainActor
@Observable
final class ScreenOCRService {
    var isProcessing = false
    var lastExtractedText: String?

    /// Hides the notch briefly, launches interactive macOS screenshot selection (`screencapture -i`),
    /// runs local Apple Vision OCR (Czech + English), copies text to pasteboard, and restores the notch.
    func captureAreaAndRecognize(hideNotch: @escaping @MainActor (Bool) -> Void) async -> String? {
        guard !isProcessing else { return nil }
        isProcessing = true
        defer {
            hideNotch(false)
            isProcessing = false
        }

        hideNotch(true)
        try? await Task.sleep(for: .milliseconds(90))

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("NotchPocket-OCR-\(UUID().uuidString).png")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let captured = await Task.detached(priority: .userInitiated) { () -> Bool in
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            proc.arguments = ["-i", "-x", tempURL.path]
            try? proc.run()
            proc.waitUntilExit()
            return proc.terminationStatus == 0 && FileManager.default.fileExists(atPath: tempURL.path)
        }.value

        guard captured,
              let image = NSImage(contentsOf: tempURL),
              let text = await recognizeText(in: image),
              !text.isEmpty else {
            return nil
        }

        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        lastExtractedText = text
        return text
    }

    func recognizeClipboardImage() async -> String? {
        guard !isProcessing else { return nil }
        isProcessing = true
        defer { isProcessing = false }

        guard let image = NSImage(pasteboard: .general),
              let text = await recognizeText(in: image),
              !text.isEmpty else {
            return nil
        }

        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        lastExtractedText = text
        return text
    }

    private func recognizeText(in nsImage: NSImage) async -> String? {
        var rect = NSRect(origin: .zero, size: nsImage.size)
        guard let cgImage = nsImage.cgImage(forProposedRect: &rect, context: nil, hints: nil) else {
            return nil
        }
        return await Task.detached(priority: .userInitiated) { () -> String? in
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["cs-CZ", "en-US"]
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
                let lines = (request.results ?? []).compactMap { obs in
                    obs.topCandidates(1).first?.string
                }
                let joined = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
                return joined.isEmpty ? nil : joined
            } catch {
                return nil
            }
        }.value
    }
}
