import SwiftUI

struct StatsToolView: View {
    @Bindable var appState: AppState
    @Environment(\.notchPalette) private var palette

    var body: some View {
        let stats = appState.systemStats
        let ab = appState.audioBluetooth
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Text("System Stats & Devices")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                    Spacer()
                    Text(String(format: "RAM %.1f MB", stats.appFootprintMB))
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Color(hex: "#30D158"))
                        .contentTransition(.numericText())
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color(hex: "#30D158").opacity(0.15)))
                }

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    statCard(title: "CPU LOAD", value: String(format: "%.0f%%", stats.cpuPercent), subtitle: "Live (polls when open)", ratio: stats.cpuPercent / 100.0, color: palette.accent)
                    statCard(title: "MEMORY", value: String(format: "%.1f / %.0f GB", stats.memoryUsedGB, stats.memoryTotalGB), subtitle: String(format: "%.0f%% active + wired", stats.memoryTotalGB > 0 ? (stats.memoryUsedGB / stats.memoryTotalGB * 100) : 0), ratio: stats.memoryTotalGB > 0 ? stats.memoryUsedGB / stats.memoryTotalGB : 0, color: Color(hex: "#BF5AF2"))
                    statCard(title: "DISK", value: String(format: "%.0f / %.0f GB", stats.diskUsedGB, stats.diskTotalGB), subtitle: "Main volume", ratio: stats.diskTotalGB > 0 ? stats.diskUsedGB / stats.diskTotalGB : 0, color: Color(hex: "#FF9F0A"))
                    CraftedSurface(padding: 11, cornerRadius: 13) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("NETWORK")
                                .font(.system(size: 8.5, weight: .bold))
                                .tracking(0.5)
                                .foregroundStyle(NotchTheme.tertiaryText)
                            Label(SystemStatsService.formatRate(stats.netDownBytesPerSec), systemImage: "arrow.down")
                                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                .foregroundStyle(Color(hex: "#30D158"))
                            Label(SystemStatsService.formatRate(stats.netUpBytesPerSec), systemImage: "arrow.up")
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundStyle(palette.accent)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                if stats.battery.present {
                    CraftedSurface(padding: 10, cornerRadius: 13) {
                        HStack(spacing: 10) {
                            Image(systemName: stats.battery.isCharging ? "battery.100percent.bolt" : "battery.75percent")
                                .font(.system(size: 18))
                                .foregroundStyle(stats.battery.percent <= 20 ? Color(hex: "#FF5C5C") : Color(hex: "#30D158"))
                            VStack(alignment: .leading, spacing: 1) {
                                Text("MacBook Battery · \(stats.battery.percent)% \(stats.battery.isCharging ? "(Charging)" : "")")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.white)
                                Text("Health \(stats.battery.healthPercent)% · \(stats.battery.cycleCount) cycles")
                                    .font(.system(size: 10))
                                    .foregroundStyle(NotchTheme.secondaryText)
                            }
                            Spacer()
                        }
                    }
                }

                // Audio Outputs & Bluetooth/AirPods Batteries
                CraftedSurface(padding: 10, cornerRadius: 13) {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack {
                            Text("AUDIO OUTPUT & BLUETOOTH")
                                .font(.system(size: 8.5, weight: .bold))
                                .tracking(0.5)
                                .foregroundStyle(NotchTheme.tertiaryText)
                            Spacer()
                            Button {
                                ab.refreshAllIfStale()
                            } label: {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 9.5))
                                    .foregroundStyle(NotchTheme.tertiaryText)
                            }
                            .buttonStyle(.plain)
                        }

                        if !ab.outputDevices.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(ab.outputDevices) { dev in
                                        Button {
                                            ab.selectOutputDevice(dev.id)
                                            appState.showToast("Output: \(dev.name)")
                                        } label: {
                                            HStack(spacing: 5) {
                                                Image(systemName: dev.isBluetooth ? "airpodspro" : "speaker.wave.2")
                                                    .symbolRenderingMode(.hierarchical)
                                                    .font(.system(size: 10.5))
                                                Text(dev.name)
                                                    .font(.system(size: 10.5, weight: dev.isDefault ? .semibold : .medium))
                                                    .lineLimit(1)
                                            }
                                            .foregroundStyle(dev.isDefault ? .white : NotchTheme.secondaryText)
                                            .padding(.horizontal, 9)
                                            .padding(.vertical, 5)
                                            .background(Capsule().fill(dev.isDefault ? palette.accent.opacity(0.35) : Color.white.opacity(0.06)))
                                            .overlay(Capsule().strokeBorder(dev.isDefault ? palette.accent.opacity(0.6) : Color.clear, lineWidth: 0.6))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        if !ab.bluetoothDevices.isEmpty {
                            Rectangle().fill(Color.white.opacity(0.07)).frame(height: 0.5)
                            ForEach(ab.bluetoothDevices) { dev in
                                HStack(spacing: 8) {
                                    Image(systemName: dev.symbolName)
                                        .symbolRenderingMode(.hierarchical)
                                        .font(.system(size: 12))
                                        .foregroundStyle(palette.accent)
                                        .frame(width: 18)
                                    Text(dev.name)
                                        .font(.system(size: 11.5, weight: .medium))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    Spacer()
                                    Text(dev.detailText)
                                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(dev.percent ?? 100 <= 20 ? Color(hex: "#FF5C5C") : Color(hex: "#30D158"))
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 15)
            .padding(.bottom, 4)
        }
        .onAppear {
            appState.systemStats.startPolling()
            appState.audioBluetooth.refreshAllIfStale()
        }
        .onDisappear {
            appState.systemStats.stopPolling()
        }
    }

    private func statCard(title: String, value: String, subtitle: String, ratio: Double, color: Color) -> some View {
        CraftedSurface(padding: 11, cornerRadius: 13) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(0.5)
                    .foregroundStyle(NotchTheme.tertiaryText)
                Text(value)
                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.10))
                        Capsule().fill(color)
                            .frame(width: max(4, geo.size.width * min(1, max(0, ratio))))
                    }
                }
                .frame(height: 5)
                Text(subtitle)
                    .font(.system(size: 9))
                    .foregroundStyle(NotchTheme.tertiaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
