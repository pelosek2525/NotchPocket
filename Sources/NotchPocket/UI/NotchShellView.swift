import SwiftUI
import NotchPocketCore

struct NotchShellView: View {
    @Bindable var appState: AppState
    @State private var hoveredTool: NotchTool?

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                // Physical notch clearance
                Spacer()
                    .frame(height: appState.notchHeight)

                // Sleek floating search bar
                topBar
                    .padding(.horizontal, 15)
                    .padding(.top, 5)
                    .padding(.bottom, 8)

                // Active tool content (strictly 1 view mounted at a time)
                Group {
                    if appState.showSettings {
                        SettingsView(appState: appState)
                            .transition(.opacity)
                    } else {
                        activeToolView
                            .id(appState.selectedTool)
                            .transition(.opacity.combined(with: .scale(scale: 0.985)))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(.spring(response: 0.24, dampingFraction: 0.88), value: appState.selectedTool)
                .animation(.spring(response: 0.24, dampingFraction: 0.88), value: appState.showSettings)

                // macOS-style floating Dock
                dockBar
                    .padding(.horizontal, 14)
                    .padding(.top, 6)
                    .padding(.bottom, 10)
            }
            .padding(.horizontal, 11)

            // Floating tooltip above hovered dock glyph
            if let hoveredTool {
                Text(hoveredTool.title)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3.5)
                    .background(Capsule().fill(Color(hex: "#1C1C22").opacity(0.95)))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 0.5))
                    .padding(.bottom, 58)
                    .allowsHitTesting(false)
                    .transition(.opacity.combined(with: .offset(y: 4)))
            }

            if appState.isSearchOpen {
                CommandPaletteView(appState: appState)
                    .padding(.top, appState.notchHeight)
                    .padding(.horizontal, 11)
                    .transition(.opacity.combined(with: .scale(scale: 0.98, anchor: .top)))
            }

            if appState.isDragHoveringNotch {
                dragDropOverlay
                    .padding(.top, appState.notchHeight)
                    .padding(.horizontal, 11)
                    .transition(.opacity)
            }

            if let toast = appState.toastMessage {
                HStack(spacing: 5) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(Color(hex: "#30D158"))
                    Text(toast)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color(hex: "#18181D").opacity(0.96)))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.6))
                .shadow(color: .black.opacity(0.45), radius: 10, y: 4)
                .padding(.bottom, 58)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.spring(response: 0.22, dampingFraction: 0.85), value: appState.toastMessage)
        .animation(.easeOut(duration: 0.14), value: appState.isDragHoveringNotch)
        .animation(.spring(response: 0.22, dampingFraction: 0.86), value: hoveredTool)
    }

    private var dragDropOverlay: some View {
        ZStack {
            NotchTheme.shellBackground.opacity(0.86)
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(
                    Color(hex: "#BF5AF2").opacity(0.85),
                    style: StrokeStyle(lineWidth: 2, dash: [7, 5])
                )
                .padding(14)
            VStack(spacing: 8) {
                Image(systemName: "tray.and.arrow.down.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(Color(hex: "#BF5AF2"))
                Text("Drop to File Shelf")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Hold files or folders here and drag them anywhere later")
                    .font(.system(size: 11.5))
                    .foregroundStyle(NotchTheme.secondaryText)
            }
        }
        .allowsHitTesting(false)
    }

    private var topBar: some View {
        HStack(spacing: 8) {
            Button {
                withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                    appState.isSearchOpen = true
                }
                appState.onRequestFocus?()
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(NotchTheme.secondaryText)
                    Text("Search, calculate, or ask AI…")
                        .font(.system(size: 12))
                        .foregroundStyle(NotchTheme.secondaryText)
                    Spacer()
                    Text("⌘K")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(NotchTheme.tertiaryText)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(RoundedRectangle(cornerRadius: 5).fill(Color.white.opacity(0.08)))
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 6.5)
                .background(
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.065))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(NotchTheme.specularStroke, lineWidth: 0.6)
                )
            }
            .buttonStyle(.plain)

            headerIconButton(
                icon: appState.isPinned ? "pin.fill" : "pin",
                tint: appState.isPinned ? Color(hex: "#FF9F0A") : NotchTheme.secondaryText,
                active: appState.isPinned,
                help: "Keep panel open"
            ) {
                appState.isPinned.toggle()
                appState.showToast(appState.isPinned ? "Pinned open" : "Unpinned")
            }

            headerIconButton(
                icon: "gearshape.fill",
                tint: appState.showSettings ? .white : NotchTheme.secondaryText,
                active: appState.showSettings,
                help: "Settings & RAM"
            ) {
                appState.showSettings.toggle()
            }
        }
    }

    private func headerIconButton(icon: String, tint: Color, active: Bool, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 28, height: 28)
                .background(Circle().fill(Color.white.opacity(active ? 0.14 : 0.06)))
                .overlay(Circle().strokeBorder(NotchTheme.specularStroke, lineWidth: 0.5))
        }
        .buttonStyle(.plain)
        .help(help)
    }

    @ViewBuilder
    private var activeToolView: some View {
        switch appState.selectedTool {
        case .home: HomeToolView(appState: appState)
        case .tasks: TasksToolView(appState: appState)
        case .timers: TimersToolView(appState: appState)
        case .calendar: CalendarToolView(appState: appState)
        case .stats: StatsToolView(appState: appState)
        case .screenTime: ScreenTimeToolView(appState: appState)
        case .weather: WeatherToolView(appState: appState)
        case .clipboard: ClipboardToolView(appState: appState)
        case .files: FilesToolView(appState: appState)
        case .notes: NotesToolView(appState: appState)
        case .units: UnitsToolView(appState: appState)
        case .emoji: EmojiToolView(appState: appState)
        case .message: MessageToolView(appState: appState)
        case .sounds: SoundsToolView(appState: appState)
        case .aiChat: AIChatToolView(appState: appState)
        }
    }

    private var dockBar: some View {
        HStack(spacing: 4) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(appState.enabledTools) { tool in
                        let selected = !appState.showSettings && appState.selectedTool == tool
                        let hovered = hoveredTool == tool
                        Button {
                            appState.openTool(tool)
                        } label: {
                            VStack(spacing: 2.5) {
                                ToolGlyph(tool: tool, size: 26, isSelected: selected)
                                    .scaleEffect(hovered ? 1.18 : 1.0)
                                    .offset(y: hovered ? -3 : 0)
                                Circle()
                                    .fill(selected ? Color(hex: tool.accentHex) : Color.clear)
                                    .frame(width: 3.5, height: 3.5)
                            }
                            .frame(width: 30)
                        }
                        .buttonStyle(.plain)
                        .onHover { isOver in
                            hoveredTool = isOver ? tool : (hoveredTool == tool ? nil : hoveredTool)
                        }
                    }
                }
                .padding(.vertical, 2)
                .padding(.horizontal, 2)
            }

            Rectangle()
                .fill(Color.white.opacity(0.12))
                .frame(width: 1, height: 22)
                .padding(.horizontal, 3)

            Button {
                appState.isTallMode.toggle()
            } label: {
                Image(systemName: "arrow.up.and.down")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(appState.isTallMode ? .white : NotchTheme.secondaryText)
                    .frame(width: 26, height: 26)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white.opacity(appState.isTallMode ? 0.16 : 0.05)))
            }
            .buttonStyle(.plain)
            .help("Toggle panel height")

            Button {
                appState.keepAwakeEnabled.toggle()
                appState.showToast(appState.keepAwakeEnabled ? "Keep Awake ON" : "Keep Awake OFF")
            } label: {
                Image(systemName: appState.keepAwakeEnabled ? "moon.zzz.fill" : "moon.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(appState.keepAwakeEnabled ? Color(hex: "#FFD60A") : NotchTheme.secondaryText)
                    .frame(width: 26, height: 26)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white.opacity(appState.keepAwakeEnabled ? 0.16 : 0.05)))
            }
            .buttonStyle(.plain)
            .help("Keep Display Awake")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(0.045))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(NotchTheme.specularStroke, lineWidth: 0.6)
        )
    }
}
