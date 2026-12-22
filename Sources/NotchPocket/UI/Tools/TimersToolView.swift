import SwiftUI
import NotchPocketCore

struct TimersToolView: View {
    @Bindable var appState: AppState
    @State private var label = "Focus"
    @State private var minutes = 25

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Timers")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Text("Visible beside closed notch")
                    .font(.system(size: 10))
                    .foregroundStyle(NotchTheme.tertiaryText)
            }

            HStack(spacing: 7) {
                ForEach(TimerPreset.defaults) { preset in
                    Button {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                            appState.timers.startPreset(preset)
                        }
                    } label: {
                        CraftedSurface(padding: 8, cornerRadius: 11, tint: Color(hex: preset.colorHex), interactive: true) {
                            VStack(spacing: 2) {
                                Text("\(preset.seconds / 60)m")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(Color(hex: preset.colorHex))
                                Text(preset.label)
                                    .font(.system(size: 9.5))
                                    .foregroundStyle(NotchTheme.secondaryText)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            CraftedSurface(padding: 10, cornerRadius: 12) {
                HStack(spacing: 8) {
                    TextField("Label", text: $label)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12))
                        .foregroundStyle(.white)
                        .onTapGesture { appState.onRequestFocus?() }
                    Stepper("\(minutes) min", value: $minutes, in: 1...180)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.white)
                        .fixedSize()
                    Button("Start") {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                            appState.timers.startTimer(label: label, seconds: minutes * 60)
                        }
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color(hex: "#FF9F0A")))
                    .buttonStyle(.plain)
                }
            }

            if appState.timers.timers.isEmpty {
                VStack(spacing: 4) {
                    Spacer()
                    Image(systemName: "timer")
                        .font(.system(size: 24))
                        .foregroundStyle(NotchTheme.tertiaryText)
                    Text("No active timers")
                        .font(.system(size: 12))
                        .foregroundStyle(NotchTheme.secondaryText)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(appState.timers.timers) { timer in
                            CraftedSurface(padding: 10, cornerRadius: 13) {
                                VStack(spacing: 6) {
                                    HStack {
                                        Circle()
                                            .fill(Color(hex: timer.colorHex))
                                            .frame(width: 8, height: 8)
                                        Text(timer.label)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(.white)
                                        Spacer()
                                        Text(timer.formattedRemaining)
                                            .font(.system(size: 16, weight: .bold, design: .monospaced))
                                            .foregroundStyle(timer.isFinished ? Color(hex: "#30D158") : .white)
                                            .contentTransition(.numericText())
                                        Button { appState.timers.togglePause(timer.id) } label: {
                                            Image(systemName: timer.isRunning ? "pause.fill" : "play.fill")
                                                .font(.system(size: 11))
                                                .foregroundStyle(.white)
                                                .frame(width: 24, height: 24)
                                                .background(Circle().fill(Color.white.opacity(0.09)))
                                        }
                                        .buttonStyle(.plain)
                                        Button { appState.timers.reset(timer.id) } label: {
                                            Image(systemName: "arrow.counterclockwise")
                                                .font(.system(size: 10.5))
                                                .foregroundStyle(NotchTheme.secondaryText)
                                        }
                                        .buttonStyle(.plain)
                                        Button {
                                            withAnimation(.spring(response: 0.22, dampingFraction: 0.85)) {
                                                appState.timers.remove(timer.id)
                                            }
                                        } label: {
                                            Image(systemName: "xmark")
                                                .font(.system(size: 10.5))
                                                .foregroundStyle(NotchTheme.tertiaryText)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            Capsule().fill(Color.white.opacity(0.10))
                                            Capsule().fill(Color(hex: timer.colorHex))
                                                .frame(width: max(4, geo.size.width * timer.progress))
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
}
