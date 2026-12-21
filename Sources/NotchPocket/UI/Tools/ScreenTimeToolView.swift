import SwiftUI

struct ScreenTimeToolView: View {
    @Bindable var appState: AppState

    var body: some View {
        @Bindable var screenTime = appState.screenTime
        let data = screenTime.summaries(week: screenTime.showingWeek)
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("Screen Time")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Picker("", selection: $screenTime.showingWeek) {
                    Text("Today").tag(false)
                    Text("7 Days").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(width: 140)
            }

            HStack(spacing: 8) {
                summaryChip("Total", ScreenTimeService.formatDuration(data.totalSeconds), "#64D2FF")
                summaryChip("App Switches", "\(data.switches)", "#FF9F0A")
                summaryChip("Longest Focus", ScreenTimeService.formatDuration(data.longestFocus), "#30D158")
            }

            if data.apps.isEmpty {
                NotchCard {
                    Text("Switch between apps to build your local Screen Time summary. Zero polling timers used.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(NotchTheme.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 5) {
                        let maxSec = max(1, data.apps.first?.seconds ?? 1)
                        ForEach(data.apps) { app in
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(app.appName)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(.white)
                                        Text(app.category)
                                            .font(.system(size: 9.5))
                                            .foregroundStyle(NotchTheme.tertiaryText)
                                        Spacer()
                                        Text(ScreenTimeService.formatDuration(app.seconds))
                                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(NotchTheme.secondaryText)
                                    }
                                    ProgressView(value: app.seconds / maxSec)
                                        .tint(Color(hex: "#64D2FF"))
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(NotchTheme.cardBackground))
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 14)
    }

    private func summaryChip(_ title: String, _ value: String, _ color: String) -> some View {
        NotchCard(padding: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 9.5))
                    .foregroundStyle(NotchTheme.tertiaryText)
                Text(value)
                    .font(.system(size: 13.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color(hex: color))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
