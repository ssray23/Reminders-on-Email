import CoreGraphics
import Foundation

// MARK: - ReminderItem

/// A simplified representation of an EKReminder for email formatting with theme support.
struct ReminderItem {
    let title: String
    let dueDate: Date?
    let notes: String?
    let priority: ReminderPriority
    let url: URL?
    let listName: String
    let listColorHex: String

    /// Formatted due time string (e.g., "7:00 am") or nil if no specific time.
    var formattedDueTime: String? {
        guard let dueDate = dueDate else { return nil }
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: dueDate)
    }

    /// Icon corresponding to the list type
    var listIcon: String {
        let lower = listName.lowercased()
        if lower.contains("card") || lower.contains("credit") || lower.contains("bank") || lower.contains("bill") {
            return "💳"
        } else if lower.contains("shop") || lower.contains("grocer") || lower.contains("buy") || lower.contains("market") {
            return "🧺"
        } else if lower.contains("suddha") || lower.contains("person") || lower.contains("today") || lower.contains("work") {
            return "☀️"
        } else if lower.contains("recipe") || lower.contains("cook") || lower.contains("food") {
            return "🍳"
        } else {
            return "📝"
        }
    }

    /// A soft pastel background color derived from the list theme color (blended with white)
    var listPastelBgHex: String {
        return ColorHelper.blendWithWhite(hex: listColorHex, weight: 0.12)
    }

    /// A slightly more saturated background for the list pill badge
    var listBadgeBgHex: String {
        return ColorHelper.blendWithWhite(hex: listColorHex, weight: 0.22)
    }
}

// MARK: - ColorHelper

struct ColorHelper {
    /// Converts hex string #RRGGBB blended with white at given weight (0.0 = pure white, 1.0 = pure color)
    static func blendWithWhite(hex: String, weight: Double = 0.12) -> String {
        var cString = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if cString.hasPrefix("#") { cString.remove(at: cString.startIndex) }
        guard cString.count == 6, let rgbValue = UInt64(cString, radix: 16) else {
            return "#f1f5f9"
        }
        let r = Double((rgbValue & 0xFF0000) >> 16)
        let g = Double((rgbValue & 0x00FF00) >> 8)
        let b = Double(rgbValue & 0x0000FF)

        let blendedR = Int(r * weight + 255.0 * (1.0 - weight))
        let blendedG = Int(g * weight + 255.0 * (1.0 - weight))
        let blendedB = Int(b * weight + 255.0 * (1.0 - weight))
        return String(format: "#%02X%02X%02X", max(0, min(255, blendedR)), max(0, min(255, blendedG)), max(0, min(255, blendedB)))
    }

    /// Blends hex with black to create dark gradient stops for header
    static func blendWithBlack(hex: String, weight: Double = 0.35) -> String {
        var cString = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if cString.hasPrefix("#") { cString.remove(at: cString.startIndex) }
        guard cString.count == 6, let rgbValue = UInt64(cString, radix: 16) else {
            return "#1a1a2e"
        }
        let r = Double((rgbValue & 0xFF0000) >> 16)
        let g = Double((rgbValue & 0x00FF00) >> 8)
        let b = Double(rgbValue & 0x0000FF)

        let blendedR = Int(r * weight)
        let blendedG = Int(g * weight)
        let blendedB = Int(b * weight)
        return String(format: "#%02X%02X%02X", max(0, min(255, blendedR)), max(0, min(255, blendedG)), max(0, min(255, blendedB)))
    }
}

// MARK: - ReminderPriority

/// Maps EKReminder integer priorities to a human-readable enum.
/// Apple's EKReminder priority mapping:
///   0 = None, 1-4 = High, 5 = Medium, 6-9 = Low
enum ReminderPriority: String {
    case none = "None"
    case low = "Low"
    case medium = "Medium"
    case high = "High"

    init(from ekPriority: Int) {
        switch ekPriority {
        case 1...4: self = .high
        case 5: self = .medium
        case 6...9: self = .low
        default: self = .none
        }
    }

    /// Emoji badge for the priority level.
    var emoji: String {
        switch self {
        case .high: return "🔴"
        case .medium: return "🟡"
        case .low: return "🔵"
        case .none: return ""
        }
    }

    /// CSS color for the priority badge in the HTML email.
    var badgeColor: String {
        switch self {
        case .high: return "#e53e3e"
        case .medium: return "#d69e2e"
        case .low: return "#3182ce"
        case .none: return "#a0aec0"
        }
    }

    /// CSS background color for the priority badge.
    var badgeBgColor: String {
        switch self {
        case .high: return "#fed7d7"
        case .medium: return "#fefcbf"
        case .low: return "#bee3f8"
        case .none: return "#edf2f7"
        }
    }

    /// Border color for the reminder card.
    var borderColor: String {
        switch self {
        case .high: return "#e53e3e"
        case .medium: return "#d69e2e"
        case .low: return "#3182ce"
        case .none: return "#a0aec0"
        }
    }
}

// MARK: - AppError

/// Custom errors for the application.
enum AppError: LocalizedError {
    case accessDenied
    case listNotFound(String)
    case fetchFailed
    case configMissing(String)
    case emailSendFailed(String)

    var errorDescription: String? {
        switch self {
        case .accessDenied:
            return "Reminders access was denied. Please grant access in System Settings → Privacy & Security → Reminders."
        case .listNotFound(let name):
            return "Could not find a Reminders list named '\(name)'. Available lists will be printed below."
        case .fetchFailed:
            return "Failed to fetch reminders from EventKit."
        case .configMissing(let path):
            return "Config file not found at \(path). A template has been created — please fill in your Gmail App Password."
        case .emailSendFailed(let reason):
            return "Failed to send email: \(reason)"
        }
    }
}
