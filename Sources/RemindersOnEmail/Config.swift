import Foundation

// MARK: - AppConfig

/// Configuration loaded from ~/.reminders-on-email.json
struct AppConfig: Codable {
    let gmailAddress: String
    let appPassword: String
    let recipientEmail: String
    let reminderListName: String?
    let reminderLists: [String]?
    let separateEmailsPerList: Bool?

    /// Whether to send a separate email per list or a single unified digest (default: true).
    var sendSeparateEmails: Bool {
        return separateEmailsPerList ?? true
    }

    /// Resolves which lists to fetch. If nil, fetches from ALL lists.
    var targetLists: [String]? {
        if let lists = reminderLists, !lists.isEmpty {
            if lists.contains(where: { $0.lowercased() == "all" || $0 == "*" }) {
                return nil // all lists
            }
            return lists
        }
        if let single = reminderListName, !single.isEmpty {
            if single.lowercased() == "all" || single == "*" {
                return nil // all lists
            }
            return [single]
        }
        return nil // default: all lists
    }

    /// Default path to the configuration file.
    static var defaultPath: String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return "\(home)/.reminders-on-email.json"
    }

    /// Loads config from disk, or creates a template if it doesn't exist.
    static func load(from path: String? = nil) throws -> AppConfig {
        let configPath = path ?? defaultPath
        let fileURL = URL(fileURLWithPath: configPath)

        guard FileManager.default.fileExists(atPath: configPath) else {
            // Create a template config file
            let template = AppConfig(
                gmailAddress: "your-email@gmail.com",
                appPassword: "your-16-char-app-password",
                recipientEmail: "your-email@gmail.com",
                reminderListName: nil,
                reminderLists: ["all"],
                separateEmailsPerList: true
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(template)
            try data.write(to: fileURL)

            throw AppError.configMissing(configPath)
        }

        let data = try Data(contentsOf: fileURL)
        let decoder = JSONDecoder()
        return try decoder.decode(AppConfig.self, from: data)
    }
}
