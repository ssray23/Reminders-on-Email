# 📋 Reminders on Email (macOS)

A native Swift macOS command-line tool that automatically reads your **Apple Reminders** across all your lists (or configured lists), finds all reminders due today (including active/overdue items), and emails a **dedicated, beautifully themed HTML summary for each list** to your inbox every morning at **5:30 AM**.

## What It Does

Every morning at **5:30 AM**, this tool automatically:

1. Connects to Apple Reminders via EventKit across your lists (**Cards**, **Shop**, **Suddha**, **Recipes**, etc.)
2. Finds all reminders due today (including active items)
3. Groups reminders by list and builds custom-themed HTML emails matching each list's native colors and icons
4. Formats dates in British style (e.g. `18th August 2026` / `Tuesday, 18th August 2026`)
5. Sends a dedicated email digest for each list with active items via Gmail SMTP (STARTTLS)

If a list has no reminders due today, no email is sent for that list. If no lists have reminders, it exits silently.

## How It Works

```
┌─────────────────────┐
│  macOS LaunchAgent   │──── Triggers daily at 5:30 AM
└─────────┬───────────┘
          ▼
┌─────────────────────┐
│  EventKit            │──── Reads "Cards" list from Apple Reminders
│  (RemindersFetcher)  │     Filters for incomplete reminders due today
└─────────┬───────────┘
          ▼
┌─────────────────────┐
│  EmailComposer       │──── Builds an HTML email with:
│                      │     • Reminder title & due time
│                      │     • Notes, priority badge, URL
│                      │     • Helvetica font, card layout
└─────────┬───────────┘
          ▼
┌─────────────────────┐
│  SwiftSMTP           │──── Sends via smtp.gmail.com:587 (STARTTLS)
│  (EmailSender)       │     Using Gmail App Password
└─────────┬───────────┘
          ▼
      📧 Inbox
```

## Project Structure

```
Reminders on Email/
├── Package.swift                          # SPM manifest with Swift-SMTP dependency
├── install.sh                             # One-command build + install script
├── README.md
├── LaunchAgent/
│   └── com.suddharay.reminders-on-email.plist   # Daily 5:30 AM schedule
└── Sources/RemindersOnEmail/
    ├── main.swift                         # Entry point — orchestrates the flow
    ├── Config.swift                       # Loads credentials from ~/.reminders-on-email.json
    ├── Models.swift                       # ReminderItem, Priority, AppError
    ├── RemindersFetcher.swift             # EventKit integration
    ├── EmailComposer.swift                # HTML email template builder
    └── EmailSender.swift                  # Gmail SMTP sender
```

## Prerequisites

- **macOS 14+** (Sonoma or later)
- **Swift 5.9+** (included with Xcode 15+)
- **Gmail account** with [2-Step Verification](https://myaccount.google.com/security) enabled
- **Gmail App Password** — generate one at [App Passwords](https://myaccount.google.com/apppasswords)

## Installation

### Quick Install

```bash
chmod +x install.sh
./install.sh
```

This will:
1. Build the project in release mode
2. Install the binary to `~/.local/bin/reminders-on-email`
3. Set up a LaunchAgent for daily 5:30 AM execution
4. Trigger the macOS Reminders permission prompt

### Manual Install

```bash
# Build
swift build -c release

# Copy binary
mkdir -p ~/.local/bin
cp "$(swift build -c release --show-bin-path)/RemindersOnEmail" ~/.local/bin/reminders-on-email

# Set up LaunchAgent (see install.sh for full steps)
```

## Configuration

The app reads its config from `~/.reminders-on-email.json`:

```json
{
    "gmailAddress": "your-email@gmail.com",
    "appPassword": "xxxx xxxx xxxx xxxx",
    "recipientEmail": "your-email@gmail.com",
    "reminderLists": ["all"]
}
```

| Field | Description |
|:------|:------------|
| `gmailAddress` | Your Gmail address (used as SMTP login and sender) |
| `appPassword` | 16-character Gmail App Password (**include spaces**) |
| `recipientEmail` | Where to send the digest email |
| `reminderLists` | Array of lists to monitor (e.g. `["Cards", "Shop"]`), or `["all"]` for all lists |
| `reminderListName` | (Optional) Single list name for backwards compatibility |

### List Theme Matching 🎨

The email dynamically matches the colors and icons of your lists in the Apple Reminders app:
- **☀️ Suddha** (`#83D754` Green)
- **🧺 Shop** (`#FFCC00` Yellow)
- **💳 Cards** (`#AC7F5E` Warm Taupe/Brown)
- **🍳 Recipes** (`#0088FF` Blue)

Each reminder card receives:
- A matching colored accent border (5px left strip)
- A soft pastel background fill tinted to the list's color
- A list pill badge with the list's icon and name


## Usage

```bash
# Send the email now
~/.local/bin/reminders-on-email

# Preview without sending (dry run)
~/.local/bin/reminders-on-email --dry-run

# List all available Reminder lists
~/.local/bin/reminders-on-email --list-only
```

## Installed Locations

| What | Path |
|:-----|:-----|
| Binary | `~/.local/bin/reminders-on-email` |
| Config | `~/.reminders-on-email.json` |
| LaunchAgent | `~/Library/LaunchAgents/com.suddharay.reminders-on-email.plist` |
| Logs | `~/Library/Logs/RemindersOnEmail/` |

## Managing the Schedule

```bash
# Check status
launchctl print gui/$(id -u)/com.suddharay.reminders-on-email

# Stop the daily schedule
launchctl bootout gui/$(id -u)/com.suddharay.reminders-on-email

# Restart the daily schedule
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.suddharay.reminders-on-email.plist

# View logs from the last run
cat ~/Library/Logs/RemindersOnEmail/stdout.log
```

## Permissions

On first run, macOS will prompt you to grant **Reminders access**. If you accidentally deny it, re-enable it in:

**System Settings → Privacy & Security → Reminders**

## Dependencies

- [Swift-SMTP](https://github.com/Kitura/Swift-SMTP) (v5.1+) — SMTP client for sending emails via Gmail
