import Foundation

struct HingeProfile: Codable {
    let name: String?
    let age: Int?
    let location: String?
    let bio: String?
    let prompts: [ProfilePrompt]
    let interests: [String]
    let jobEducation: String?
    let fullText: String // All extracted text combined

    init(name: String? = nil,
         age: Int? = nil,
         location: String? = nil,
         bio: String? = nil,
         prompts: [ProfilePrompt] = [],
         interests: [String] = [],
         jobEducation: String? = nil,
         fullText: String = "") {
        self.name = name
        self.age = age
        self.location = location
        self.bio = bio
        self.prompts = prompts
        self.interests = interests
        self.jobEducation = jobEducation
        self.fullText = fullText
    }

    var displayName: String {
        name ?? "Profile"
    }

    var hasPrompts: Bool {
        !prompts.isEmpty
    }
}

struct ProfilePrompt: Codable, Identifiable {
    let id = UUID()
    let question: String
    let answer: String
    let screenPosition: Int // Which screenshot (0-indexed)

    enum CodingKeys: String, CodingKey {
        case question, answer, screenPosition
    }

    var displayText: String {
        "Q: \(question)\nA: \(answer)"
    }
}

struct RankedPrompt: Identifiable {
    let id = UUID()
    let prompt: ProfilePrompt
    let score: Int // 0-100
    let reasoning: String
    let conversationAngle: String

    var rank: String {
        switch score {
        case 90...100: return "🥇"
        case 80..<90: return "🥈"
        case 70..<80: return "🥉"
        default: return "📝"
        }
    }

    var scoreColor: String {
        switch score {
        case 90...100: return "green"
        case 80..<90: return "blue"
        case 70..<80: return "orange"
        default: return "gray"
        }
    }
}

struct ProfileReply {
    let style: ReplyStyle
    let message: String

    enum ReplyStyle: String {
        case witty = "😄 Witty"
        case thoughtful = "💭 Thoughtful"
        case flirty = "💕 Flirty"

        var icon: String {
            switch self {
            case .witty: return "😄"
            case .thoughtful: return "💭"
            case .flirty: return "💕"
            }
        }

        var description: String {
            switch self {
            case .witty: return "Humorous and playful"
            case .thoughtful: return "Genuine and meaningful"
            case .flirty: return "Charming and romantic"
            }
        }
    }
}

struct ProfileAnalysis {
    let personalitySummary: String
    let conversationStrategy: String
    let sharedInterests: [String]
    let conversationTips: [String]

    var isEmpty: Bool {
        personalitySummary.isEmpty && conversationStrategy.isEmpty
    }
}
