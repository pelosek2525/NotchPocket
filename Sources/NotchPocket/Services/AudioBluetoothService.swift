import CoreAudio
import Foundation
import IOKit
import Observation

struct AudioOutputDevice: Identifiable, Equatable {
    let id: AudioDeviceID
    let name: String
    let isDefault: Bool
    let isBluetooth: Bool
}

struct BluetoothBatteryDevice: Identifiable, Equatable {
    let id: String
    let name: String
    let percent: Int?
    let detailText: String
    let symbolName: String
}

@MainActor
@Observable
final class AudioBluetoothService {
    var outputDevices: [AudioOutputDevice] = []
    var bluetoothDevices: [BluetoothBatteryDevice] = []
    private var lastBluetoothFetch: Date = .distantPast
    private var isFetchingBT = false

    var currentOutput: AudioOutputDevice? {
        outputDevices.first(where: \.isDefault) ?? outputDevices.first
    }

    func refreshAudioOutputs() {
        let defaultID = Self.getDefaultOutputDeviceID()
        let deviceIDs = Self.getAllDeviceIDs()
        var results: [AudioOutputDevice] = []
        for id in deviceIDs {
            guard Self.hasOutputStreams(deviceID: id) else { continue }
            guard let name = Self.getDeviceName(deviceID: id), !name.isEmpty else { continue }
            let lower = name.lowercased()
            let isBT = lower.contains("airpods") || lower.contains("beats") || lower.contains("bluetooth") || lower.contains("bose") || lower.contains("sony") || lower.contains("jbl") || lower.contains("headphone")
            results.append(AudioOutputDevice(id: id, name: name, isDefault: id == defaultID, isBluetooth: isBT))
        }
        outputDevices = results
    }

