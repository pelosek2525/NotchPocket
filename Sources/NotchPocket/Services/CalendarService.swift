import AppKit
import EventKit
import Foundation
import Observation

struct CalendarEventSummary: Identifiable, Equatable {
    let id: String
    let title: String
    let startDate: Date
    let endDate: Date
    let isAllDay: Bool
    let location: String?
    let calendarName: String
    let colorHex: String
}

struct ReminderSummary: Identifiable, Equatable {
    let id: String
    let title: String
    let dueDate: Date?
    let isCompleted: Bool
}

@MainActor
@Observable
final class CalendarService {
    private let store = EKEventStore()
    var events: [CalendarEventSummary] = []
    var reminders: [ReminderSummary] = []
    var eventAuthStatus: EKAuthorizationStatus = EKEventStore.authorizationStatus(for: .event)
    var reminderAuthStatus: EKAuthorizationStatus = EKEventStore.authorizationStatus(for: .reminder)

    var nextEvent: CalendarEventSummary? {
        let now = Date()
        return events.first { $0.endDate >= now }
    }

    var isEventsAuthorized: Bool {
        eventAuthStatus == .fullAccess
    }

    func requestAccessAndRefresh() {
        Task {
            do {
                _ = try await store.requestFullAccessToEvents()
                _ = try await store.requestFullAccessToReminders()
            } catch {
                // Gracefully keep unauthorized status
            }
            eventAuthStatus = EKEventStore.authorizationStatus(for: .event)
            reminderAuthStatus = EKEventStore.authorizationStatus(for: .reminder)
            loadEvents()
            loadReminders()
        }
    }

    func refreshIfAuthorized() {
        eventAuthStatus = EKEventStore.authorizationStatus(for: .event)
        reminderAuthStatus = EKEventStore.authorizationStatus(for: .reminder)
        if eventAuthStatus == .fullAccess {
            loadEvents()
        }
        if reminderAuthStatus == .fullAccess {
            loadReminders()
        }
    }

    private func loadEvents() {
        let storeRef = store
        Task.detached(priority: .utility) { [weak self] in
            let start = Calendar.current.startOfDay(for: Date())
            let end = Calendar.current.date(byAdding: .day, value: 7, to: start) ?? start.addingTimeInterval(7 * 86400)
            let predicate = storeRef.predicateForEvents(withStart: start, end: end, calendars: nil)
            let raw = storeRef.events(matching: predicate).sorted { $0.startDate < $1.startDate }
            let mapped = raw.prefix(30).map { ev in
                let hex = ev.calendar.color?.toHexString() ?? "#FF453A"
                return CalendarEventSummary(
                    id: ev.eventIdentifier ?? UUID().uuidString,
                    title: ev.title ?? "Untitled Event",
                    startDate: ev.startDate,
                    endDate: ev.endDate,
                    isAllDay: ev.isAllDay,
                    location: ev.location,
                    calendarName: ev.calendar.title,
                    colorHex: hex
                )
            }
            await MainActor.run {
                self?.events = mapped
            }
        }
    }

    private func loadReminders() {
        let predicate = store.predicateForIncompleteReminders(
            withDueDateStarting: nil,
            ending: nil,
            calendars: nil
        )
        store.fetchReminders(matching: predicate) { [weak self] items in
            let mapped = (items ?? []).prefix(20).map { rem in
                ReminderSummary(
                    id: rem.calendarItemIdentifier,
                    title: rem.title ?? "Untitled",
                    dueDate: rem.dueDateComponents?.date,
                    isCompleted: rem.isCompleted
                )
            }
            Task { @MainActor in
                self?.reminders = mapped
            }
        }
    }
}

private extension NSColor {
    func toHexString() -> String {
        guard let rgb = usingColorSpace(.deviceRGB) else { return "#FF453A" }
        let r = Int(round(rgb.redComponent * 255))
        let g = Int(round(rgb.greenComponent * 255))
        let b = Int(round(rgb.blueComponent * 255))
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}
