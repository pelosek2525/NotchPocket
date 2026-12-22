import SwiftUI
import NotchPocketCore

struct HomeToolView: View {
    @Bindable var appState: AppState
    @Environment(\.notchPalette) private var palette
    @State private var newTaskTitle = ""

    private var todayString: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "EEE, d MMM"
        return fmt.string(from: Date())
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 8) {
                // Row 1: Now Playing + Next Up
                HStack(spacing: 8) {
                    nowPlayingCard
                        .frame(maxWidth: .infinity)
                        .layoutPriority(1)
                    nextUpCard
                        .frame(width: 214)
                }
                .frame(height: 112)

                // Row 2: Compact Audio Output Switcher + AirPods / Bluetooth Battery Strip
                audioAndDevicesStrip

                // Row 3: Today's tasks
                tasksCard

                // Row 4: 2x2 Apple-style Quick Tiles + Thought of the Day & Pace
                HStack(alignment: .top, spacing: 8) {
                    quickTilesGrid
                        .frame(width: 112)
                    VStack(spacing: 7) {
                        thoughtCard
                        paceBanner
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 2)
        }
    }

    private var audioAndDevicesStrip: some View {
        let ab = appState.audioBluetooth
        return CraftedSurface(padding: 7, cornerRadius: 12) {
            HStack(spacing: 8) {
                // 1-click Audio Output Switcher Menu
                Menu {
                    if ab.outputDevices.isEmpty {
                        Text("No audio outputs found")
                    } else {
                        ForEach(ab.outputDevices) { dev in
                            Button {
                                ab.selectOutputDevice(dev.id)
                                appState.showToast("Output: \(dev.name)")
                            } label: {
                                HStack {
                                    Text(dev.name)
                                    if dev.isDefault {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    }
                    Divider()
                    Button("Refresh Devices") {
                        ab.refreshAllIfStale()
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: ab.currentOutput?.isBluetooth == true ? "airpodspro" : "speaker.wave.2.fill")
                            .symbolRenderingMode(.hierarchical)
                            .font(.system(size: 11))
                            .foregroundStyle(palette.accent)
                        Text(ab.currentOutput?.name ?? "Audio Output")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 7.5, weight: .semibold))
                            .foregroundStyle(NotchTheme.tertiaryText)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3.5)
                    .background(Capsule().fill(Color.white.opacity(0.07)))
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize(horizontal: true, vertical: false)

                Spacer(minLength: 4)

                // Connected AirPods / Bluetooth Battery pills
                if ab.bluetoothDevices.isEmpty {
                    Text("No BT battery data")
                        .font(.system(size: 9.5))
                        .foregroundStyle(NotchTheme.tertiaryText)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 5) {
                            ForEach(ab.bluetoothDevices.prefix(3)) { dev in
                                HStack(spacing: 4) {
                                    Image(systemName: dev.symbolName)
                                        .symbolRenderingMode(.hierarchical)
                                        .font(.system(size: 10))
                                        .foregroundStyle(batteryColor(dev.percent))
                                    Text(shortDeviceName(dev.name))
                                        .font(.system(size: 9.5, weight: .medium))
                                        .foregroundStyle(NotchTheme.primaryText)
                                        .lineLimit(1)
                                    Text(dev.detailText)
                                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(batteryColor(dev.percent))
                                }
                                .padding(.horizontal, 6.5)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(Color.white.opacity(0.06)))
                            }
                        }
                    }
                }
            }
        }
    }

    private func batteryColor(_ percent: Int?) -> Color {
        guard let p = percent else { return NotchTheme.secondaryText }
        if p <= 20 { return Color(hex: "#FF5C5C") }
        if p <= 45 { return Color(hex: "#FFD60A") }
        return Color(hex: "#30D158")
    }

    private func shortDeviceName(_ name: String) -> String {
        let trimmed = name.replacingOccurrences(of: "’s ", with: " ")
        return trimmed.count > 14 ? String(trimmed.prefix(13)) + "…" : trimmed
    }

    private var nowPlayingCard: some View {
        CraftedSurface(padding: 11, cornerRadius: 15, tint: appState.nowPlaying.isPlaying ? palette.accent : nil) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(palette.surfaceHoverTop)
                        if appState.nowPlaying.isPlaying {
                            LiveEqualizerView(color: palette.accent, barWidth: 2.8, maxHeight: 15)
                        } else {
                            Image(systemName: "music.note")
                                .font(.system(size: 17, weight: .medium))
                                .foregroundStyle(.white.opacity(0.85))
                        }
                    }
                    .frame(width: 44, height: 44)
                    .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(palette.specularStroke, lineWidth: 0.5))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("NOW PLAYING")
                            .font(.system(size: 8.5, weight: .bold))
                            .tracking(0.5)
                            .foregroundStyle(NotchTheme.tertiaryText)
                        Text(appState.nowPlaying.title)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(appState.nowPlaying.artist)
                            .font(.system(size: 10))
                            .foregroundStyle(NotchTheme.secondaryText)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }

                HStack(spacing: 6) {
                    Text(CountdownTimer.format(seconds: Int(appState.nowPlaying.position)))
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(NotchTheme.tertiaryText)
                        .frame(width: 28, alignment: .leading)
                    CraftedSlider(
                        value: Binding(
                            get: { appState.nowPlaying.position },
                            set: { appState.nowPlaying.position = $0 }
                        ),
                        range: 0...max(1, appState.nowPlaying.duration),
                        tint: palette.accent,
                        height: 4,
                        onEditingEnded: { target in
                            appState.nowPlaying.seek(to: target)
                        }
                    )
                    Text(CountdownTimer.format(seconds: Int(appState.nowPlaying.duration)))
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(NotchTheme.tertiaryText)
                        .frame(width: 28, alignment: .trailing)
                }

                HStack(spacing: 14) {
                    Button { appState.nowPlaying.seek(by: -15) } label: {
                        Image(systemName: "gobackward.15")
                            .font(.system(size: 11.5))
                            .foregroundStyle(NotchTheme.secondaryText)
                    }
                    .buttonStyle(.plain)

                    Button { appState.nowPlaying.togglePlayPause() } label: {
                        Image(systemName: appState.nowPlaying.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(.white)
                            .frame(width: 26, height: 21)
                            .background(Capsule().fill(palette.accent))
                    }
                    .buttonStyle(.plain)

                    Button { appState.nowPlaying.seek(by: 15) } label: {
                        Image(systemName: "goforward.15")
                            .font(.system(size: 11.5))
                            .foregroundStyle(NotchTheme.secondaryText)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button { appState.nowPlaying.previousTrack() } label: {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 9.5))
                            .foregroundStyle(NotchTheme.tertiaryText)
                    }
                    .buttonStyle(.plain)

                    Button { appState.nowPlaying.nextTrack() } label: {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 9.5))
                            .foregroundStyle(NotchTheme.tertiaryText)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var nextUpCard: some View {
        Button {
            appState.openTool(.calendar)
        } label: {
            CraftedSurface(padding: 11, cornerRadius: 15, interactive: true) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("NEXT UP")
                            .font(.system(size: 8.5, weight: .bold))
                            .tracking(0.5)
                            .foregroundStyle(NotchTheme.tertiaryText)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(NotchTheme.tertiaryText)
                    }

                    if let event = appState.calendar.nextEvent {
                        HStack(alignment: .top, spacing: 8) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color(hex: event.colorHex))
                                .frame(width: 3, height: 48)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(event.title)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Text(formatEventTime(event.startDate, allDay: event.isAllDay))
                                    .font(.system(size: 10))
                                    .foregroundStyle(NotchTheme.secondaryText)
                                Text("From \(event.calendarName)")
                                    .font(.system(size: 9.5))
                                    .foregroundStyle(NotchTheme.tertiaryText)
                                    .lineLimit(1)
                            }
                        }
                    } else if appState.calendar.isEventsAuthorized {
                        Text("Clear schedule")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("No upcoming events in 7 days.")
                            .font(.system(size: 10))
                            .foregroundStyle(NotchTheme.tertiaryText)
                    } else {
                        Text("Connect Calendar")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("Click to allow EventKit access")
                            .font(.system(size: 10))
                            .foregroundStyle(NotchTheme.tertiaryText)
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .buttonStyle(.plain)
    }

    private var tasksCard: some View {
        CraftedSurface(padding: 10, cornerRadius: 15) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text("Today's tasks")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(todayString)
                        .font(.system(size: 10))
                        .foregroundStyle(NotchTheme.tertiaryText)
                    Spacer()
                    Text("To do \(appState.tasks.todoCount)")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7.5)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(palette.accent.opacity(0.28)))
                    Text("Done \(appState.tasks.doneCount)")
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(NotchTheme.secondaryText)
                }

                ForEach(appState.tasks.todayItems.prefix(2)) { task in
                    HStack(spacing: 8) {
                        Button {
                            appState.tasks.toggle(task.id)
                        } label: {
                            Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 13.5))
                                .foregroundStyle(task.isDone ? Color(hex: "#34C759") : NotchTheme.secondaryText)
                        }
                        .buttonStyle(.plain)

                        Text(task.title)
                            .font(.system(size: 11.5))
                            .foregroundStyle(task.isDone ? NotchTheme.tertiaryText : NotchTheme.primaryText)
                            .strikethrough(task.isDone)
                            .lineLimit(1)

                        Spacer()

                        Button {
                            let mins = task.estimatedMinutes ?? 25
                            appState.timers.startTimer(label: task.title, seconds: mins * 60, linkedTaskId: task.id)
                            appState.showToast("Timer started (\(mins)m)")
                        } label: {
                            Image(systemName: "play.fill")
                                .font(.system(size: 8.5))
                                .foregroundStyle(NotchTheme.secondaryText)
                                .frame(width: 20, height: 20)
                                .background(Circle().fill(Color.white.opacity(0.07)))
                        }
                        .buttonStyle(.plain)

                        Button {
                            appState.askAI(prompt: "Help me break down this task concisely: \(task.title)")
                        } label: {
                            Image(systemName: "sparkles")
                                .font(.system(size: 9))
                                .foregroundStyle(palette.accent)
                                .frame(width: 20, height: 20)
                                .background(Circle().fill(palette.accent.opacity(0.16)))
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 7) {
                    Image(systemName: "plus")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(NotchTheme.tertiaryText)
                    TextField("Add a task…", text: $newTaskTitle)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.white)
                        .onTapGesture { appState.onRequestFocus?() }
                        .onSubmit {
                            let title = newTaskTitle
                            newTaskTitle = ""
                            appState.tasks.add(title: title)
                        }
                }
            }
        }
    }

    private var quickTilesGrid: some View {
        let tiles: [(NotchTool, String)] = [(.aiChat, "AI"), (.files, "Shelf"), (.clipboard, "Clip"), (.stats, "Stats")]
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
            ForEach(tiles, id: \.0.id) { tool, label in
                Button {
                    appState.openTool(tool)
                } label: {
                    CraftedSurface(padding: 6, cornerRadius: 12, interactive: true) {
                        VStack(spacing: 2) {
                            Image(systemName: tool.symbolName)
                                .symbolRenderingMode(.hierarchical)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(palette.accent)
                            Text(label)
                                .font(.system(size: 8.5, weight: .medium))
                                .foregroundStyle(NotchTheme.secondaryText)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var thoughtCard: some View {
        let quote = QuotesProvider.thoughtOfTheDay()
        return CraftedSurface(padding: 10, cornerRadius: 13) {
            VStack(alignment: .leading, spacing: 3) {
                Text("THOUGHT OF THE DAY")
                    .font(.system(size: 8, weight: .bold))
                    .tracking(0.5)
                    .foregroundStyle(NotchTheme.tertiaryText)
                Text(quote.text)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(NotchTheme.primaryText)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var paceBanner: some View {
        let message = QuotesProvider.paceMessage(
            todoCount: appState.tasks.todoCount,
            doneCount: appState.tasks.doneCount,
            activeTimers: appState.timers.runningTimers.count
        )
        return CraftedSurface(padding: 8, cornerRadius: 12) {
            HStack(spacing: 6) {
                Image(systemName: "sun.max.fill")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color(hex: "#FFD60A"))
                Text(message)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(NotchTheme.primaryText)
                    .lineLimit(1)
                Spacer()
            }
        }
    }

    private func formatEventTime(_ date: Date, allDay: Bool) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = allDay ? "EEE, d MMM · All day" : "EEE, d MMM · HH:mm"
        return fmt.string(from: date)
    }
}
