import Foundation

/// Service for ranking profile prompts using LLM analysis
@MainActor
class PromptRanker {
    private let llmService = LocalLLMService.shared

    enum RankingError: LocalizedError {
        case noPrompts
        case llmFailed
        case parsingFailed

        var errorDescription: String? {
            switch self {
            case .noPrompts:
                return "No prompts to rank"
            case .llmFailed:
                return "LLM ranking failed"
            case .parsingFailed:
                return "Failed to parse LLM response"
            }
        }
    }

    /// Ranks all prompts from a profile by engagement potential
    /// - Parameters:
    ///   - profile: The extracted Hinge profile
    /// - Returns: Array of ranked prompts sorted by score (highest first)
    func rankPrompts(from profile: HingeProfile) async throws -> [RankedPrompt] {
        guard !profile.prompts.isEmpty else {
            throw RankingError.noPrompts
        }

        Logger.shared.log("Ranking \(profile.prompts.count) prompts with LLM", emoji: "🎯")

        // Build ranking prompt for LLM
        let rankingPrompt = buildRankingPrompt(profile: profile)

        Logger.shared.log("Sending ranking request to LLM", emoji: "🤖")

        // Get LLM analysis
        guard let llmResponse = try? await llmService.sendMessage(rankingPrompt) else {
            throw RankingError.llmFailed
        }

        Logger.shared.log("LLM ranking received. Parsing...", emoji: "📝")

        // Parse LLM response into ranked prompts
        let rankedPrompts = try parseRankingResponse(llmResponse, prompts: profile.prompts)

        // Sort by score (highest first)
        let sortedPrompts = rankedPrompts.sorted { $0.score > $1.score }

        Logger.shared.log("Ranking complete. Top score: \(sortedPrompts.first?.score ?? 0)", emoji: "🏆")

        return sortedPrompts
    }

    // MARK: - Private Methods

    /// Builds the prompt for LLM to rank all prompts
    private func buildRankingPrompt(profile: HingeProfile) -> String {
        var prompt = """
        You are a dating conversation expert. Analyze the following Hinge profile prompts and rank them by engagement potential.

        PROFILE CONTEXT:
        """

        if let name = profile.name {
            prompt += "\nName: \(name)"
        }
        if let age = profile.age {
            prompt += "\nAge: \(age)"
        }
        if let location = profile.location {
            prompt += "\nLocation: \(location)"
        }
        if let jobEducation = profile.jobEducation {
            prompt += "\nWork/Education: \(jobEducation)"
        }
        if !profile.interests.isEmpty {
            prompt += "\nInterests: \(profile.interests.joined(separator: ", "))"
        }

        prompt += """


        PROMPTS TO RANK:
        """

        for (index, profilePrompt) in profile.prompts.enumerated() {
            prompt += """


            Prompt #\(index + 1):
            Q: \(profilePrompt.question)
            A: \(profilePrompt.answer)
            """
        }

        prompt += """


        INSTRUCTIONS:
        For each prompt, provide:
        1. A score from 0-100 (higher = better for starting a conversation)
        2. Brief reasoning (why this score?)
        3. A specific conversation angle (how to respond?)

        Consider:
        - How interesting/unique is the answer?
        - How easy is it to build a conversation from this?
        - Does it reveal personality/values/interests?
        - Is it specific enough to comment on?

        FORMAT YOUR RESPONSE EXACTLY LIKE THIS:

        PROMPT 1
        Score: 85
        Reasoning: Unique travel story that shows adventurous spirit and provides multiple conversation hooks.
        Conversation Angle: Ask about the location, share similar travel experience, or express interest in visiting.

        PROMPT 2
        Score: 72
        Reasoning: Generic response but shows some personality. Limited conversation hooks.
        Conversation Angle: Find common ground on the topic or ask for more specific details.

        (Continue for all prompts...)
        """

        return prompt
    }

    /// Parses LLM ranking response into RankedPrompt objects
    private func parseRankingResponse(_ response: String, prompts: [ProfilePrompt]) throws -> [RankedPrompt] {
        var rankedPrompts: [RankedPrompt] = []

        // Split by "PROMPT N" markers
        let promptSections = response.components(separatedBy: "PROMPT ")
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        for (index, section) in promptSections.enumerated() {
            // Ensure we don't exceed the actual prompts count
            guard index < prompts.count else { break }

            let prompt = prompts[index]

            // Extract score
            guard let score = extractScore(from: section) else {
                Logger.shared.log("Failed to extract score for prompt \(index + 1)", emoji: "⚠️")
                continue
            }

            // Extract reasoning
            let reasoning = extractReasoning(from: section)

            // Extract conversation angle
            let conversationAngle = extractConversationAngle(from: section)

            let rankedPrompt = RankedPrompt(
                prompt: prompt,
                score: score,
                reasoning: reasoning,
                conversationAngle: conversationAngle
            )

            rankedPrompts.append(rankedPrompt)
        }

        // If parsing failed for most prompts, fall back to default ranking
        if rankedPrompts.count < prompts.count / 2 {
            Logger.shared.log("Parsing failed, using fallback ranking", emoji: "⚠️")
            return createFallbackRanking(prompts: prompts)
        }

        return rankedPrompts
    }

    /// Extracts score from LLM response section
    private func extractScore(from section: String) -> Int? {
        // Pattern: "Score: 85"
        let scorePattern = #"Score:\s*(\d+)"#

        guard let regex = try? NSRegularExpression(pattern: scorePattern, options: .caseInsensitive) else {
            return nil
        }

        let range = NSRange(section.startIndex..., in: section)
        guard let match = regex.firstMatch(in: section, range: range),
              let scoreRange = Range(match.range(at: 1), in: section) else {
            return nil
        }

        let scoreString = String(section[scoreRange])
        return Int(scoreString)
    }

    /// Extracts reasoning from LLM response section
    private func extractReasoning(from section: String) -> String {
        // Pattern: "Reasoning: ..."
        let lines = section.components(separatedBy: .newlines)

        for line in lines {
            if line.lowercased().contains("reasoning:") {
                let components = line.components(separatedBy: ":")
                if components.count >= 2 {
                    return components[1...].joined(separator: ":").trimmingCharacters(in: .whitespacesAndNewlines)
                }
            }
        }

        return "No specific reasoning provided"
    }

    /// Extracts conversation angle from LLM response section
    private func extractConversationAngle(from section: String) -> String {
        // Pattern: "Conversation Angle: ..."
        let lines = section.components(separatedBy: .newlines)

        for line in lines {
            if line.lowercased().contains("conversation angle:") {
                let components = line.components(separatedBy: ":")
                if components.count >= 2 {
                    return components[1...].joined(separator: ":").trimmingCharacters(in: .whitespacesAndNewlines)
                }
            }
        }

        return "Engage with the topic and show genuine interest"
    }

    /// Creates fallback ranking when LLM parsing fails
    /// Uses simple heuristics: longer answers, questions with specific topics
    private func createFallbackRanking(prompts: [ProfilePrompt]) -> [RankedPrompt] {
        return prompts.map { prompt in
            // Simple scoring: longer answers = more to work with
            let baseScore = min(50 + (prompt.answer.count / 5), 80)

            return RankedPrompt(
                prompt: prompt,
                score: baseScore,
                reasoning: "Automatic ranking based on answer length and detail",
                conversationAngle: "Comment on their answer and share your own perspective"
            )
        }
    }
}
