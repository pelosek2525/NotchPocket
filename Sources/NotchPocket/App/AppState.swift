import AppKit
import Darwin
import Foundation
import IOKit.pwr_mgt
import Observation
import NotchPocketCore

enum MemoryMonitor {
    static func currentFootprintMB() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), intPtr, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }
        return Double(info.phys_footprint) / 1_048_576.0
    }
}

final class KeepAwakeManager {
    private var assertionID: IOPMAssertionID = 0
    private var isActive = false

    func setEnabled(_ enabled: Bool) {
        if enabled == isActive { return }
        if enabled {
            let reason = "NotchPocket Keep Awake" as CFString
            let status = IOPMAssertionCreateWithName(
                kIOPMAssertionTypeNoDisplaySleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                reason,
                &assertionID
            )
            isActive = (status == kIOReturnSuccess)
        } else {
            IOPMAssertionRelease(assertionID)
            assertionID = 0
            isActive = false
        }
    }

    deinit {
        if isActive {
            IOPMAssertionRelease(assertionID)
        }
    }
}

private struct PersistedPreferences: Codable {
    var enabledToolIDs: [String]
    var isTallMode: Bool
    var clipboardEnabled: Bool
    var screenTimeEnabled: Bool
    var openOnHover: Bool
    var themeRaw: String?
}

@MainActor
@Observable
final class AppState {
    private let prefsFile = "preferences.json"
    private let keepAwake = KeepAwakeManager()

    var theme: AppThemeKind = .navy {
        didSet {
            NotchTheme.current = NotchTheme.palette(for: theme)
            savePreferences()
        }
    }
    var palette: NotchPalette {
        NotchTheme.palette(for: theme)
    }

    var visualPhase: NotchVisualPhase = .closed
    var isExpanded = false
    var isPinned = false
    var isDragHoveringNotch = false
    var isTallMode = false {
        didSet {
            savePreferences()
            onLayoutChanged?()
        }
    }
    var selectedTool: NotchTool = .home {
        didSet {
            if oldValue == .stats && selectedTool != .stats {
                systemStats.stopPolling()
            }
        }
    }
    var isSearchOpen = false
    var showSettings = false
    var keepAwakeEnabled = false {
        didSet { keepAwake.setEnabled(keepAwakeEnabled) }
    }
    var openOnHover = true {
        didSet { savePreferences() }
    }
    var clipboardEnabled = true {
        didSet {
            clipboard.setEnabled(clipboardEnabled)
            savePreferences()
        }
    }
    var screenTimeEnabled = true {
        didSet {
            screenTime.setEnabled(screenTimeEnabled)
            savePreferences()
        }
    }
    var enabledTools: [NotchTool] = NotchTool.allCases {
        didSet {
            if !enabledTools.contains(.home) {
                enabledTools.insert(.home, at: 0)
            }
            if !enabledTools.contains(selectedTool) {
                selectedTool = .home
            }
            savePreferences()
        }
    }

    var notchWidth: CGFloat = 186
    var notchHeight: CGFloat = 32
    var expandedWidth: CGFloat = 676
    var expandedHeight: CGFloat = 476
    var isCanvasMode = true
    var toastMessage: String?
    private var toastTask: Task<Void, Never>?

    var onLayoutChanged: (() -> Void)?
    var onRequestCollapse: (() -> Void)?
    var onRequestFocus: (() -> Void)?
    var onSetHiddenForCapture: ((Bool) -> Void)?

    // Services
    let tasks = TasksStore()
    let notes = NotesStore()
    let timers = TimersManager()
    let nowPlaying = NowPlayingService()
    let calendar = CalendarService()
    let systemStats = SystemStatsService()
    let screenTime = ScreenTimeService()
    let weather = WeatherService()
    let clipboard = ClipboardService()
    let snippets = SnippetsStore()
    let ocr = ScreenOCRService()
    let audioBluetooth = AudioBluetoothService()
    let fileShelf = FileShelfService()
    let sounds = AmbientSoundService()
    let message = MessageStore()
    let currency = CurrencyRatesService()
    let aiChat = AIChatService()

