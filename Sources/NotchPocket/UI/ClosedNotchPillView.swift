import SwiftUI
import NotchPocketCore

struct ClosedNotchPillView: View {
    @Bindable var appState: AppState

    var body: some View {
        HStack(spacing: 0) {
            // Left wing next to physical notch
            leftWing
                .frame(width: 66, alignment: .leading)
                .padding(.leading, 10)

            // Space occupied by physical notch
            Spacer()
                .frame(width: appState.notchWidth)

            // Right wing next to physical notch
            rightWing
                .frame(width: 66, alignment: .trailing)
                .padding(.trailing, 10)
        }
        .frame(maxWidth: .infinity, maxHeight: max(appState.notchHeight, 32))
        .background(
            NotchShape(topCornerRadius: 6, bottomCornerRadius: 12)
                .fill(Color.black)
        )
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var leftWing: some View {
        if let timer = appState.timers.runningTimers.first {
            HStack(spacing: 4) {
                Circle()
                    .fill(Color(hex: timer.colorHex))
                    .frame(width: 6, height: 6)
                Text(timer.formattedRemaining)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
        } else if appState.nowPlaying.isPlaying {
            HStack(spacing: 3) {
                Image(systemName: "music.note")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color(hex: "#F5A623"))
                Text("Play")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.85))
            }
        } else {
            EmptyView()
        }
    }

    @ViewBuilder
    private var rightWing: some View {
        if appState.message.isActive {
            Text(appState.message.text)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(Color(hex: appState.message.colorHex))
                .lineLimit(1)
                .truncationMode(.tail)
        } else if let timer = appState.timers.runningTimers.first {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.18))
                        .frame(height: 4)
                    Capsule()
                        .fill(Color(hex: timer.colorHex))
                        .frame(width: geo.size.width * max(0.06, 1.0 - timer.progress), height: 4)
                }
                .frame(maxHeight: .infinity, alignment: .center)
            }
            .frame(width: 44, height: 14)
        } else if appState.nowPlaying.isPlaying {
            HStack(spacing: 2) {
                ForEach(0..<3, id: \.self) { i in
                    Capsule()
                        .fill(Color(hex: "#30D158"))
                        .frame(width: 2.5, height: i == 1 ? 10 : 6)
                }
            }
        } else {
            EmptyView()
        }
    }
}
