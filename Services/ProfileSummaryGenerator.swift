import Foundation

/// Service for generating personality summaries and conversation strategies from profiles
@MainActor
class ProfileSummaryGenerator {
    private let llmService = LocalLLMService.shared

    enum SummaryError: LocalizedError {
        case llmFailed
        case parsingFailed

        var errorDescription: String? {
            switch self {
            case .llmFailed:
                return "LLM summary generation failed"
            case .parsingFailed:
                return "Failed to parse LLM response"
            }
        }
    }

    /// Generates a comprehensive profile analysis
    /// - Parameter profile: The extracted Hinge profile
    /// - Returns: ProfileAnalysis with personality summary, strategy, and tips
    func generateAnalysis(from profile: HingeProfile) async throws -> ProfileAnalysis {
        Logger.shared.log("Generating profile analysis with LLM", emoji: "🧠")

        // Build analysis prompt
        let analysisPrompt = buildAnalysisPrompt(profile: profile)

        Logger.shared.log("Sending analysis request to LLM", emoji: "🤖")

        // Get LLM analysis
        guard let llmResponse = try? await llmService.sendMessage(analysisPrompt) else {
            throw SummaryError.llmFailed
        }

        Logger.shared.log("LLM analysis received. Parsing...", emoji: "📝")

        // Parse response
        let analysis = parseAnalysisResponse(llmResponse)

        Logger.shared.log("Profile analysis complete", emoji: "✅")

        return analysis
    }

    // MARK: - Private Methods

    /// Builds the prompt for LLM to analyze the profile
    private func buildAnalysisPrompt(profile: HingeProfile) -> String {
        var prompt = """
        You are a dating psychology expert. Analyze this Hinge profile and provide insights for starting a meaningful conversation.

        PROFILE DATA:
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
        if let bio = profile.bio {
            prompt += "\nBio: \(bio)"
        }
        if let jobEducation = profile.jobEducation {
            prompt += "\nWork/Education: \(jobEducation)"
        }
        if !profile.interests.isEmpty {
            prompt += "\nInterests: \(profile.interests.joined(separator: ", "))"
        }

        if !profile.prompts.isEmpty {
            prompt += "\n\nPROMPTS:"
            for profilePrompt in profile.prompts {
                prompt += """


                Q: \(profilePrompt.question)
                A: \(profilePrompt.answer)
                """
            }
        }

        prompt += """


        INSTRUCTIONS:
        Provide a comprehensive analysis with the following sections:

        1. PERSONALITY SUMMARY (2-3 sentences)
        - What kind of person are they based on their profile?
        - What are their values, interests, and lifestyle?

        2. CONVERSATION STRATEGY (2-3 sentences)
        - Overall approach for engaging with this person
        - What tone/style would work best?

        3. SHARED INTERESTS (comma-separated list)
        - Topics you could connect on
        - Common ground for conversation

        4. CONVERSATION TIPS (3-5 bullet points)
        - Specific do's and don'ts for this profile
        - What to avoid, what to emphasize

        FORMAT YOUR RESPONSE EXACTLY LIKE THIS:

        PERSONALITY SUMMARY:
        [Your 2-3 sentence summary here]

        CONVERSATION STRATEGY:
        [Your 2-3 sentence strategy here]

        SHARED INTERESTS:
        [Interest 1], [Interest 2], [Interest 3]

        CONVERSATION TIPS:
        - [Tip 1]
        - [Tip 2]
        - [Tip 3]
        - [Tip 4]
        - [Tip 5]
        """

        return prompt
    }

    /// Parses LLM analysis response into ProfileAnalysis
    private func parseAnalysisResponse(_ response: String) -> ProfileAnalysis {
        let personalitySummary = extractSection(from: response, header: "PERSONALITY SUMMARY:")
        let conversationStrategy = extractSection(from: response, header: "CONVERSATION STRATEGY:")
        let sharedInterestsText = extractSection(from: response, header: "SHARED INTERESTS:")
        let conversationTipsText = extractSection(from: response, header: "CONVERSATION TIPS:")

        // Parse shared interests (comma-separated)
        let sharedInterests = sharedInterestsText
            .components(separatedBy: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        // Parse conversation tips (bullet points)
        let conversationTips = conversationTipsText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.hasPrefix("-") || $0.hasPrefix("•") }
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "-• ")) }
            .filter { !$0.isEmpty }

        return ProfileAnalysis(
            personalitySummary: personalitySummary,
            conversationStrategy: conversationStrategy,
            sharedInterests: sharedInterests,
            conversationTips: conversationTips
        )
    }

    /// Extracts a section from the LLM response
    private func extractSection(from response: String, header: String) -> String {
        // Find the header
        guard let headerRange = response.range(of: header, options: .caseInsensitive) else {
            return ""
        }

        // Get text after header
        let afterHeader = response[headerRange.upperBound...]

        // Find the next section header or end of text
        let sectionHeaders = [
            "PERSONALITY SUMMARY:",
            "CONVERSATION STRATEGY:",
            "SHARED INTERESTS:",
            "CONVERSATION TIPS:"
        ]

        var endIndex = afterHeader.endIndex
        for nextHeader in sectionHeaders where nextHeader != header {
            if let nextHeaderRange = afterHeader.range(of: nextHeader, options: .caseInsensitive) {
                if nextHeaderRange.lowerBound < endIndex {
                    endIndex = nextHeaderRange.lowerBound
                }
            }
        }

        // Extract and clean the section text
        let sectionText = String(afterHeader[..<endIndex])
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return sectionText
    }
}
