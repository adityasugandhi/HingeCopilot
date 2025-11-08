import Foundation

enum LLMError: Error {
    case invalidURL
    case serviceUnavailable
    case invalidResponse
    case timeout
    case networkError(Error)

    var localizedDescription: String {
        switch self {
        case .invalidURL:
            return "Invalid LLM endpoint URL"
        case .serviceUnavailable:
            return "Ollama service is not running. Please start it with 'ollama serve'"
        case .invalidResponse:
            return "Received invalid response from LLM"
        case .timeout:
            return "LLM request timed out"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        }
    }
}

class LocalLLMService {
    static let shared = LocalLLMService()
    private var config: LLMConfig

    private init() {
        self.config = LLMConfig()
    }

    func updateConfig(_ config: LLMConfig) {
        self.config = config
    }

    // MARK: - Health Check

    func checkHealth() async throws -> Bool {
        guard let url = config.healthCheckURL else {
            throw LLMError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 5.0

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                throw LLMError.serviceUnavailable
            }
            return true
        } catch {
            throw LLMError.serviceUnavailable
        }
    }

    // MARK: - Generate Reply

    func generateReply(from conversationText: String) async throws -> String {
        guard let url = config.apiURL else {
            throw LLMError.invalidURL
        }

        // Check if service is available
        do {
            _ = try await checkHealth()
        } catch {
            throw LLMError.serviceUnavailable
        }

        // Prepare the prompt
        let systemPrompt = """
        You are a charming, witty dating conversation assistant.
        Generate a single flirty, playful response (1-2 sentences maximum) to continue the conversation.
        Be genuine, engaging, and fun - never creepy or inappropriate.
        Focus on being witty and showing genuine interest.
        """

        let fullPrompt = """
        \(systemPrompt)

        Conversation so far:
        \(conversationText)

        Your response:
        """

        // Create request payload
        let requestBody = OllamaRequest(
            model: config.model,
            prompt: fullPrompt,
            stream: false,
            options: OllamaRequest.OllamaOptions(
                temperature: 0.8,
                top_p: 0.9,
                max_tokens: 100
            )
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = config.timeout

        do {
            request.httpBody = try JSONEncoder().encode(requestBody)
        } catch {
            throw LLMError.invalidResponse
        }

        Logger.shared.log("Sending request to LLM: \(config.model) at \(config.endpoint)", emoji: "🤖")

        // Make the request
        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw LLMError.invalidResponse
            }

            Logger.shared.log("LLM response status: \(httpResponse.statusCode)", emoji: "📡")

            guard httpResponse.statusCode == 200 else {
                throw LLMError.invalidResponse
            }

            // Parse response
            let ollamaResponse = try JSONDecoder().decode(OllamaResponse.self, from: data)

            let reply = ollamaResponse.actualResponse.trimmingCharacters(in: .whitespacesAndNewlines)

            Logger.shared.log("Generated reply: \(reply)", emoji: "✨")

            return reply

        } catch is DecodingError {
            throw LLMError.invalidResponse
        } catch let error as URLError where error.code == .timedOut {
            throw LLMError.timeout
        } catch {
            throw LLMError.networkError(error)
        }
    }

    // MARK: - Profile Reply Generation

    /// Generates multiple reply styles for a selected profile prompt
    /// - Parameters:
    ///   - prompt: The selected ProfilePrompt
    ///   - profile: The complete HingeProfile for context
    ///   - analysis: Optional ProfileAnalysis for additional context
    /// - Returns: Array of 3 ProfileReply objects (witty, thoughtful, flirty)
    func generateProfileReplies(
        for prompt: ProfilePrompt,
        profile: HingeProfile,
        analysis: ProfileAnalysis? = nil
    ) async throws -> [ProfileReply] {
        Logger.shared.log("Generating 3 reply styles for prompt", emoji: "💬")

        // Generate all three styles concurrently
        async let wittyReply = generateStyledReply(for: prompt, profile: profile, style: .witty, analysis: analysis)
        async let thoughtfulReply = generateStyledReply(for: prompt, profile: profile, style: .thoughtful, analysis: analysis)
        async let flirtyReply = generateStyledReply(for: prompt, profile: profile, style: .flirty, analysis: analysis)

        do {
            let replies = try await [wittyReply, thoughtfulReply, flirtyReply]
            Logger.shared.log("Generated all 3 reply styles", emoji: "✅")
            return replies
        } catch {
            throw LLMError.networkError(error)
        }
    }

    /// Generates a reply in a specific style
    private func generateStyledReply(
        for prompt: ProfilePrompt,
        profile: HingeProfile,
        style: ProfileReply.ReplyStyle,
        analysis: ProfileAnalysis?
    ) async throws -> ProfileReply {
        let replyPrompt = buildProfileReplyPrompt(
            prompt: prompt,
            profile: profile,
            style: style,
            analysis: analysis
        )

        let message = try await sendMessage(replyPrompt)

        return ProfileReply(style: style, message: message)
    }

    /// Builds the prompt for generating a profile reply in a specific style
    private func buildProfileReplyPrompt(
        prompt: ProfilePrompt,
        profile: HingeProfile,
        style: ProfileReply.ReplyStyle,
        analysis: ProfileAnalysis?
    ) -> String {
        var systemPrompt = """
        You are a dating conversation expert helping craft the perfect opening message on Hinge.

        STYLE: \(style.rawValue) - \(style.description)

        """

        // Add style-specific instructions
        switch style {
        case .witty:
            systemPrompt += """
            Be humorous and playful. Use clever wordplay or witty observations.
            Make them smile or laugh. Show personality without trying too hard.
            """
        case .thoughtful:
            systemPrompt += """
            Be genuine and meaningful. Show you actually read their profile.
            Ask insightful questions or share relevant personal experiences.
            Demonstrate emotional intelligence and real interest.
            """
        case .flirty:
            systemPrompt += """
            Be charming and romantic without being creepy or over-the-top.
            Use light compliments and playful teasing.
            Create a spark while remaining respectful.
            """
        }

        systemPrompt += """


        RULES:
        - 1-2 sentences maximum (brief and punchy)
        - Reference their specific answer, don't be generic
        - Ask a follow-up question OR make an engaging comment
        - Be authentic and conversational
        - Avoid being desperate, boring, or inappropriate

        """

        // Build context section
        var contextPrompt = "PROFILE CONTEXT:\n"

        if let name = profile.name {
            contextPrompt += "Name: \(name)\n"
        }
        if !profile.interests.isEmpty {
            contextPrompt += "Interests: \(profile.interests.joined(separator: ", "))\n"
        }

        if let analysis = analysis {
            contextPrompt += "\nPERSONALITY INSIGHTS:\n"
            contextPrompt += "\(analysis.personalitySummary)\n"

            if !analysis.sharedInterests.isEmpty {
                contextPrompt += "\nShared Interests: \(analysis.sharedInterests.joined(separator: ", "))\n"
            }
        }

        // Add the prompt they're responding to
        contextPrompt += """


        THE PROMPT YOU'RE RESPONDING TO:
        Q: \(prompt.question)
        A: \(prompt.answer)

        Generate a \(style.rawValue.lowercased()) opening message that responds to this prompt:
        """

        return systemPrompt + contextPrompt
    }

    /// Generic message sending method (used by both chat and profile features)
    func sendMessage(_ prompt: String) async throws -> String {
        guard let url = config.apiURL else {
            throw LLMError.invalidURL
        }

        // Check if service is available
        do {
            _ = try await checkHealth()
        } catch {
            throw LLMError.serviceUnavailable
        }

        // Create request payload
        let requestBody = OllamaRequest(
            model: config.model,
            prompt: prompt,
            stream: false,
            options: OllamaRequest.OllamaOptions(
                temperature: 0.8,
                top_p: 0.9,
                max_tokens: 200
            )
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = config.timeout

        do {
            request.httpBody = try JSONEncoder().encode(requestBody)
        } catch {
            throw LLMError.invalidResponse
        }

        // Make the request
        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw LLMError.invalidResponse
            }

            guard httpResponse.statusCode == 200 else {
                throw LLMError.invalidResponse
            }

            // Parse response
            let ollamaResponse = try JSONDecoder().decode(OllamaResponse.self, from: data)

            return ollamaResponse.actualResponse.trimmingCharacters(in: .whitespacesAndNewlines)

        } catch is DecodingError {
            throw LLMError.invalidResponse
        } catch let error as URLError where error.code == .timedOut {
            throw LLMError.timeout
        } catch {
            throw LLMError.networkError(error)
        }
    }

    // MARK: - Streaming Support (Future Enhancement)

    func generateReplyStreaming(from conversationText: String,
                               onPartialResponse: @escaping (String) -> Void) async throws -> String {
        // This can be implemented for real-time streaming if needed
        // For now, we'll use the non-streaming version
        return try await generateReply(from: conversationText)
    }
}
