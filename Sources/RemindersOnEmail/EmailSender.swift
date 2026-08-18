import Foundation
import SwiftSMTP

// MARK: - EmailSender

/// Sends emails via Gmail SMTP using SwiftSMTP.
struct EmailSender {
    private let config: AppConfig

    init(config: AppConfig) {
        self.config = config
    }

    /// Sends a formatted email with the given subject, HTML body, and plain-text fallback.
    func send(subject: String, htmlBody: String, plainTextBody: String) async throws {
        // Configure SMTP connection
        // Using default auth methods (empty array) lets SwiftSMTP auto-negotiate
        // with Gmail's EHLO response. Port 587 + requireSTARTTLS is the standard
        // Gmail SMTP configuration.
        let smtp = SMTP(
            hostname: "smtp.gmail.com",
            email: config.gmailAddress,
            password: config.appPassword,
            port: 587,
            tlsMode: .requireSTARTTLS,
            timeout: 30
        )

        // Set up sender and recipient
        let from = Mail.User(name: "Reminders on Email", email: config.gmailAddress)
        let to = Mail.User(name: "Suddhasatta Ray", email: config.recipientEmail)

        // Create HTML attachment (this is how SwiftSMTP handles HTML bodies)
        let htmlAttachment = Attachment(
            htmlContent: htmlBody
        )

        // Build the mail
        let mail = Mail(
            from: from,
            to: [to],
            subject: subject,
            text: plainTextBody,
            attachments: [htmlAttachment]
        )

        // Send asynchronously (bridging completion handler → async)
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            smtp.send(mail) { error in
                if let error = error {
                    // Extract the full description from SMTPError if available
                    let description: String
                    if let smtpError = error as? SMTPError {
                        description = smtpError.description
                    } else {
                        description = "\(error)"
                    }
                    continuation.resume(throwing: AppError.emailSendFailed(description))
                } else {
                    continuation.resume()
                }
            }
        }
    }
}
