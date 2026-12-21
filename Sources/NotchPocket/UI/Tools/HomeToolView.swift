import SwiftUI
import NotchPocketCore

struct HomeToolView: View {
    @Bindable var appState: AppState
    @State private var newTaskTitle = ""

    private var todayString: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "EEE, d MMM"
        return fmt.string(from: Date())
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 8) {
                // Row 1: Now Playing (62%) + Next Up (38%)
                HStack(spacing: 8) {
                    nowPlayingCard
                        .frame(maxWidth: .infinity)
                        .layoutPriority(1)
                    nextUpCard
                        .frame(width: 214)
                }
                .frame(height: 112)

                // Row 2: Today's tasks
                tasksCard

                // Row 3: 2x2 Quick tiles + Thought of the Day / Pace banner
                HStack(alignment: .top, spacing: 8) {
                    quickTilesGrid
                        .frame(width: 100)
                    VStack(spacing: 8) {
                        thoughtCard
                        paceBanner
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 2)
        }
    }

    private var nowPlayingCard: some View {
        NotchCard(padding: 11) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "#5A3825"), Color(hex: "#1E1410")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 46, height: 46)
                        .overlay(
                            Image(systemName: appState.nowPlaying.isPlaying ? "waveform" : "music.note")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.9))
                        )

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Now Playing")
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(NotchTheme.tertiaryText)
                        Text(appState.nowPlaying.title)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(NotchTheme.primaryText)
                            .lineLimit(1)
                        Text(appState.nowPlaying.artist)
                            .font(.system(size: 10.5))
                            .foregroundStyle(NotchTheme.secondaryText)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }

                // Scrubber + timestamps
                HStack(spacing: 6) {
                    Text(CountdownTimer.format(seconds: Int(appState.nowPlaying.position)))
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(NotchTheme.tertiaryText)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.14))
                                .frame(height: 3.5)
                            let ratio = appState.nowPlaying.duration > 0
                                ? min(1, max(0, appState.nowPlaying.position / appState.nowPlaying.duration))
                                : 0
                            Capsule()
                                .fill(Color.white.opacity(0.9))
                                .frame(width: geo.size.width * ratio, height: 3.5)
                        }
                        .frame(maxHeight: .infinity, alignment: .center)
                    }
                    .frame(height: 10)
                    Text(CountdownTimer.format(seconds: Int(appState.nowPlaying.duration)))
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(NotchTheme.tertiaryText)
                }

                // Controls
                HStack(spacing: 18) {
                    Button { appState.nowPlaying.seek(by: -15) } label: {
                        Image(systemName: "gobackward.15")
                            .font(.system(size: 12))
                            .foregroundStyle(NotchTheme.secondaryText)
                    }
                    .buttonStyle(.plain)

                    Button { appState.nowPlaying.togglePlayPause() } label: {
                        Image(systemName: appState.nowPlaying.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)

                    Button { appState.nowPlaying.seek(by: 15) } label: {
                        Image(systemName: "goforward.15")
                            .font(.system(size: 12))
                            .foregroundStyle(NotchTheme.secondaryText)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button { appState.nowPlaying.previousTrack() } label: {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(NotchTheme.tertiaryText)
                    }
                    .buttonStyle(.plain)

                    Button { appState.nowPlaying.nextTrack() } label: {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 10))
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
            NotchCard(padding: 11) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Next Up")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(NotchTheme.secondaryText)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9.5, weight: .semibold))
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
                                    .font(.system(size: 10.5))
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
                            .foregroundStyle(NotchTheme.primaryText)
                        Text("No upcoming events in 7 days.")
                            .font(.system(size: 10))
                            .foregroundStyle(NotchTheme.tertiaryText)
                    } else {
                        Text("Connect Calendar")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(NotchTheme.primaryText)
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
        NotchCard(padding: 11) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 8) {
                    Text("Today's tasks")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(todayString)
                        .font(.system(size: 10.5))
                        .foregroundStyle(NotchTheme.tertiaryText)
                    Spacer()
                    Text("To do \(appState.tasks.todoCount)")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2.5)
                        .background(Capsule().fill(Color.white.opacity(0.11)))
                    Text("Done \(appState.tasks.doneCount)")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(NotchTheme.secondaryText)
                }

                ForEach(appState.tasks.todayItems.prefix(3)) { task in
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
                            .font(.system(size: 12))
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
                                .font(.system(size: 9))
                                .foregroundStyle(NotchTheme.secondaryText)
                                .frame(width: 20, height: 20)
                                .background(Circle().fill(Color.white.opacity(0.06)))
                        }
                        .buttonStyle(.plain)
                        .help("Start focus timer")

                        Button {
                            appState.askAI(prompt: "Help me break down and complete this task concisely: \(task.title)")
                        } label: {
                            Image(systemName: "sparkles")
                                .font(.system(size: 9.5))
                                .foregroundStyle(Color(hex: "#D97757"))
                                .frame(width: 20, height: 20)
                                .background(Circle().fill(Color(hex: "#D97757").opacity(0.14)))
                        }
                        .buttonStyle(.plain)
                        .help("Send to Quick AI Chat")
                    }
                    .padding(.vertical, 1)
                }

                HStack(spacing: 7) {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(NotchTheme.tertiaryText)
                    TextField("Add a task…", text: $newTaskTitle)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.white)
                        .onTapGesture {
                            appState.onRequestFocus?()
                        }
                        .onSubmit {
                            let title = newTaskTitle
                            newTaskTitle = ""
                            appState.tasks.add(title: title)
                        }
                }
                .padding(.top, 2)
            }
        }
    }

    private var quickTilesGrid: some View {
        let tiles: [NotchTool] = [.aiChat, .clipboard, .calendar, .stats]
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
            ForEach(tiles) { tool in
                Button {
                    appState.openTool(tool)
                } label: {
                    VStack(spacing: 0) {
                        ToolGlyph(tool: tool, size: 28, isSelected: false)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(NotchTheme.cardBackground))
                    .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(NotchTheme.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help(tool.title)
            }
        }
    }

    private var thoughtCard: some View {
        let quote = QuotesProvider.thoughtOfTheDay()
        return NotchCard(padding: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text("THOUGHT OF THE DAY")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(NotchTheme.tertiaryText)
                Text(quote.text)
                    .font(.system(size: 11.5, weight: .medium))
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
        return NotchCard(padding: 8) {
            HStack(spacing: 6) {
                Image(systemName: "sun.max.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(Color(hex: "#FFD60A"))
                Text(message)
                    .font(.system(size: 11, weight: .medium))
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
