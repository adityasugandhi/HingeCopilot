import Foundation

class Logger {
    static let shared = Logger()

    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter
    }()

    private init() {}

    // MARK: - Log Levels

    enum LogLevel: String {
        case debug = "DEBUG"
        case info = "INFO"
        case warning = "WARNING"
        case error = "ERROR"
    }

    // MARK: - Log Methods

    func log(_ message: String, level: LogLevel = .info, emoji: String = "ℹ️") {
        let timestamp = dateFormatter.string(from: Date())
        let logMessage = "\(emoji) [\(timestamp)] [\(level.rawValue)] \(message)"
        print(logMessage)
    }

    func debug(_ message: String, emoji: String = "🐛") {
        log(message, level: .debug, emoji: emoji)
    }

    func info(_ message: String, emoji: String = "ℹ️") {
        log(message, level: .info, emoji: emoji)
    }

    func warning(_ message: String, emoji: String = "⚠️") {
        log(message, level: .warning, emoji: emoji)
    }

    func error(_ message: String, emoji: String = "❌") {
        log(message, level: .error, emoji: emoji)
    }

    // MARK: - Section Separators

    func separator() {
        print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
    }

    func section(_ title: String, emoji: String = "📦") {
        separator()
        print("\(emoji) \(title)")
        separator()
    }

    // MARK: - Pretty Print

    func prettyPrint(_ object: Any, title: String? = nil) {
        if let title = title {
            section(title, emoji: "📋")
        }
        dump(object)
        separator()
    }
}
