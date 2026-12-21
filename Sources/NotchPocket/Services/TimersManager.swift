import AppKit
import Foundation
import Observation
import NotchPocketCore

@MainActor
@Observable
final class TimersManager {
    var timers: [CountdownTimer] = []
    private var ticker: Timer?
    var onActivityChanged: (() -> Void)?

    var runningTimers: [CountdownTimer] {
        timers.filter { $0.isRunning && !$0.isFinished }
    }

    func startPreset(_ preset: TimerPreset) {
        startTimer(label: preset.label, seconds: preset.seconds, colorHex: preset.colorHex)
    }

    func startTimer(label: String, seconds: Int, colorHex: String = "#FF9F0A", linkedTaskId: UUID? = nil) {
        let timer = CountdownTimer(
            label: label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Focus" : label,
            totalSeconds: max(10, seconds),
            isRunning: true,
            colorHex: colorHex,
            linkedTaskId: linkedTaskId
        )
        timers.insert(timer, at: 0)
        syncTicker()
        onActivityChanged?()
    }

    func togglePause(_ id: UUID) {
        guard let idx = timers.firstIndex(where: { $0.id == id }) else { return }
        if timers[idx].isFinished {
            timers[idx].remainingSeconds = timers[idx].totalSeconds
            timers[idx].isRunning = true
        } else {
            timers[idx].isRunning.toggle()
        }
        syncTicker()
        onActivityChanged?()
    }

    func reset(_ id: UUID) {
        guard let idx = timers.firstIndex(where: { $0.id == id }) else { return }
        timers[idx].remainingSeconds = timers[idx].totalSeconds
        timers[idx].isRunning = false
        syncTicker()
        onActivityChanged?()
    }

    func remove(_ id: UUID) {
        timers.removeAll { $0.id == id }
        syncTicker()
        onActivityChanged?()
    }

    private func syncTicker() {
        let hasRunning = timers.contains { $0.isRunning && !$0.isFinished }
        if hasRunning && ticker == nil {
            ticker = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    self?.tick()
                }
            }
        } else if !hasRunning, let ticker {
            ticker.invalidate()
            self.ticker = nil
        }
    }

    private func tick() {
        var activityChanged = false
        for i in timers.indices where timers[i].isRunning && !timers[i].isFinished {
            timers[i].remainingSeconds -= 1
            if timers[i].remainingSeconds <= 0 {
                timers[i].remainingSeconds = 0
                timers[i].isRunning = false
                activityChanged = true
                NSSound(named: "Glass")?.play()
            }
        }
        syncTicker()
        if activityChanged {
            onActivityChanged?()
        }
    }
}
