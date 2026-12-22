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
                CraftedSegmentedControl(
                    options: [(false, "Today"), (true, "7 Days")],
                    selection: $screenTime.showingWeek,
                    accent: Color(hex: "#64D2FF").opacity(0.45)
                )
            }

            HStack(spacing: 8) {
                summaryChip("TOTAL", ScreenTimeService.formatDuration(data.totalSeconds), "#64D2FF")
                summaryChip("APP SWITCHES", "\(data.switches)", "#FF9F0A")
                summaryChip("LONGEST FOCUS", ScreenTimeService.formatDuration(data.longestFocus), "#30D158")
            }

            if data.apps.isEmpty {
                CraftedSurface {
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
                            CraftedSurface(padding: 9, cornerRadius: 11) {
                                VStack(spacing: 5) {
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
                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            Capsule().fill(Color.white.opacity(0.09))
                                            Capsule().fill(Color(hex: "#64D2FF"))
                                                .frame(width: max(4, geo.size.width * (app.seconds / maxSec)))
                                        }
                                    }
                                    .frame(height: 5)
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 15)
    }

    private func summaryChip(_ title: String, _ value: String, _ color: String) -> some View {
        CraftedSurface(padding: 9, cornerRadius: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(0.5)
                    .foregroundStyle(NotchTheme.tertiaryText)
                Text(value)
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color(hex: color))
                    .contentTransition(.numericText())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
