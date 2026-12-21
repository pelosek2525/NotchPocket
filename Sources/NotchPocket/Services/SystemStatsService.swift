import Darwin
import Foundation
import IOKit
import Observation

struct BatteryStats {
    var percent: Int = 100
    var isCharging: Bool = false
    var cycleCount: Int = 0
    var healthPercent: Int = 100
    var present: Bool = false
}

@MainActor
@Observable
final class SystemStatsService {
    var cpuPercent: Double = 0
    var memoryUsedGB: Double = 0
    var memoryTotalGB: Double = Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824.0
    var diskUsedGB: Double = 0
    var diskTotalGB: Double = 0
    var netDownBytesPerSec: Double = 0
    var netUpBytesPerSec: Double = 0
    var battery = BatteryStats()
    var appFootprintMB: Double = 0

    private var timer: Timer?
    private var prevCPU: (user: UInt64, sys: UInt64, idle: UInt64, nice: UInt64)?
    private var prevNet: (rx: UInt64, tx: UInt64, time: TimeInterval)?

    func startPolling() {
        sample()
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.sample()
            }
        }
    }

    func stopPolling() {
        timer?.invalidate()
        timer = nil
    }

    func sample() {
        cpuPercent = readCPUPercent()
        memoryUsedGB = readMemoryUsedGB()
        let disk = readDiskUsage()
        diskUsedGB = disk.used
        diskTotalGB = disk.total
        let net = readNetworkRates()
        netDownBytesPerSec = net.down
        netUpBytesPerSec = net.up
        battery = readBattery()
        appFootprintMB = MemoryMonitor.currentFootprintMB()
    }

    private func readCPUPercent() -> Double {
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size)
        var info = host_cpu_load_info_data_t()
        let result = withUnsafeMutablePointer(to: &info) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, intPtr, &count)
            }
        }
        guard result == KERN_SUCCESS else { return cpuPercent }
        let user = UInt64(info.cpu_ticks.0)
        let sys = UInt64(info.cpu_ticks.1)
        let idle = UInt64(info.cpu_ticks.2)
        let nice = UInt64(info.cpu_ticks.3)

        defer { prevCPU = (user, sys, idle, nice) }
        guard let prev = prevCPU else { return 0 }
        let du = user >= prev.user ? user - prev.user : 0
        let ds = sys >= prev.sys ? sys - prev.sys : 0
        let di = idle >= prev.idle ? idle - prev.idle : 0
        let dn = nice >= prev.nice ? nice - prev.nice : 0
        let total = Double(du + ds + di + dn)
        guard total > 0 else { return 0 }
        return min(100, max(0, Double(du + ds + dn) / total * 100.0))
    }

    private func readMemoryUsedGB() -> Double {
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        var vm = vm_statistics64_data_t()
        let result = withUnsafeMutablePointer(to: &vm) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, intPtr, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }
        let pageSize = Double(vm_kernel_page_size)
        let active = Double(vm.active_count) * pageSize
        let wired = Double(vm.wire_count) * pageSize
        let compressed = Double(vm.compressor_page_count) * pageSize
        return (active + wired + compressed) / 1_073_741_824.0
    }

    private func readDiskUsage() -> (used: Double, total: Double) {
        let url = URL(fileURLWithPath: "/")
        let keys: Set<URLResourceKey> = [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey]
        guard let vals = try? url.resourceValues(forKeys: keys),
              let total = vals.volumeTotalCapacity,
              let avail = vals.volumeAvailableCapacityForImportantUsage else {
            return (0, 0)
        }
        let totalGB = Double(total) / 1_000_000_000.0
        let usedGB = max(0, Double(total - Int(avail)) / 1_000_000_000.0)
        return (usedGB, totalGB)
    }

    private func readNetworkRates() -> (down: Double, up: Double) {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return (0, 0) }
        defer { freeifaddrs(ifaddr) }

        var rx: UInt64 = 0
        var tx: UInt64 = 0
        var cursor: UnsafeMutablePointer<ifaddrs>? = first
        while let current = cursor {
            let iface = current.pointee
            let name = String(cString: iface.ifa_name)
            if name.hasPrefix("en"), let data = iface.ifa_data {
                let netData = data.assumingMemoryBound(to: if_data.self).pointee
                rx += UInt64(netData.ifi_ibytes)
                tx += UInt64(netData.ifi_obytes)
            }
            cursor = iface.ifa_next
        }

        let now = Date().timeIntervalSince1970
        defer { prevNet = (rx, tx, now) }
        guard let prev = prevNet, now > prev.time else { return (0, 0) }
        let dt = now - prev.time
        let drx = rx >= prev.rx ? Double(rx - prev.rx) : 0
        let dtx = tx >= prev.tx ? Double(tx - prev.tx) : 0
        return (drx / dt, dtx / dt)
    }

    private func readBattery() -> BatteryStats {
        let matching = IOServiceMatching("AppleSmartBattery")
        let service = IOServiceGetMatchingService(kIOMainPortDefault, matching)
        guard service != 0 else { return BatteryStats() }
        defer { IOObjectRelease(service) }

        var properties: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &properties, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let dict = properties?.takeRetainedValue() as? [String: Any] else {
            return BatteryStats()
        }

        var stats = BatteryStats()
        stats.present = true
        let current = dict["CurrentCapacity"] as? Int ?? 0
        let maxCap = dict["MaxCapacity"] as? Int ?? 100
        let rawMax = dict["AppleRawMaxCapacity"] as? Int ?? maxCap
        let design = dict["DesignCapacity"] as? Int ?? rawMax
        stats.percent = maxCap > 0 ? min(100, max(0, current * 100 / max(1, maxCap))) : 0
        stats.isCharging = (dict["IsCharging"] as? Bool) ?? false
        stats.cycleCount = (dict["CycleCount"] as? Int) ?? 0
        stats.healthPercent = design > 0 ? min(100, max(0, rawMax * 100 / design)) : 100
        return stats
    }

    static func formatRate(_ bytesPerSec: Double) -> String {
        if bytesPerSec >= 1_048_576 {
            return String(format: "%.1f MB/s", bytesPerSec / 1_048_576)
        }
        return String(format: "%.0f KB/s", max(0, bytesPerSec / 1024))
    }
}
