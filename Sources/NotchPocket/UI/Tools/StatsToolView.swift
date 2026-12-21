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
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color(hex: "#30D158"))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color(hex: "#30D158").opacity(0.14)))
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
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
                NotchCard(padding: 11) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("NETWORK")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(NotchTheme.tertiaryText)
                        HStack {
                            Label(SystemStatsService.formatRate(stats.netDownBytesPerSec), systemImage: "arrow.down")
                                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                .foregroundStyle(Color(hex: "#30D158"))
                        }
                        HStack {
                            Label(SystemStatsService.formatRate(stats.netUpBytesPerSec), systemImage: "arrow.up")
                                .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                                .foregroundStyle(Color(hex: "#64D2FF"))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            if stats.battery.present {
                NotchCard(padding: 11) {
                    HStack {
                        Image(systemName: stats.battery.isCharging ? "battery.100percent.bolt" : "battery.75percent")
                            .font(.system(size: 18))
                            .foregroundStyle(stats.battery.percent <= 20 ? Color(hex: "#FF453A") : Color(hex: "#30D158"))
                        VStack(alignment: .leading, spacing: 1) {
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
        .padding(.horizontal, 14)
        .onAppear {
            appState.systemStats.startPolling()
        }
        .onDisappear {
            appState.systemStats.stopPolling()
        }
    }

    private func statCard(title: String, value: String, subtitle: String, ratio: Double, color: String) -> some View {
        NotchCard(padding: 11) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(NotchTheme.tertiaryText)
                Text(value)
                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                ProgressView(value: min(1, max(0, ratio)))
                    .tint(Color(hex: color))
                Text(subtitle)
                    .font(.system(size: 9.5))
                    .foregroundStyle(NotchTheme.tertiaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
