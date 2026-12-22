import SwiftUI

struct MessageToolView: View {
    @Bindable var appState: AppState

    var body: some View {
        @Bindable var msg = appState.message
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("LED Notch Message")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Toggle("Show on closed notch", isOn: $msg.isEnabled)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 11))
                    .foregroundStyle(NotchTheme.secondaryText)
            }

            // Live scrolling LED preview
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.black)
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color(hex: msg.colorHex).opacity(0.45), lineWidth: 0.8))
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                    let period = max(2.8, 7.0 / max(0.3, msg.speed))
                    let progress = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period) / period
                    let offset = msg.isEnabled ? (300 - CGFloat(progress) * 600) : 0
                    Text(msg.text.isEmpty ? "Enter a message…" : msg.text)
                        .font(.system(size: 18, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(hex: msg.colorHex))
                        .shadow(color: Color(hex: msg.colorHex).opacity(0.55), radius: 8)
                        .fixedSize()
                        .offset(x: offset)
                }
            }
            .frame(height: 54)
            .clipped()

            CraftedSurface(padding: 11, cornerRadius: 14) {
                VStack(alignment: .leading, spacing: 9) {
                    TextField("Message shown beside the notch…", text: $msg.text)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.white)
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.06)))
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
                                    .frame(width: 19, height: 19)
                                    .overlay(Circle().strokeBorder(Color.white, lineWidth: msg.colorHex == hex ? 2 : 0))
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                        Text("Speed")
                            .font(.system(size: 10.5))
                            .foregroundStyle(NotchTheme.tertiaryText)
                        CraftedSlider(value: $msg.speed, range: 0.5...2.2, tint: Color(hex: msg.colorHex), height: 7)
                            .frame(width: 90)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("PRESETS")
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(0.5)
                    .foregroundStyle(NotchTheme.tertiaryText)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 128), spacing: 6)], spacing: 6) {
                    ForEach(msg.presets, id: \.self) { preset in
                        Button {
                            msg.text = preset
                            msg.isEnabled = true
                        } label: {
                            CraftedSurface(padding: 8, cornerRadius: 10, interactive: true) {
                                Text(preset)
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 15)
    }
}
