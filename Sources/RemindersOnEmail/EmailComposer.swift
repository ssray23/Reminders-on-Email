import Foundation

// MARK: - EmailComposer

/// Builds beautifully formatted HTML and plain-text email content with Apple Reminders theme matching.
struct EmailComposer {

    /// Returns a British formatted date string with ordinal suffix (e.g., "18th August 2026" or "Tuesday, 18th August 2026").
    static func britishDate(from date: Date = Date(), includeDayOfWeek: Bool = false, includeYear: Bool = true) -> String {
        let cal = Calendar.current
        let day = cal.component(.day, from: date)
        let monthFormatter = DateFormatter()
        monthFormatter.dateFormat = "MMMM"
        let month = monthFormatter.string(from: date)

        let suffix: String
        switch day {
        case 11, 12, 13:
            suffix = "th"
        default:
            switch day % 10 {
            case 1: suffix = "st"
            case 2: suffix = "nd"
            case 3: suffix = "rd"
            default: suffix = "th"
            }
        }

        let dayWithSuffix = "\(day)\(suffix)"
        let year = cal.component(.year, from: date)
        let datePart = includeYear ? "\(dayWithSuffix) \(month) \(year)" : "\(dayWithSuffix) \(month)"

        if includeDayOfWeek {
            let weekdayFormatter = DateFormatter()
            weekdayFormatter.dateFormat = "EEEE"
            let weekday = weekdayFormatter.string(from: date)
            return "\(weekday), \(datePart)"
        }
        return datePart
    }

    /// Generates the email subject line based on list count and reminders.
    static func subject(reminders: [ReminderItem]) -> String {
        let dateStr = britishDate(includeDayOfWeek: false, includeYear: true)
        let count = reminders.count
        let uniqueLists = Array(Set(reminders.map { $0.listName }))

        if uniqueLists.count == 1, let firstItem = reminders.first {
            let listName = firstItem.listName
            let icon = firstItem.listIcon
            return "\(icon) \(count) \(listName) Reminder\(count == 1 ? "" : "s") Due — \(dateStr)"
        } else {
            return "📌 \(count) Reminders Due (\(uniqueLists.count) Lists) — \(dateStr)"
        }
    }

