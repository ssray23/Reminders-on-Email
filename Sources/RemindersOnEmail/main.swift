import Foundation
import EventKit

// MARK: - Reminders on Email — Entry Point
//
// A macOS command-line tool that:
// 1. Reads reminders from the "Credit Cards" list in Apple Reminders
// 2. Filters for reminders due today
// 3. Sends a beautifully formatted HTML email via Gmail SMTP
//
// Usage:
//   reminders-on-email              # Normal run — fetch & email
//   reminders-on-email --dry-run    # Preview what would be sent (no email)
//   reminders-on-email --list-only  # Just list available reminder lists

// Parse command-line arguments
let arguments = CommandLine.arguments
let isDryRun = arguments.contains("--dry-run")
let isListOnly = arguments.contains("--list-only")

func log(_ message: String) {
    let formatter = DateFormatter()
    formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
    let timestamp = formatter.string(from: Date())
    print("[\(timestamp)] \(message)")
}

// Main async task
Task {
    do {
        // ── Step 1: Load Configuration ──────────────────────────────
        log("📂 Loading configuration...")
        let config = try AppConfig.load()
        let listsDesc = config.targetLists?.joined(separator: ", ") ?? "ALL lists"
        log("✅ Config loaded (monitoring: [\(listsDesc)], recipient: \(config.recipientEmail))")

        // ── Step 2: Request Reminders Access ────────────────────────
        log("🔐 Requesting Reminders access...")
        let fetcher = RemindersFetcher()
        let granted = try await fetcher.requestAccess()

        guard granted else {
            throw AppError.accessDenied
        }
        log("✅ Reminders access granted")

        // ── Step 2.5: List-only mode ────────────────────────────────
        if isListOnly {
            let lists = fetcher.availableLists()
            log("📋 Available Reminder Lists:")
            for list in lists {
                print("   • \(list.name) (Theme color: \(list.colorHex))")
            }
            exit(0)
        }

        // ── Step 3: Fetch Today's Reminders ─────────────────────────
        log("📋 Fetching reminders due today from \(listsDesc)...")
        let reminders = try await fetcher.fetchTodaysReminders(listNames: config.targetLists)

        if reminders.isEmpty {
            log("✅ No reminders due today in \(listsDesc). Nothing to send.")
            exit(0)
        }

        log("📌 Found \(reminders.count) reminder(s) due today:")
        for (i, reminder) in reminders.enumerated() {
            let timeStr = reminder.formattedDueTime ?? "no specific time"
            let priorityStr = reminder.priority != .none ? " [\(reminder.priority.rawValue)]" : ""
            print("   \(i + 1). [\(reminder.listName)] \(reminder.title) — \(timeStr)\(priorityStr)")
        }

        // ── Step 4: Compose & Send Email(s) ────────────────────────
        let sender = EmailSender(config: config)

        if config.sendSeparateEmails {
            // Group reminders by list and send a dedicated themed email per list
            let grouped = Dictionary(grouping: reminders, by: { $0.listName })
            let orderedLists = Array(Set(reminders.map { $0.listName })).sorted()

            log("📧 Sending separate emails for \(orderedLists.count) list(s)...")

            for listName in orderedLists {
                guard let listReminders = grouped[listName], !listReminders.isEmpty else { continue }
                let subject = EmailComposer.subject(reminders: listReminders)
                let htmlBody = EmailComposer.htmlBody(reminders: listReminders)
                let plainText = EmailComposer.plainTextBody(reminders: listReminders)

                if isDryRun {
                    log("🏃 DRY RUN — [\(listName)] Email preview:")
                    print("\n═══ SUBJECT (\(listName)) ═══")
                    print(subject)
                    print("\n═══ PLAIN TEXT ═══")
                    print(plainText)
                } else {
                    log("📤 Sending \"\(listName)\" email (\(listReminders.count) reminder(s)) to \(config.recipientEmail)...")
                    try await sender.send(subject: subject, htmlBody: htmlBody, plainTextBody: plainText)
                    log("✅ \"\(listName)\" email sent successfully!")
                }
            }
        } else {
            // Send single consolidated digest
            log("✉️  Composing unified digest email...")
            let subject = EmailComposer.subject(reminders: reminders)
            let htmlBody = EmailComposer.htmlBody(reminders: reminders)
            let plainText = EmailComposer.plainTextBody(reminders: reminders)

            if isDryRun {
                log("🏃 DRY RUN — Unified email preview:")
                print("\n═══ SUBJECT ═══")
                print(subject)
                print("\n═══ PLAIN TEXT ═══")
                print(plainText)
            } else {
                log("📤 Sending unified email to \(config.recipientEmail)...")
                try await sender.send(subject: subject, htmlBody: htmlBody, plainTextBody: plainText)
                log("✅ Unified email sent successfully to \(config.recipientEmail)!")
            }
        }

        exit(0)
    } catch {
        log("❌ \(error.localizedDescription)")
        exit(1)
    }
}

// Keep the run loop alive for async operations
dispatchMain()
