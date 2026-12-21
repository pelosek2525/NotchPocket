import SwiftUI
import NotchPocketCore

struct NotchShellView: View {
    @Bindable var appState: AppState

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                // Physical notch clearance
                Spacer()
                    .frame(height: appState.notchHeight)

                // Top search bar matching reference screenshot
                topBar
                    .padding(.horizontal, 14)
                    .padding(.top, 4)
                    .padding(.bottom, 8)

                // Active tool content (STRICTLY 1 view mounted at a time for ultra-low RAM)
                Group {
                    if appState.showSettings {
                        SettingsView(appState: appState)
                    } else {
                        activeToolView
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Bottom 15-tool dock
                dockBar
                    .padding(.horizontal, 12)
                    .padding(.top, 6)
                    .padding(.bottom, 10)
            }
            .padding(.horizontal, 10) // accommodate concave ear width

            if appState.isSearchOpen {
                CommandPaletteView(appState: appState)
                    .padding(.top, appState.notchHeight)
                    .padding(.horizontal, 10)
                    .clipShape(NotchShape(topCornerRadius: 10, bottomCornerRadius: 22))
                    .transition(.opacity)
            }

            if let toast = appState.toastMessage {
                Text(toast)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.black.opacity(0.88)))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                    .padding(.bottom, 50)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            NotchShape(topCornerRadius: 10, bottomCornerRadius: 22)
                .fill(NotchTheme.shellBackground)
        )
        .overlay(
            NotchShape(topCornerRadius: 10, bottomCornerRadius: 22)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75)
        )
        .preferredColorScheme(.dark)
    }

    private var topBar: some View {
        HStack(spacing: 8) {
            Button {
                appState.isSearchOpen = true
                appState.onRequestFocus?()
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(NotchTheme.secondaryText)
                    Text("Search")
                        .font(.system(size: 12.5))
                        .foregroundStyle(NotchTheme.secondaryText)
                    Spacer()
                    Text("⌘K")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(NotchTheme.tertiaryText)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(RoundedRectangle(cornerRadius: 4).fill(Color.white.opacity(0.07)))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.white.opacity(0.06)))
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(NotchTheme.border, lineWidth: 1))
            }
            .buttonStyle(.plain)

            Button {
                appState.isPinned.toggle()
                appState.showToast(appState.isPinned ? "Pinned open" : "Unpinned")
            } label: {
                Image(systemName: appState.isPinned ? "pin.fill" : "pin")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(appState.isPinned ? Color(hex: "#FF9F0A") : NotchTheme.tertiaryText)
                    .frame(width: 26, height: 26)
                    .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.05)))
            }
            .buttonStyle(.plain)
            .help("Pin notch open")

            Button {
                appState.showSettings.toggle()
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(appState.showSettings ? .white : NotchTheme.tertiaryText)
                    .frame(width: 26, height: 26)
                    .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.05)))
            }
            .buttonStyle(.plain)
            .help("Settings & RAM")
        }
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
                        Button {
                            appState.openTool(tool)
                        } label: {
                            VStack(spacing: 2) {
                                ToolGlyph(tool: tool, size: 25, isSelected: selected)
                                Circle()
                                    .fill(selected ? Color(hex: tool.accentHex) : Color.clear)
                                    .frame(width: 3.5, height: 3.5)
                            }
                        }
                        .buttonStyle(.plain)
                        .help(tool.title)
                    }
                }
            }

            Divider()
                .frame(height: 20)
                .overlay(Color.white.opacity(0.12))
                .padding(.horizontal, 2)

            Button {
                appState.isTallMode.toggle()
            } label: {
                Image(systemName: "arrow.up.and.down")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(appState.isTallMode ? .white : NotchTheme.secondaryText)
                    .frame(width: 24, height: 24)
                    .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(appState.isTallMode ? 0.14 : 0.04)))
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
                    .frame(width: 24, height: 24)
                    .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(appState.keepAwakeEnabled ? 0.14 : 0.04)))
            }
            .buttonStyle(.plain)
            .help("Keep Display Awake")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(0.03)))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(NotchTheme.border, lineWidth: 1))
    }
}