    /// Generates a beautifully formatted HTML email body with matched Reminders themes.
    static func htmlBody(reminders: [ReminderItem]) -> String {
        let dateStr = britishDate(includeDayOfWeek: true, includeYear: true)
        let uniqueLists = Array(Set(reminders.map { $0.listName }))

        // Dynamic Header theming
        let headerIcon: String
        let headerTitle: String
        let headerGradient: String

        if uniqueLists.count == 1, let firstItem = reminders.first {
            headerIcon = firstItem.listIcon
            headerTitle = "\(firstItem.listName) Reminders"
            let darkStop1 = ColorHelper.blendWithBlack(hex: firstItem.listColorHex, weight: 0.35)
            let darkStop2 = ColorHelper.blendWithBlack(hex: firstItem.listColorHex, weight: 0.20)
            headerGradient = "linear-gradient(135deg, \(darkStop1) 0%, \(darkStop2) 100%)"
        } else {
            headerIcon = "📋"
            headerTitle = "Daily Reminders"
            headerGradient = "linear-gradient(135deg, #1a1a2e 0%, #16213e 50%, #0f3460 100%)"
        }

        var reminderCards = ""
        for (index, reminder) in reminders.enumerated() {
            reminderCards += buildReminderCard(reminder: reminder, index: index)
        }

        let listsText = uniqueLists.joined(separator: ", ")

        return """
        <!DOCTYPE html>
        <html lang="en">
        <head>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <title>\(headerTitle)</title>
            <style>
                .main-shadow {
                    box-shadow: 0 12px 36px rgba(0, 0, 0, 0.18) !important;
                    -webkit-box-shadow: 0 12px 36px rgba(0, 0, 0, 0.18) !important;
                }
            </style>
        </head>
        <body style="margin: 0; padding: 0; background-color: #f0f2f5; font-family: Helvetica, Arial, sans-serif; -webkit-font-smoothing: antialiased;">
            <!-- Wrapper -->
            <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background-color: #f0f2f5; padding: 24px 0;">
                <tr>
                    <td align="center">
                        <!-- Main Container Wrapper for Shadow (cross-client compatible with Gmail) -->
                        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width: 604px; width: 100%; border-radius: 18px; background-color: #cbd5e1; box-shadow: 0 12px 36px rgba(0, 0, 0, 0.18); -webkit-box-shadow: 0 12px 36px rgba(0, 0, 0, 0.18);">
                            <tr>
                                <td style="padding: 0 4px 6px 0; border-radius: 18px;">
                                    <!-- Main Container -->
                                    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="width: 100%; background-color: #ffffff; border-radius: 16px; overflow: hidden; border: 1px solid #000000;">

                            <!-- Header -->
                            <tr>
                                <td style="background: \(headerGradient); padding: 36px 32px 28px; text-align: center;">
                                    <div style="font-size: 48px; margin-bottom: 12px;">\(headerIcon)</div>
                                    <h1 style="color: #ffffff; font-size: 22px; font-weight: 700; margin: 0 0 6px; letter-spacing: -0.3px;">\(headerTitle)</h1>
                                    <p style="color: #cbd5e1; font-size: 14px; margin: 0; font-weight: 400;">\(dateStr)</p>
                                </td>
                            </tr>

                            <!-- Summary Bar -->
                            <tr>
                                <td style="background-color: #f8fafc; padding: 14px 32px; border-bottom: 1px solid #000000; border-top: 1px solid #000000;">
                                    <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
                                        <tr>
                                            <td style="color: #475569; font-size: 13px; font-weight: 600;">
                                                📌 \(reminders.count) reminder\(reminders.count == 1 ? "" : "s") due today
                                            </td>
                                            <td align="right" style="color: #94a3b8; font-size: 12px;">
                                                \(formattedCurrentTime())
                                            </td>
                                        </tr>
                                    </table>
                                </td>
                            </tr>

                            <!-- Reminder Cards -->
                            <tr>
                                <td style="padding: 24px 32px 8px;">
                                    \(reminderCards)
                                </td>
                            </tr>

                            <!-- Footer -->
                            <tr>
                                <td style="padding: 20px 32px 28px; text-align: center; border-top: 1px solid #000000; background-color: #f8fafc;">
                                    <p style="color: #64748b; font-size: 11px; margin: 0 0 4px; font-weight: 600; text-transform: uppercase; letter-spacing: 0.5px;">Reminders on Email</p>
                                    <p style="color: #94a3b8; font-size: 11px; margin: 0;">Automated reminder from your macOS • \(listsText)</p>
                                </td>
                            </tr>

                        </table>
                                </td>
                            </tr>
                        </table>
                    </td>
                </tr>
            </table>
        </body>
        </html>
        """
    }

    /// Generates a plain-text fallback email body.
    static func plainTextBody(reminders: [ReminderItem]) -> String {
        let dateStr = britishDate(includeDayOfWeek: true, includeYear: true)

        var text = """
        📋 REMINDERS DUE TODAY
        \(dateStr)
        ═══════════════════════════════════════

        """

        for (index, reminder) in reminders.enumerated() {
            text += "\n\(index + 1). [\(reminder.listName)] \(reminder.title)\n"

            if let time = reminder.formattedDueTime {
                text += "   ⏰ Due: \(time)\n"
            }

            if reminder.priority != .none {
                text += "   \(reminder.priority.emoji) Priority: \(reminder.priority.rawValue)\n"
            }

            if let notes = reminder.notes, !notes.isEmpty {
                text += "   📝 \(notes)\n"
            }

            if let url = reminder.url {
                text += "   🔗 \(url.absoluteString)\n"
            }

            text += "   ───────────────────────────────\n"
        }

        text += "\n— Reminders on Email (macOS)\n"
        return text
    }