    func selectOutputDevice(_ deviceID: AudioDeviceID) {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var mutableID = deviceID
        let size = UInt32(MemoryLayout<AudioDeviceID>.size)
        AudioObjectSetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            size,
            &mutableID
        )
        refreshAudioOutputs()
    }

    func refreshAllIfStale() {
        refreshAudioOutputs()
        if !bluetoothDevices.isEmpty && Date().timeIntervalSince(lastBluetoothFetch) < 60 { return }
        guard !isFetchingBT else { return }
        isFetchingBT = true
        Task.detached(priority: .utility) { [weak self] in
            let hidDevices = Self.readIOKitHIDBatteries()
            let btDevices = Self.readSystemProfilerBluetooth()
            var merged: [BluetoothBatteryDevice] = []
            var seen = Set<String>()
            for dev in btDevices + hidDevices {
                if seen.insert(dev.name.lowercased()).inserted {
                    merged.append(dev)
                }
            }
            await MainActor.run {
                guard let self else { return }
                self.bluetoothDevices = merged
                self.lastBluetoothFetch = Date()
                self.isFetchingBT = false
            }
        }
    }

    // MARK: - CoreAudio Helpers
    private static func getDefaultOutputDeviceID() -> AudioDeviceID {
        var deviceID = AudioDeviceID(kAudioObjectUnknown)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &size,
            &deviceID
        )
        return deviceID
    }

    private static func getAllDeviceIDs() -> [AudioDeviceID] {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var dataSize: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &dataSize
        ) == noErr, dataSize > 0 else {
            return []
        }
        let count = Int(dataSize) / MemoryLayout<AudioDeviceID>.size
        var ids = Array<AudioDeviceID>(repeating: 0, count: count)
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &dataSize,
            &ids
        )
        return status == noErr ? ids : []
    }

    private static func hasOutputStreams(deviceID: AudioDeviceID) -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamConfiguration,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(deviceID, &address, 0, nil, &size) == noErr, size > 0 else {
            return false
        }
        let rawPtr = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { rawPtr.deallocate() }
        guard AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, rawPtr) == noErr else {
            return false
        }
        let bufferList = UnsafeMutableAudioBufferListPointer(rawPtr.assumingMemoryBound(to: AudioBufferList.self))
        return bufferList.reduce(0) { $0 + Int($1.mNumberChannels) } > 0
    }

    private static func getDeviceName(deviceID: AudioDeviceID) -> String? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioObjectPropertyName,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var unmanagedName: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &unmanagedName)
        guard status == noErr else { return nil }
        return unmanagedName?.takeRetainedValue() as String?
    }

    // MARK: - Bluetooth Battery Helpers
    private nonisolated static func readIOKitHIDBatteries() -> [BluetoothBatteryDevice] {
        var results: [BluetoothBatteryDevice] = []
        var iterator: io_iterator_t = 0
        let matching = IOServiceMatching("AppleDeviceManagementHIDEventService")
        guard IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator) == KERN_SUCCESS else {
            return []
        }
        defer { IOObjectRelease(iterator) }

        while case let entry = IOIteratorNext(iterator), entry != 0 {
            defer { IOObjectRelease(entry) }
            var propsRef: Unmanaged<CFMutableDictionary>?
            guard IORegistryEntryCreateCFProperties(entry, &propsRef, kCFAllocatorDefault, 0) == KERN_SUCCESS,
                  let dict = propsRef?.takeRetainedValue() as? [String: Any],
                  let name = dict["Product"] as? String,
                  let percent = dict["BatteryPercent"] as? Int else {
                continue
            }
            let lower = name.lowercased()
            let symbol = lower.contains("mouse") ? "computermouse.fill"
                : lower.contains("trackpad") ? "rectangle.and.hand.point.up.left.filled"
                : lower.contains("keyboard") ? "keyboard.fill"
                : "dot.radiowaves.left.and.right"
            results.append(BluetoothBatteryDevice(
                id: "hid-\(name)",
                name: name,
                percent: max(0, min(100, percent)),
                detailText: "\(percent)%",
                symbolName: symbol
            ))
        }
        return results
    }

    private nonisolated static func readSystemProfilerBluetooth() -> [BluetoothBatteryDevice] {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
        proc.arguments = ["SPBluetoothDataType", "-json"]
        let out = Pipe()
        proc.standardOutput = out
        proc.standardError = Pipe()
        do {
            try proc.run()
            proc.waitUntilExit()
            guard proc.terminationStatus == 0 else { return [] }
            let data = out.fileHandleForReading.readDataToEndOfFile()
            guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let btArray = root["SPBluetoothDataType"] as? [[String: Any]] else {
                return []
            }
            var found: [BluetoothBatteryDevice] = []
            for section in btArray {
                let connected = section["device_connected"] as? [[String: Any]] ?? []
                for entry in connected {
                    for (deviceName, value) in entry {
                        guard let info = value as? [String: Any] else { continue }
                        let mainStr = info["device_batteryLevelMain"] as? String
                        let leftStr = info["device_batteryLevelLeft"] as? String
                        let rightStr = info["device_batteryLevelRight"] as? String
                        let caseStr = info["device_batteryLevelCase"] as? String

                        let mainPct = parsePercent(mainStr)
                        let leftPct = parsePercent(leftStr)
                        let rightPct = parsePercent(rightStr)
                        let casePct = parsePercent(caseStr)

                        let primaryPct = mainPct ?? min(leftPct ?? 100, rightPct ?? 100)
                        guard mainPct != nil || leftPct != nil || rightPct != nil || casePct != nil else {
                            continue
                        }

                        var parts: [String] = []
                        if let l = leftPct { parts.append("L \(l)%") }
                        if let r = rightPct { parts.append("R \(r)%") }
                        if let c = casePct { parts.append("Case \(c)%") }
                        if parts.isEmpty, let m = mainPct { parts.append("\(m)%") }

                        let lower = deviceName.lowercased()
                        let symbol = lower.contains("airpods") ? "airpodspro"
                            : lower.contains("mouse") ? "computermouse.fill"
                            : lower.contains("keyboard") ? "keyboard.fill"
                            : lower.contains("trackpad") ? "rectangle.and.hand.point.up.left.filled"
                            : "headphones"
                        found.append(BluetoothBatteryDevice(
                            id: "bt-\(deviceName)",
                            name: deviceName,
                            percent: primaryPct <= 100 ? primaryPct : nil,
                            detailText: parts.joined(separator: " · "),
                            symbolName: symbol
                        ))
                    }
                }
            }
            return found
        } catch {
            return []
        }
    }

    private nonisolated static func parsePercent(_ raw: String?) -> Int? {
        guard let raw else { return nil }
        let digits = raw.filter(\.isNumber)
        return Int(digits)
    }
}
