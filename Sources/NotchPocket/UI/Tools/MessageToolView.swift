import SwiftUI

struct MessageToolView: View {
    @Bindable var appState: AppState

    var body: some View {
        let msg = appState.message
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("LED Notch Message")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Toggle("Show on closed notch", isOn: $appState.message.isEnabled)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 11))
                    .foregroundStyle(NotchTheme.secondaryText)
            }

            // Preview
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.black)
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(hex: msg.colorHex).opacity(0.4), lineWidth: 1))
                Text(msg.text.isEmpty ? "Enter a message…" : msg.text)
                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color(hex: msg.colorHex))
                    .lineLimit(1)
                    .padding(.horizontal, 12)
            }
            .frame(height: 54)

            NotchCard(padding: 10) {
                VStack(alignment: .leading, spacing: 9) {
                    TextField("Message shown beside the notch…", text: $appState.message.text)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.white)
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.05)))
                        .onTapGesture { appState.onRequestFocus?() }

                    HStack(spacing: 8) {
                        Text("Color")
                            .font(.system(size: 11))
                            .foregroundStyle(NotchTheme.secondaryText)
                        ForEach(msg.colors, id: \.self) { hex in
                            Button {
                                msg.colorHex = hex
                            } label: {
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 20, height: 20)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.white, lineWidth: msg.colorHex == hex ? 2 : 0)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                    }
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("PRESETS")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(NotchTheme.tertiaryText)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 128), spacing: 6)], spacing: 6) {
                    ForEach(msg.presets, id: \.self) { preset in
                        Button {
                            msg.text = preset
                            msg.isEnabled = true
                        } label: {
                            Text(preset)
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(RoundedRectangle(cornerRadius: 8).fill(NotchTheme.cardBackground))
                                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(NotchTheme.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
    }
}
