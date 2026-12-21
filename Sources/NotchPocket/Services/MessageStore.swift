import Foundation
import Observation

private struct PersistedLEDMessage: Codable {
    var text: String
    var colorHex: String
    var speed: Double
}

@MainActor
@Observable
final class MessageStore {
    private let filename = "led_message.json"
    var text: String = "On a call 📞" { didSet { persist() } }
    var colorHex: String = "#FF9F0A" { didSet { persist() } }
    var speed: Double = 1.0 { didSet { persist() } }
    var isEnabled: Bool = false {
        didSet { onActivityChanged?() }
    }
    var onActivityChanged: (() -> Void)?

    let presets = [
        "On a call 📞",
        "Back in 5",
        "Deep focus 🎯",
        "Recording 🎙️",
        "Lunch break ☕️"
    ]

    let colors = ["#FF9F0A", "#30D158", "#64D2FF", "#FF375F", "#BF5AF2", "#FFFFFF"]

    init() {
        if let saved = AppStorageDirectory.load(PersistedLEDMessage.self, from: filename) {
            text = saved.text
            colorHex = saved.colorHex
            speed = saved.speed
        }
    }

    var isActive: Bool {
        isEnabled && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func persist() {
        AppStorageDirectory.save(PersistedLEDMessage(text: text, colorHex: colorHex, speed: speed), to: filename)
    }
}