    init() {
        if let prefs = AppStorageDirectory.load(PersistedPreferences.self, from: prefsFile) {
            let parsed = prefs.enabledToolIDs.compactMap { NotchTool(rawValue: $0) }
            if !parsed.isEmpty {
                enabledTools = parsed.contains(.home) ? parsed : [.home] + parsed
            }
            isTallMode = prefs.isTallMode
            clipboardEnabled = prefs.clipboardEnabled
            screenTimeEnabled = prefs.screenTimeEnabled
            openOnHover = prefs.openOnHover
            if let raw = prefs.themeRaw, let savedTheme = AppThemeKind(rawValue: raw) {
                theme = savedTheme
            }
        }
        NotchTheme.current = NotchTheme.palette(for: theme)

        clipboard.setEnabled(clipboardEnabled)
        screenTime.setEnabled(screenTimeEnabled)
        timers.onActivityChanged = { [weak self] in
            self?.onLayoutChanged?()
        }
        message.onActivityChanged = { [weak self] in
            self?.onLayoutChanged?()
        }
        nowPlaying.onStateChanged = { [weak self] in
            self?.onLayoutChanged?()
        }
    }

    var hasLiveNotchActivity: Bool {
        !timers.runningTimers.isEmpty || message.isActive || nowPlaying.isPlaying
    }

    func toggleToolEnabled(_ tool: NotchTool) {
        guard tool.canBeDisabled else { return }
        if let idx = enabledTools.firstIndex(of: tool) {
            enabledTools.remove(at: idx)
            if tool == .clipboard { clipboardEnabled = false }
            if tool == .screenTime { screenTimeEnabled = false }
            if tool == .sounds { sounds.stopAll() }
            if tool == .message { message.isEnabled = false }
        } else {
            let ordered = NotchTool.allCases.filter { enabledTools.contains($0) || $0 == tool }
            enabledTools = ordered
            if tool == .clipboard { clipboardEnabled = true }
            if tool == .screenTime { screenTimeEnabled = true }
        }
    }

    func openTool(_ tool: NotchTool) {
        showSettings = false
        isSearchOpen = false
        if !enabledTools.contains(tool) {
            enabledTools = NotchTool.allCases.filter { enabledTools.contains($0) || $0 == tool }
        }
        selectedTool = tool
    }

    func askAI(prompt: String) {
        openTool(.aiChat)
        aiChat.inputText = prompt
        Task { await aiChat.sendCurrentMessage() }
    }

    func runScreenOCR(sendToAI: Bool = false) {
        Task { @MainActor in
            let text = await ocr.captureAreaAndRecognize { [weak self] hidden in
                self?.onSetHiddenForCapture?(hidden)
            }
            if let text, !text.isEmpty {
                if sendToAI {
                    openTool(.aiChat)
                    let sep = aiChat.inputText.isEmpty ? "" : "\n\n"
                    aiChat.inputText += sep + text
                    onRequestFocus?()
                    showToast("OCR attached (\(text.count) chars)")
                } else {
                    showToast("OCR copied (\(text.count) chars)")
                }
            } else {
                showToast("No text found")
            }
        }
    }

    func runClipboardOCR(sendToAI: Bool = false) {
        Task { @MainActor in
            if let text = await ocr.recognizeClipboardImage(), !text.isEmpty {
                if sendToAI {
                    openTool(.aiChat)
                    let sep = aiChat.inputText.isEmpty ? "" : "\n\n"
                    aiChat.inputText += sep + text
                    onRequestFocus?()
                    showToast("OCR attached (\(text.count) chars)")
                } else {
                    showToast("OCR copied (\(text.count) chars)")
                }
            } else {
                showToast("No image text in clipboard")
            }
        }
    }

    func showToast(_ text: String) {
        toastTask?.cancel()
        toastMessage = text
        toastTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.8))
            if !Task.isCancelled {
                toastMessage = nil
            }
        }
    }

    /// Always invoked AFTER the expand spring settles so frames 1–12 remain 120fps.
    func onNotchExpanded() {
        nowPlaying.refreshIfNeeded()
        calendar.refreshIfAuthorized()
        audioBluetooth.refreshAllIfStale()
        if selectedTool == .stats {
            systemStats.startPolling()
        }
    }

    func onNotchCollapsed() {
        isSearchOpen = false
        showSettings = false
        isDragHoveringNotch = false
        systemStats.stopPolling()
    }

    func shutdown() {
        systemStats.stopPolling()
        clipboard.setEnabled(false)
        screenTime.setEnabled(false)
        sounds.stopAll()
        keepAwake.setEnabled(false)
        aiChat.cancelStreaming()
    }

    private func savePreferences() {
        let prefs = PersistedPreferences(
            enabledToolIDs: enabledTools.map(\.rawValue),
            isTallMode: isTallMode,
            clipboardEnabled: clipboardEnabled,
            screenTimeEnabled: screenTimeEnabled,
            openOnHover: openOnHover,
            themeRaw: theme.rawValue
        )
        AppStorageDirectory.save(prefs, to: prefsFile)
    }
}
