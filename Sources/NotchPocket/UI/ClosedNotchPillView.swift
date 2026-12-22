import SwiftUI
import NotchPocketCore

struct ClosedNotchPillView: View {
    @Bindable var appState: AppState

    var body: some View {
        HStack(spacing: 0) {
            leftWing
                .frame(width: 72, alignment: .leading)
                .padding(.leading, 12)

            Spacer()
                .frame(width: appState.notchWidth)

            rightWing
                .frame(width: 72, alignment: .trailing)
                .padding(.trailing, 12)
        }
        .frame(maxWidth: .infinity, maxHeight: max(appState.notchHeight, 34))
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var leftWing: some View {
        if let timer = appState.timers.runningTimers.first {
            HStack(spacing: 5) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.18), lineWidth: 2)
                    Circle()
                        .trim(from: 0, to: max(0.05, 1.0 - timer.progress))
                        .stroke(Color(hex: timer.colorHex), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                .frame(width: 12, height: 12)
                Text(timer.formattedRemaining)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                    .lineLimit(1)
            }
        } else if appState.nowPlaying.isPlaying {
            HStack(spacing: 4) {
                Image(systemName: "music.note")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color(hex: "#F5A623"))
                Text(appState.nowPlaying.title)
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.86))
                    .lineLimit(1)
            }
        } else {
            EmptyView()
        }
    }

    @ViewBuilder
    private var rightWing: some View {
        if appState.message.isActive {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                let text = appState.message.text
                let offset = marqueeOffset(time: context.date.timeIntervalSinceReferenceDate, speed: appState.message.speed)
                Text(text)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color(hex: appState.message.colorHex))
                    .fixedSize()
                    .offset(x: offset)
                    .frame(width: 60, alignment: .leading)
                    .clipped()
            }
        } else if appState.nowPlaying.isPlaying {
            LiveEqualizerView(color: Color(hex: "#30D158"), barWidth: 2.2, maxHeight: 11)
        } else if let timer = appState.timers.runningTimers.first {
            Text(timer.label)
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(Color(hex: timer.colorHex))
                .lineLimit(1)
        } else {
            EmptyView()
        }
    }

    private func marqueeOffset(time: TimeInterval, speed: Double) -> CGFloat {
        let travel: CGFloat = 120
        let period = max(2.2, 6.0 / max(0.3, speed))
        let progress = (time.truncatingRemainder(dividingBy: period)) / period
        return 60 - CGFloat(progress) * travel
    }
}
