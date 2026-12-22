import SwiftUI

struct SoundsToolView: View {
    @Bindable var appState: AppState

    var body: some View {
        @Bindable var s = appState.sounds
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Ambient Sounds")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Text("Procedural DSP")
                    .font(.system(size: 10))
                    .foregroundStyle(NotchTheme.tertiaryText)
                Button(s.isMuted ? "Unmute" : "Mute") {
                    s.isMuted.toggle()
                }
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(s.isMuted ? Color(hex: "#FF9F0A") : NotchTheme.secondaryText)
                .padding(.horizontal, 9)
                .padding(.vertical, 3.5)
                .background(Capsule().fill(Color.white.opacity(0.08)))
                .buttonStyle(.plain)

                Button("Stop") {
                    withAnimation(.easeOut(duration: 0.2)) {
                        s.stopAll()
                    }
                }
                .font(.system(size: 10.5))
                .foregroundStyle(NotchTheme.tertiaryText)
                .buttonStyle(.plain)
            }

            HStack(spacing: 7) {
                presetButton("Rainy Cafe", "#64D2FF")
                presetButton("Deep Focus", "#5E5CE6")
                presetButton("Ocean Night", "#30D158")
            }

            CraftedSurface(padding: 12, cornerRadius: 15) {
                VStack(spacing: 10) {
                    channelRow("Rain", "cloud.rain.fill", "#64D2FF", floatBinding($s.rainLevel))
                    channelRow("Ocean Waves", "water.waves", "#30D158", floatBinding($s.wavesLevel))
                    channelRow("Fireplace", "flame.fill", "#FF9F0A", floatBinding($s.fireLevel))
                    channelRow("Brown Noise", "waveform.path.ecg", "#BF5AF2", floatBinding($s.brownLevel))
                    channelRow("Pink Noise", "waveform", "#FF375F", floatBinding($s.pinkLevel))
                    Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.6)
                    channelRow("Master", "speaker.wave.2.fill", "#FFFFFF", floatBinding($s.masterVolume))
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 15)
    }

    private func floatBinding(_ source: Binding<Float>) -> Binding<Double> {
        Binding(
            get: { Double(source.wrappedValue) },
            set: { source.wrappedValue = Float($0) }
        )
    }

    private func presetButton(_ name: String, _ hex: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                appState.sounds.applyPreset(name)
            }
        } label: {
            Text(name)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color(hex: hex))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(hex: hex).opacity(0.14)))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color(hex: hex).opacity(0.32), lineWidth: 0.6))
        }
        .buttonStyle(.plain)
    }

    private func channelRow(_ title: String, _ icon: String, _ hex: String, _ value: Binding<Double>) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundStyle(Color(hex: hex))
                .frame(width: 18)
            Text(title)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(NotchTheme.primaryText)
                .frame(width: 82, alignment: .leading)
            CraftedSlider(value: value, range: 0...1, tint: Color(hex: hex), height: 9)
            Text("\(Int(value.wrappedValue * 100))%")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(NotchTheme.tertiaryText)
                .frame(width: 34, alignment: .trailing)
        }
    }
}
