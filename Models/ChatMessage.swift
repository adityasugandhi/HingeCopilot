import Foundation

struct ChatMessage: Identifiable, Codable {
    let id: UUID
    let text: String
    let timestamp: Date
    let isFromUser: Bool

    init(text: String, timestamp: Date = Date(), isFromUser: Bool = false) {
        self.id = UUID()
        self.text = text
        self.timestamp = timestamp
        self.isFromUser = isFromUser
    }
}

struct ConversationContext {
    let messages: [ChatMessage]
    let fullText: String

    var formattedForLLM: String {
        // Format the conversation for the LLM
        var formatted = "Conversation history:\n\n"
        for message in messages {
            formatted += "\(message.text)\n\n"
        }
        formatted += "\nGenerate a witty, charming, playful 1-2 sentence flirty reply to continue this conversation. Be genuine and engaging, never creepy."
        return formatted
    }
}
