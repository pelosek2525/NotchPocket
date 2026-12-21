import SwiftUI

struct SoundsToolView: View {
    @Bindable var appState: AppState

    var body: some View {
        let s = appState.sounds
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("Ambient Sounds")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Text("0 MB assets · procedural DSP")
                    .font(.system(size: 9.5))
                    .foregroundStyle(NotchTheme.tertiaryText)
                Button(s.isMuted ? "Unmute" : "Mute") {
                    s.isMuted.toggle()
                }
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(s.isMuted ? Color(hex: "#FF9F0A") : NotchTheme.secondaryText)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 6).fill(NotchTheme.controlBackground))
                .buttonStyle(.plain)

                Button("Stop") {
                    s.stopAll()
                }
                .font(.system(size: 10.5))
                .foregroundStyle(NotchTheme.tertiaryText)
                .buttonStyle(.plain)
            }

            HStack(spacing: 6) {
                presetButton("Rainy Cafe", "#64D2FF")
                presetButton("Deep Focus", "#5E5CE6")
                presetButton("Ocean Night", "#30D158")
            }

            NotchCard(padding: 11) {
                VStack(spacing: 9) {
                    channelRow("Rain", "cloud.rain.fill", "#64D2FF", $appState.sounds.rainLevel)
                    channelRow("Ocean Waves", "water.waves", "#30D158", $appState.sounds.wavesLevel)
                    channelRow("Fireplace", "flame.fill", "#FF9F0A", $appState.sounds.fireLevel)
                    channelRow("Brown Noise", "waveform.path.ecg", "#BF5AF2", $appState.sounds.brownLevel)
                    channelRow("Pink Noise", "waveform", "#FF375F", $appState.sounds.pinkLevel)
                    Divider().overlay(NotchTheme.border)
                    channelRow("Master", "speaker.wave.2.fill", "#FFFFFF", $appState.sounds.masterVolume)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
    }

    private func presetButton(_ name: String, _ hex: String) -> some View {
        Button {
            appState.sounds.applyPreset(name)
        } label: {
            Text(name)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color(hex: hex))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: hex).opacity(0.12)))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color(hex: hex).opacity(0.28), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func channelRow(_ title: String, _ icon: String, _ hex: String, _ value: Binding<Float>) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundStyle(Color(hex: hex))
                .frame(width: 18)
            Text(title)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(NotchTheme.primaryText)
                .frame(width: 82, alignment: .leading)
            Slider(value: value, in: 0...1)
                .tint(Color(hex: hex))
            Text("\(Int(value.wrappedValue * 100))%")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(NotchTheme.tertiaryText)
                .frame(width: 34, alignment: .trailing)
        }
    }
}