    // MARK: - Private Helpers

    /// Builds an HTML card for a single reminder themed to its specific list.
    private static func buildReminderCard(reminder: ReminderItem, index: Int) -> String {
        let number = index + 1
        let listColor = reminder.listColorHex
        let cardBg = reminder.listPastelBgHex
        let badgeBg = reminder.listBadgeBgHex

        var timeRow = ""
        if let time = reminder.formattedDueTime {
            timeRow = """
                                        <tr>
                                            <td style="padding: 0 0 8px;">
                                                <span style="color: #475569; font-size: 13px;">⏰ Due at <strong>\(time)</strong></span>
                                            </td>
                                        </tr>
            """
        }

        var priorityBadge = ""
        if reminder.priority != .none {
            priorityBadge = """
                <span style="display: inline-block; background: \(reminder.priority.badgeBgColor); color: \(reminder.priority.badgeColor); font-size: 11px; font-weight: 700; padding: 3px 8px; border-radius: 12px; text-transform: uppercase; letter-spacing: 0.3px; margin-right: 6px;">\(reminder.priority.emoji) \(reminder.priority.rawValue)</span>
            """
        }

        let listBadge = """
            <span style="display: inline-block; background: \(badgeBg); color: #1e293b; font-size: 11px; font-weight: 700; padding: 3px 9px; border-radius: 12px; text-transform: uppercase; letter-spacing: 0.3px; border: 1px solid \(listColor);">\(reminder.listIcon) \(escapeHTML(reminder.listName))</span>
        """

        var notesRow = ""
        if let notes = reminder.notes, !notes.isEmpty {
            let escapedNotes = notes
                .replacingOccurrences(of: "&", with: "&amp;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
                .replacingOccurrences(of: "\n", with: "<br>")
            notesRow = """
                                        <tr>
                                            <td style="padding: 0 0 8px;">
                                                <div style="background: #ffffff; border: 1px solid #e2e8f0; border-radius: 8px; padding: 12px 14px; color: #475569; font-size: 13px; line-height: 1.5;">
                                                    \(escapedNotes)
                                                </div>
                                            </td>
                                        </tr>
            """
        }

        var urlRow = ""
        if let url = reminder.url {
            urlRow = """
                                        <tr>
                                            <td style="padding: 0 0 4px;">
                                                <a href="\(url.absoluteString)" style="color: #2563eb; font-size: 13px; text-decoration: none;">🔗 \(url.absoluteString)</a>
                                            </td>
                                        </tr>
            """
        }

        return """
                                    <!-- Reminder Card \(number) -->
                                    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin-bottom: 16px; border-radius: 10px; border: 1px solid #000000; border-left: 5px solid \(listColor); overflow: hidden; background-color: \(cardBg);">
                                        <tr>
                                            <td style="padding: 16px 18px; background-color: \(cardBg);">
                                                <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
                                                    <tr>
                                                        <td style="padding: 0 0 8px;">
                                                            <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
                                                                <tr>
                                                                    <td style="vertical-align: middle;">
                                                                        <span style="color: #0f172a; font-size: 16px; font-weight: 700;">\(escapeHTML(reminder.title))</span>
                                                                    </td>
                                                                    <td align="right" style="vertical-align: middle; white-space: nowrap;">
                                                                        \(priorityBadge)\(listBadge)
                                                                    </td>
                                                                </tr>
                                                            </table>
                                                        </td>
                                                    </tr>
                                                    \(timeRow)
                                                    \(notesRow)
                                                    \(urlRow)
                                                </table>
                                            </td>
                                        </tr>
                                    </table>

        """
    }

    /// Returns the current time formatted as "7:00 am".
    private static func formattedCurrentTime() -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: Date())
    }

    /// Escapes HTML special characters.
    private static func escapeHTML(_ text: String) -> String {
        return text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}
