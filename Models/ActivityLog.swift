import Foundation

enum ActivityType {
    case info
    case success
    case warning
    case error
    case screenshot
    case ocrResult
    case llmThinking
    case llmResponse

    var emoji: String {
        switch self {
        case .info: return "ℹ️"
        case .success: return "✅"
        case .warning: return "⚠️"
        case .error: return "❌"
        case .screenshot: return "📸"
        case .ocrResult: return "📝"
        case .llmThinking: return "🧠"
        case .llmResponse: return "✨"
        }
    }

    var colorName: String {
        switch self {
        case .info: return "blue"
        case .success: return "green"
        case .warning: return "orange"
        case .error: return "red"
        case .screenshot: return "purple"
        case .ocrResult: return "cyan"
        case .llmThinking: return "indigo"
        case .llmResponse: return "mint"
        }
    }
}

struct ActivityLogEntry: Identifiable {
    let id = UUID()
    let timestamp: Date
    let type: ActivityType
    let message: String
    let details: String?
    let isExpandable: Bool

    init(type: ActivityType, message: String, details: String? = nil) {
        self.timestamp = Date()
        self.type = type
        self.message = message
        self.details = details
        self.isExpandable = details != nil
    }

    var formattedTimestamp: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: timestamp)
    }

    var displayMessage: String {
        "\(type.emoji) \(message)"
    }
}
