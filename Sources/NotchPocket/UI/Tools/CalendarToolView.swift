import SwiftUI

struct CalendarToolView: View {
    @Bindable var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Calendar & Reminders")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                if appState.calendar.isEventsAuthorized {
                    Button {
                        appState.calendar.refreshIfAuthorized()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11))
                            .foregroundStyle(NotchTheme.secondaryText)
                    }
                    .buttonStyle(.plain)
                }
            }

            if !appState.calendar.isEventsAuthorized {
                NotchCard(padding: 18) {
                    VStack(spacing: 10) {
                        Image(systemName: "calendar.badge.clock")
                            .font(.system(size: 28))
                            .foregroundStyle(Color(hex: "#FF453A"))
                        Text("Connect macOS Calendar")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("Shows iCloud & Google Calendar events and Reminders from Apple Calendar.")
                            .font(.system(size: 11))
                            .foregroundStyle(NotchTheme.secondaryText)
                            .multilineTextAlignment(.center)
                        Button("Grant Access") {
                            appState.calendar.requestAccessAndRefresh()
                        }
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: "#FF453A")))
                        .buttonStyle(.plain)
                    }
                    .frame(maxWidth: .infinity)
                }
                Spacer()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("UPCOMING (7 DAYS)")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(NotchTheme.tertiaryText)

                        if appState.calendar.events.isEmpty {
                            NotchCard {
                                Text("No upcoming events this week.")
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(NotchTheme.secondaryText)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        } else {
                            ForEach(appState.calendar.events) { ev in
                                NotchCard(padding: 9) {
                                    HStack(spacing: 9) {
                                        RoundedRectangle(cornerRadius: 2)
                                            .fill(Color(hex: ev.colorHex))
                                            .frame(width: 3, height: 30)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(ev.title)
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundStyle(.white)
                                                .lineLimit(1)
                                            Text(formatEvent(ev))
                                                .font(.system(size: 10.5))
                                                .foregroundStyle(NotchTheme.secondaryText)
                                        }
                                        Spacer()
                                        Text(ev.calendarName)
                                            .font(.system(size: 9.5))
                                            .foregroundStyle(NotchTheme.tertiaryText)
                                    }
                                }
                            }
                        }

                        if !appState.calendar.reminders.isEmpty {
                            Text("REMINDERS")
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(NotchTheme.tertiaryText)
                                .padding(.top, 4)
                            ForEach(appState.calendar.reminders.prefix(6)) { rem in
                                HStack(spacing: 8) {
                                    Image(systemName: "circle")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color(hex: "#0A84FF"))
                                    Text(rem.title)
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(NotchTheme.primaryText)
                                        .lineLimit(1)
                                    Spacer()
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 8).fill(NotchTheme.cardBackground))
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .onAppear {
            appState.calendar.refreshIfAuthorized()
        }
    }

    private func formatEvent(_ ev: CalendarEventSummary) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = ev.isAllDay ? "EEE d MMM · All day" : "EEE d MMM · HH:mm"
        return fmt.string(from: ev.startDate)
    }
}
