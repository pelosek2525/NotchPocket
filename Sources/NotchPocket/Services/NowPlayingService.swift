import AppKit
import Foundation
import Observation

enum MediaSourceApp: String {
    case none
    case music = "Music"
    case spotify = "Spotify"
}

@MainActor
@Observable
final class NowPlayingService {
    var title: String = "Nothing playing"
    var artist: String = "Play in Apple Music or Spotify"
    var isPlaying: Bool = false
    var duration: Double = 0
    var position: Double = 0
    var artwork: NSImage?
    var sourceApp: MediaSourceApp = .none

    var onStateChanged: (() -> Void)?
    private var isRefreshing = false
    private var lastRefreshDate: Date = .distantPast
    nonisolated(unsafe) private var observers: [NSObjectProtocol] = []

    init() {
        let dnc = DistributedNotificationCenter.default()
        observers.append(
            dnc.addObserver(forName: NSNotification.Name("com.apple.Music.playerInfo"), object: nil, queue: .main) { [weak self] note in
                Task { @MainActor in
                    self?.handleMusicNotification(note)
                }
            }
        )
        observers.append(
            dnc.addObserver(forName: NSNotification.Name("com.spotify.client.PlaybackStateChanged"), object: nil, queue: .main) { [weak self] note in
                Task { @MainActor in
                    self?.handleSpotifyNotification(note)
                }
            }
        )
    }

    func refreshIfNeeded() {
        guard !isRefreshing, Date().timeIntervalSince(lastRefreshDate) > 2.5 else { return }
        lastRefreshDate = Date()
        isRefreshing = true
        Task.detached(priority: .utility) { [weak self] in
            let snapshot = Self.queryActivePlayer()
            await MainActor.run {
                guard let self else { return }
                self.isRefreshing = false
                if let snapshot {
                    let playingChanged = self.isPlaying != snapshot.isPlaying
                    self.title = snapshot.title
                    self.artist = snapshot.artist
                    self.isPlaying = snapshot.isPlaying
                    self.duration = snapshot.duration
                    self.position = snapshot.position
                    self.sourceApp = snapshot.source
                    if playingChanged {
                        self.onStateChanged?()
                    }
                }
            }
        }
    }

    func togglePlayPause() {
        let app = activeTargetAppName()
        isPlaying.toggle()
        onStateChanged?()
        runAppleScript("tell application \"\(app)\" to playpause")
    }

    func seek(by delta: Double) {
        let app = activeTargetAppName()
        position = max(0, min(duration > 0 ? duration : position + delta, position + delta))
        if app == "Spotify" {
            runAppleScript("tell application \"Spotify\" to set player position to (player position + \(delta))")
        } else {
            runAppleScript("tell application \"Music\" to set player position to (player position + \(delta))")
        }
    }

    func seek(to seconds: Double) {
        let app = activeTargetAppName()
        let clamped = max(0, duration > 0 ? min(duration, seconds) : seconds)
        position = clamped
        if app == "Spotify" {
            runAppleScript("tell application \"Spotify\" to set player position to \(clamped)")
        } else {
            runAppleScript("tell application \"Music\" to set player position to \(clamped)")
        }
    }

    func nextTrack() {
        let app = activeTargetAppName()
        runAppleScript("tell application \"\(app)\" to next track")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            self?.lastRefreshDate = .distantPast
            self?.refreshIfNeeded()
        }
    }

    func previousTrack() {
        let app = activeTargetAppName()
        runAppleScript("tell application \"\(app)\" to previous track")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            self?.lastRefreshDate = .distantPast
            self?.refreshIfNeeded()
        }
    }

    private func handleMusicNotification(_ note: Notification) {
        let info = note.userInfo ?? [:]
        let state = (info["Player State"] as? String) ?? ""
        let wasPlaying = isPlaying
        sourceApp = .music
        if let name = info["Name"] as? String, !name.isEmpty { title = name }
        if let artistName = info["Artist"] as? String, !artistName.isEmpty { artist = artistName }
        if let totalMs = info["Total Time"] as? Double { duration = totalMs / 1000.0 }
        isPlaying = (state == "Playing")
        if wasPlaying != isPlaying {
            onStateChanged?()
        }
    }

    private func handleSpotifyNotification(_ note: Notification) {
        let info = note.userInfo ?? [:]
        let state = (info["Player State"] as? String) ?? ""
        let wasPlaying = isPlaying
        sourceApp = .spotify
        if let name = info["Name"] as? String, !name.isEmpty { title = name }
        if let artistName = info["Artist"] as? String, !artistName.isEmpty { artist = artistName }
        if let totalMs = info["Duration"] as? Double { duration = totalMs / 1000.0 }
        if let pos = info["Playback Position"] as? Double { position = pos }
        isPlaying = (state == "Playing")
        if wasPlaying != isPlaying {
            onStateChanged?()
        }
    }

    private func activeTargetAppName() -> String {
        if sourceApp == .spotify { return "Spotify" }
        if sourceApp == .music { return "Music" }
        if isAppRunning("com.spotify.client") { return "Spotify" }
        return "Music"
    }

    private func isAppRunning(_ bundleID: String) -> Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty
    }

    private func runAppleScript(_ script: String) {
        Task.detached(priority: .utility) {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            proc.arguments = ["-e", script]
            proc.standardOutput = Pipe()
            proc.standardError = Pipe()
            try? proc.run()
            proc.waitUntilExit()
        }
    }

    private struct MediaSnapshot: Sendable {
        let title: String
        let artist: String
        let isPlaying: Bool
        let duration: Double
        let position: Double
        let source: MediaSourceApp
    }

    private nonisolated static func queryActivePlayer() -> MediaSnapshot? {
        let runningSpotify = !NSRunningApplication.runningApplications(withBundleIdentifier: "com.spotify.client").isEmpty
        if runningSpotify, let snap = queryApp(name: "Spotify", source: .spotify, durationDivisor: 1000.0) {
            return snap
        }
        let runningMusic = !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Music").isEmpty
        if runningMusic, let snap = queryApp(name: "Music", source: .music, durationDivisor: 1.0) {
            return snap
        }
        return nil
    }

    private nonisolated static func queryApp(name: String, source: MediaSourceApp, durationDivisor: Double) -> MediaSnapshot? {
        let script = """
        tell application "\(name)"
            if player state is stopped then return ""
            set s to (player state is playing)
            set t to name of current track
            set a to artist of current track
            set d to duration of current track
            set p to player position
            return (s as string) & "||" & t & "||" & a & "||" & (d as string) & "||" & (p as string)
        end tell
        """
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        proc.arguments = ["-e", script]
        let out = Pipe()
        proc.standardOutput = out
        proc.standardError = Pipe()
        do {
            try proc.run()
            proc.waitUntilExit()
            guard proc.terminationStatus == 0 else { return nil }
            let raw = String(data: out.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let parts = raw.components(separatedBy: "||")
            guard parts.count == 5 else { return nil }
            let dur = (Double(parts[3].replacingOccurrences(of: ",", with: ".")) ?? 0) / durationDivisor
            let pos = Double(parts[4].replacingOccurrences(of: ",", with: ".")) ?? 0
            return MediaSnapshot(
                title: parts[1],
                artist: parts[2],
                isPlaying: parts[0] == "true",
                duration: max(0, dur),
                position: max(0, pos),
                source: source
            )
        } catch {
            return nil
        }
    }

    deinit {
        let dnc = DistributedNotificationCenter.default()
        for obs in observers {
            dnc.removeObserver(obs)
        }
    }
}
