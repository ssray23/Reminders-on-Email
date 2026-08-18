import CoreGraphics
import EventKit
import Foundation

// MARK: - CGColor Hex Extension

extension CGColor {
    var hexString: String {
        guard let components = self.components else { return "#3b82f6" }
        if components.count >= 3 {
            let r = Int(round(components[0] * 255.0))
            let g = Int(round(components[1] * 255.0))
            let b = Int(round(components[2] * 255.0))
            return String(format: "#%02X%02X%02X", max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)))
        } else if components.count >= 1 {
            let gray = Int(round(components[0] * 255.0))
            return String(format: "#%02X%02X%02X", max(0, min(255, gray)), max(0, min(255, gray)), max(0, min(255, gray)))
        }
        return "#3b82f6"
    }
}

// MARK: - RemindersFetcher

/// Fetches reminders from Apple's Reminders app using EventKit.
class RemindersFetcher {
    private let eventStore = EKEventStore()

    /// Requests full access to Reminders. Returns true if granted.
    func requestAccess() async throws -> Bool {
        return try await eventStore.requestFullAccessToReminders()
    }

    /// Lists all available reminder list names with their theme colors.
    func availableLists() -> [(name: String, colorHex: String)] {
        return eventStore.calendars(for: .reminder).map { cal in
            (name: cal.title, colorHex: cal.cgColor?.hexString ?? "#3b82f6")
        }
    }

    /// Fetches incomplete reminders due today from the specified lists (or all lists if listNames is nil).
    func fetchTodaysReminders(listNames: [String]? = nil) async throws -> [ReminderItem] {
        let calendars = eventStore.calendars(for: .reminder)

        let targetCalendars: [EKCalendar]
        if let listNames = listNames, !listNames.isEmpty {
            targetCalendars = calendars.filter { cal in
                listNames.contains(where: { $0.caseInsensitiveCompare(cal.title) == .orderedSame })
            }
            if targetCalendars.isEmpty {
                let available = calendars.map { $0.title }.joined(separator: ", ")
                print("📋 Available lists: \(available)")
                throw AppError.listNotFound(listNames.joined(separator: ", "))
            }
        } else {
            // Fetch from all lists
            targetCalendars = calendars
        }

        // Build a map of calendar ID -> color hex
        var calendarColors: [String: String] = [:]
        for cal in targetCalendars {
            calendarColors[cal.calendarIdentifier] = cal.cgColor?.hexString ?? "#3b82f6"
        }

        // Create date range for today (start of day → end of day)
        let now = Date()
        let cal = Calendar.current
        let startOfDay = cal.startOfDay(for: now)
        guard let endOfDay = cal.date(byAdding: .day, value: 1, to: startOfDay) else {
            throw AppError.fetchFailed
        }

        // Build predicate for incomplete reminders due on or before today (includes overdue items)
        let predicate = eventStore.predicateForIncompleteReminders(
            withDueDateStarting: nil,
            ending: endOfDay,
            calendars: targetCalendars
        )

        // Fetch reminders (bridging completion handler to async)
        let ekReminders: [EKReminder] = try await withCheckedThrowingContinuation { continuation in
            eventStore.fetchReminders(matching: predicate) { reminders in
                if let reminders = reminders {
                    continuation.resume(returning: reminders)
                } else {
                    continuation.resume(throwing: AppError.fetchFailed)
                }
            }
        }

        // Convert EKReminder → ReminderItem with theme data
        return ekReminders.map { reminder in
            var dueDate: Date? = nil
            if let components = reminder.dueDateComponents {
                dueDate = cal.date(from: components)
            }

            let listTitle = reminder.calendar?.title ?? "Reminders"
            let listColor = reminder.calendar?.cgColor?.hexString ?? calendarColors[reminder.calendar?.calendarIdentifier ?? ""] ?? "#3b82f6"

            return ReminderItem(
                title: reminder.title ?? "Untitled Reminder",
                dueDate: dueDate,
                notes: reminder.notes,
                priority: ReminderPriority(from: reminder.priority),
                url: reminder.url,
                listName: listTitle,
                listColorHex: listColor
            )
        }
        // Sort by due time (earliest first), reminders without time go last
        .sorted { a, b in
            switch (a.dueDate, b.dueDate) {
            case let (aDate?, bDate?): return aDate < bDate
            case (nil, _): return false
            case (_, nil): return true
            }
        }
    }
}
