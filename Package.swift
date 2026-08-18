// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RemindersOnEmail",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/Kitura/Swift-SMTP", from: "5.1.0"),
    ],
    targets: [
        .executableTarget(
            name: "RemindersOnEmail",
            dependencies: [
                .product(name: "SwiftSMTP", package: "Swift-SMTP"),
            ],
            path: "Sources/RemindersOnEmail"
        ),
    ]
)
