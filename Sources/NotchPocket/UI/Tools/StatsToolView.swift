import SwiftUI

struct StatsToolView: View {
    @Bindable var appState: AppState

    var body: some View {
        let stats = appState.systemStats
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("System Stats")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Text(String(format: "NotchPocket RAM: %.1f MB", stats.appFootprintMB))
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color(hex: "#30D158"))
                    .contentTransition(.numericText())
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3.5)
                    .background(Capsule().fill(Color(hex: "#30D158").opacity(0.14)))
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 9), GridItem(.flexible(), spacing: 9)], spacing: 9) {
                statCard(
                    title: "CPU LOAD",
                    value: String(format: "%.0f%%", stats.cpuPercent),
                    subtitle: "Live (polls only when open)",
                    ratio: stats.cpuPercent / 100.0,
                    color: "#64D2FF"
                )
                statCard(
                    title: "MEMORY",
                    value: String(format: "%.1f / %.0f GB", stats.memoryUsedGB, stats.memoryTotalGB),
                    subtitle: String(format: "%.0f%% active + wired", stats.memoryTotalGB > 0 ? (stats.memoryUsedGB / stats.memoryTotalGB * 100) : 0),
                    ratio: stats.memoryTotalGB > 0 ? stats.memoryUsedGB / stats.memoryTotalGB : 0,
                    color: "#BF5AF2"
                )
                statCard(
                    title: "DISK",
                    value: String(format: "%.0f / %.0f GB", stats.diskUsedGB, stats.diskTotalGB),
                    subtitle: "Main volume",
                    ratio: stats.diskTotalGB > 0 ? stats.diskUsedGB / stats.diskTotalGB : 0,
                    color: "#FF9F0A"
                )
                CraftedSurface(padding: 12, cornerRadius: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("NETWORK")
                            .font(.system(size: 8.5, weight: .bold))
                            .tracking(0.5)
                            .foregroundStyle(NotchTheme.tertiaryText)
                        Label(SystemStatsService.formatRate(stats.netDownBytesPerSec), systemImage: "arrow.down")
                            .font(.system(size: 13.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Color(hex: "#30D158"))
                            .contentTransition(.numericText())
                        Label(SystemStatsService.formatRate(stats.netUpBytesPerSec), systemImage: "arrow.up")
                            .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(Color(hex: "#64D2FF"))
                            .contentTransition(.numericText())
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            if stats.battery.present {
                CraftedSurface(padding: 12, cornerRadius: 14) {
                    HStack(spacing: 11) {
                        Image(systemName: stats.battery.isCharging ? "battery.100percent.bolt" : "battery.75percent")
                            .font(.system(size: 20))
                            .foregroundStyle(stats.battery.percent <= 20 ? Color(hex: "#FF453A") : Color(hex: "#30D158"))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Battery · \(stats.battery.percent)% \(stats.battery.isCharging ? "(Charging)" : "")")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("Health \(stats.battery.healthPercent)% · \(stats.battery.cycleCount) cycles")
                                .font(.system(size: 10.5))
                                .foregroundStyle(NotchTheme.secondaryText)
                        }
                        Spacer()
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 15)
        .onAppear {
            appState.systemStats.startPolling()
        }
        .onDisappear {
            appState.systemStats.stopPolling()
        }
    }

    private func statCard(title: String, value: String, subtitle: String, ratio: Double, color: String) -> some View {
        CraftedSurface(padding: 12, cornerRadius: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(0.5)
                    .foregroundStyle(NotchTheme.tertiaryText)
                Text(value)
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.10))
                        Capsule().fill(Color(hex: color))
                            .frame(width: max(4, geo.size.width * min(1, max(0, ratio))))
                    }
                }
                .frame(height: 5)
                Text(subtitle)
                    .font(.system(size: 9.5))
                    .foregroundStyle(NotchTheme.tertiaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
