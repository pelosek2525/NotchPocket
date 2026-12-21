import AppKit
import ServiceManagement
import SwiftUI
import NotchPocketCore

struct SettingsView: View {
    @Bindable var appState: AppState
    @State private var launchAtLogin = (SMAppService.mainApp.status == .enabled)
    @State private var footprintMB: Double = MemoryMonitor.currentFootprintMB()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Settings & RAM")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Text(String(format: "RAM %.1f MB", footprintMB))
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color(hex: "#30D158"))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color(hex: "#30D158").opacity(0.15)))
                Button("Done") {
                    appState.showSettings = false
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 6).fill(NotchTheme.controlBackground))
                .buttonStyle(.plain)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    NotchCard(padding: 10) {
                        VStack(spacing: 8) {
                            Toggle("Open on hover over notch", isOn: $appState.openOnHover)
                            Toggle("Keep panel pinned open", isOn: $appState.isPinned)
                            Toggle("Track Clipboard history (max 50)", isOn: $appState.clipboardEnabled)
                            Toggle("Track Screen Time (event-driven)", isOn: $appState.screenTimeEnabled)
                            Toggle("Launch at Login", isOn: Binding(
                                get: { launchAtLogin },
                                set: { setLaunchAtLogin($0) }
                            ))
                        }
                        .font(.system(size: 12))
                        .foregroundStyle(NotchTheme.primaryText)
                        .toggleStyle(.switch)
                        .controlSize(.small)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("ENABLED TOOLS (DISABLE TO FREE BACKGROUND WORK)")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(NotchTheme.tertiaryText)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 6)], spacing: 6) {
                            ForEach(NotchTool.allCases) { tool in
                                let active = appState.enabledTools.contains(tool)
                                Button {
                                    appState.toggleToolEnabled(tool)
                                } label: {
                                    HStack(spacing: 6) {
                                        ToolGlyph(tool: tool, size: 18, isSelected: active)
                                        Text(tool.shortTitle)
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(active ? .white : NotchTheme.tertiaryText)
                                        Spacer(minLength: 0)
                                        Image(systemName: active ? "checkmark.circle.fill" : "circle")
                                            .font(.system(size: 11))
                                            .foregroundStyle(active ? Color(hex: "#30D158") : NotchTheme.tertiaryText)
                                    }
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 5)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(NotchTheme.cardBackground))
                                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(NotchTheme.border, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                                .disabled(!tool.canBeDisabled)
                            }
                        }
                    }

                    HStack(spacing: 8) {
                        Button("Clear Unpinned Clipboard") {
                            appState.clipboard.clearUnpinned()
                            appState.showToast("Clipboard cleared")
                        }
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(NotchTheme.secondaryText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(NotchTheme.controlBackground))
                        .buttonStyle(.plain)

                        Spacer()

                        Button("Refresh RAM") {
                            footprintMB = MemoryMonitor.currentFootprintMB()
                        }
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(NotchTheme.secondaryText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(NotchTheme.controlBackground))
                        .buttonStyle(.plain)

                        Button("Quit") {
                            NSApp.terminate(nil)
                        }
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color(hex: "#FF453A"))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(Color(hex: "#FF453A").opacity(0.14)))
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .onAppear {
            footprintMB = MemoryMonitor.currentFootprintMB()
        }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = enabled
        } catch {
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
            appState.showToast("Move app to /Applications first")
        }
    }
}
