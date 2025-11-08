import Foundation

// Primary mode: What operation to perform
enum OperationMode: String, CaseIterable, Identifiable {
    case chat = "Chat Conversation"
    case profile = "Profile Analysis"

    var id: String { rawValue }

    var description: String {
        switch self {
        case .chat:
            return "Generate replies for ongoing conversations"
        case .profile:
            return "Analyze full profile and suggest opening messages"
        }
    }

    var icon: String {
        switch self {
        case .chat:
            return "bubble.left.and.bubble.right.fill"
        case .profile:
            return "person.text.rectangle.fill"
        }
    }
}

// Secondary mode: Execution behavior
enum ExecutionMode: String, CaseIterable, Identifiable {
    case auto = "Auto"
    case manual = "Manual"

    var id: String { rawValue }

    var description: String {
        switch self {
        case .auto:
            return "Automatically selects best option and proceeds"
        case .manual:
            return "Shows options for you to review and choose"
        }
    }

    var icon: String {
        switch self {
        case .auto:
            return "bolt.fill"
        case .manual:
            return "hand.raised.fill"
        }
    }
}

// Legacy AppMode for backwards compatibility
typealias AppMode = ExecutionMode
