// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "HingeCopilot",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "HingeCopilot",
            targets: ["HingeCopilot"]
        )
    ],
    dependencies: [
        // Add any external dependencies here if needed
    ],
    targets: [
        .executableTarget(
            name: "HingeCopilot",
            dependencies: [],
            path: ".",
            exclude: [
                "README.md",
                "Info.plist"
            ],
            sources: [
                "HingeCopilotApp.swift",
                "ContentView.swift",
                "Models",
                "Services",
                "Utilities",
                "Views"
            ]
        )
    ]
)
