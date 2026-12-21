import AppKit
import Foundation
import Observation

struct ScreenTimeDayRecord: Codable {
    var dayKey: String
    var appSeconds: [String: TimeInterval]
    var switchCount: Int
    var longestFocusSeconds: TimeInterval
}

struct AppUsageSummary: Identifiable {
    var id: String { appName }
    let appName: String
    let category: String
    let seconds: TimeInterval
}

@MainActor
@Observable
final class ScreenTimeService {
    private let filename = "screentime.json"
    private var records: [String: ScreenTimeDayRecord] = [:]
    private var activeAppName: String?
    private var activeStart: Date = Date()
    private var isEnabled = true
    private var workspaceObservers: [NSObjectProtocol] = []

    var showingWeek = false

    init() {
        if let loaded = AppStorageDirectory.load([String: ScreenTimeDayRecord].self, from: filename) {
            records = loaded
        }
    }

    func setEnabled(_ enabled: Bool) {
        if enabled == isEnabled && !workspaceObservers.isEmpty == enabled {
            return
        }
        flushActiveSession()
        isEnabled = enabled
        removeObservers()

        if enabled {
            activeAppName = NSWorkspace.shared.frontmostApplication?.localizedName
            activeStart = Date()
            let nc = NSWorkspace.shared.notificationCenter
            workspaceObservers.append(
                nc.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
                    let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
                    let name = app?.localizedName
                    Task { @MainActor in
                        self?.handleAppSwitch(to: name)
                    }
                }
            )
            workspaceObservers.append(
                nc.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
                    Task { @MainActor in
                        self?.flushActiveSession()
                        self?.activeAppName = nil
                    }
                }
            )
            workspaceObservers.append(
                nc.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
                    Task { @MainActor in
                        self?.activeAppName = NSWorkspace.shared.frontmostApplication?.localizedName
                        self?.activeStart = Date()
                    }
                }
            )
        } else {
            activeAppName = nil
        }
    }

    func summaries(week: Bool) -> (apps: [AppUsageSummary], totalSeconds: TimeInterval, switches: Int, longestFocus: TimeInterval) {
        flushActiveSession()
        let keys = week ? recentDayKeys(count: 7) : [todayKey()]
        var agg: [String: TimeInterval] = [:]
        var switches = 0
        var longest: TimeInterval = 0

        for key in keys {
            guard let rec = records[key] else { continue }
            for (app, secs) in rec.appSeconds {
                agg[app, default: 0] += secs
            }
            switches += rec.switchCount
            longest = max(longest, rec.longestFocusSeconds)
        }

        let sorted = agg
            .map { AppUsageSummary(appName: $0.key, category: Self.category(for: $0.key), seconds: $0.value) }
            .sorted { $0.seconds > $1.seconds }
        let total = sorted.reduce(0) { $0 + $1.seconds }
        return (Array(sorted.prefix(10)), total, switches, longest)
    }

    private func handleAppSwitch(to newAppName: String?) {
        flushActiveSession()
        let key = todayKey()
        var rec = records[key] ?? ScreenTimeDayRecord(dayKey: key, appSeconds: [:], switchCount: 0, longestFocusSeconds: 0)
        if let newAppName, newAppName != activeAppName {
            rec.switchCount += 1
        }
        records[key] = rec
        activeAppName = newAppName
        activeStart = Date()
        trimOldRecords()
        AppStorageDirectory.save(records, to: filename)
    }

    private func flushActiveSession() {
        guard isEnabled, let app = activeAppName, !app.isEmpty else { return }
        let elapsed = Date().timeIntervalSince(activeStart)
        guard elapsed >= 1.0, elapsed < 12 * 3600 else {
            activeStart = Date()
            return
        }
        let key = todayKey()
        var rec = records[key] ?? ScreenTimeDayRecord(dayKey: key, appSeconds: [:], switchCount: 0, longestFocusSeconds: 0)
        rec.appSeconds[app, default: 0] += elapsed
        rec.longestFocusSeconds = max(rec.longestFocusSeconds, elapsed)
        records[key] = rec
        activeStart = Date()
    }

    private func trimOldRecords() {
        let keep = Set(recentDayKeys(count: 14))
        records = records.filter { keep.contains($0.key) }
    }

    private func todayKey() -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: Date())
    }

    private func recentDayKeys(count: Int) -> [String] {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        return (0..<count).compactMap { offset in
            guard let date = Calendar.current.date(byAdding: .day, value: -offset, to: Date()) else { return nil }
            return fmt.string(from: date)
        }
    }

    private func removeObservers() {
        let nc = NSWorkspace.shared.notificationCenter
        for obs in workspaceObservers {
            nc.removeObserver(obs)
        }
        workspaceObservers.removeAll()
    }

    static func category(for appName: String) -> String {
        let lower = appName.lowercased()
        if ["xcode", "code", "cursor", "terminal", "iterm", "warp", "sublime", "github"].contains(where: { lower.contains($0) }) {
            return "Coding"
        }
        if ["safari", "chrome", "arc", "firefox", "brave", "edge"].contains(where: { lower.contains($0) }) {
            return "Browsing"
        }
        if ["slack", "discord", "messages", "mail", "zoom", "teams", "telegram", "whatsapp"].contains(where: { lower.contains($0) }) {
            return "Chat"
        }
        if ["music", "spotify", "youtube", "vlc", "quicktime", "tv"].contains(where: { lower.contains($0) }) {
            return "Media"
        }
        if ["figma", "sketch", "photoshop", "illustrator", "preview"].contains(where: { lower.contains($0) }) {
            return "Design"
        }
        return "Other"
    }

    static func formatDuration(_ seconds: TimeInterval) -> String {
        let mins = Int(seconds) / 60
        let h = mins / 60
        let m = mins % 60
        if h > 0 { return "\(h)h \(m)m" }
        if m > 0 { return "\(m)m" }
        return "\(Int(seconds))s"
    }
}
