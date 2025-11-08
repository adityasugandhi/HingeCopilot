import Foundation
import AppKit

/// Orchestrates the complete profile analysis workflow
/// Coordinates SmartScroll, Extraction, Ranking, Summary, and Reply generation
@MainActor
class ProfileAnalysisOrchestrator: ObservableObject {
    // Services
    private let smartScrollService = SmartScrollService()
    private let profileExtractor = ProfileExtractor()
    private let promptRanker = PromptRanker()
    private let summaryGenerator = ProfileSummaryGenerator()
    private let llmService = LocalLLMService.shared
    private let inputAutomation = InputAutomationService.shared

    // Published state
    @Published var isAnalyzing: Bool = false
    @Published var currentProfile: HingeProfile?
    @Published var rankedPrompts: [RankedPrompt] = []
    @Published var profileAnalysis: ProfileAnalysis?
    @Published var generatedReplies: [ProfileReply] = []

    // UI state
    @Published var showPromptSelection: Bool = false
    @Published var showReplyOptions: Bool = false
    @Published var selectedPrompt: RankedPrompt?

    enum OrchestrationError: LocalizedError {
        case noWindowID
        case noWindowBounds
        case captureFailedFailed
        case extractionFailed
        case rankingFailed
        case noPromptsFound
        case replyGenerationFailed

        var errorDescription: String? {
            switch self {
            case .noWindowID: return "No window ID set"
            case .noWindowBounds: return "No window bounds set"
            case .captureFailedFailed: return "Failed to capture profile screenshots"
            case .extractionFailed: return "Failed to extract profile data"
            case .rankingFailed: return "Failed to rank prompts"
            case .noPromptsFound: return "No prompts found in profile"
            case .replyGenerationFailed: return "Failed to generate replies"
            }
        }
    }

    /// Runs the complete profile analysis workflow
    /// - Parameters:
    ///   - windowID: The iPhone Mirroring window ID
    ///   - windowBounds: The window bounds for scrolling
    ///   - appState: The app state for logging activity
    ///   - isAutoMode: Whether to auto-select best prompt or show manual selection
    func analyzeProfile(
        windowID: CGWindowID,
        windowBounds: CGRect,
        appState: AppState,
        isAutoMode: Bool
    ) async throws {
        guard !isAnalyzing else { return }

        isAnalyzing = true
        defer { isAnalyzing = false }

        appState.addActivity(type: .info, message: "Starting profile analysis", details: "Testing scrolling...")

        // TEMPORARY: Test TWO-FINGER SCROLL
        appState.addActivity(type: .info, message: "Testing TWO-FINGER scroll (5 times)")

        for i in 1...5 {
            // Check if we should stop
            guard isAnalyzing else {
                appState.addActivity(type: .info, message: "Scroll test stopped by user")
                return
            }

            appState.addActivity(type: .info, message: "Two-finger scroll test \(i)/5 (distance: \(Int(appState.scrollDistance))px)")

            await TwoFingerScrollService.shared.performTwoFingerScroll(
                direction: .down,
                windowBounds: windowBounds,
                distance: CGFloat(appState.scrollDistance),
                duration: 0.4
            )

            appState.addActivity(type: .success, message: "Two-finger scroll complete")

            // Check again before sleeping
            guard isAnalyzing else {
                appState.addActivity(type: .info, message: "Scroll test stopped by user")
                return
            }

            try await Task.sleep(nanoseconds: 2_000_000_000) // 2 seconds
        }

        appState.addActivity(type: .success, message: "Two-finger scroll test complete!")
        return
    }

        // ORIGINAL CODE COMMENTED OUT FOR TESTING
        /*
    func analyzeProfileOLD(
        windowID: CGWindowID,
        windowBounds: CGRect,
        appState: AppState,
        isAutoMode: Bool
    ) async throws {
        // Step 1: Smart scroll and capture profile
        appState.addActivity(type: .screenshot, message: "Capturing profile screenshots")

        let screenshots: [NSImage]
        do {
            screenshots = try await smartScrollService.captureFullProfile(
                windowID: windowID,
                windowBounds: windowBounds,
                onProgress: { count in
                    appState.addActivity(type: .screenshot, message: "Captured \(count) screenshots")
                }
            )
        } catch {
            appState.addActivity(type: .error, message: "Failed to capture profile", details: error.localizedDescription)
            throw OrchestrationError.captureFailedFailed
        }

        appState.addActivity(type: .success, message: "Captured \(screenshots.count) screenshots")

        // Scroll back to top
        try? await smartScrollService.scrollToTop(in: windowBounds)

        // Step 2: Extract profile data
        appState.addActivity(type: .ocrResult, message: "Extracting profile data with OCR")

        let profile: HingeProfile
        do {
            profile = try await profileExtractor.extractProfile(from: screenshots)
            currentProfile = profile
        } catch {
            appState.addActivity(type: .error, message: "Failed to extract profile", details: error.localizedDescription)
            throw OrchestrationError.extractionFailed
        }

        appState.addActivity(
            type: .success,
            message: "Extracted profile: \(profile.prompts.count) prompts",
            details: "Name: \(profile.name ?? "Unknown")\nPrompts: \(profile.prompts.count)\nInterests: \(profile.interests.joined(separator: ", "))"
        )

        guard !profile.prompts.isEmpty else {
            appState.addActivity(type: .error, message: "No prompts found in profile")
            throw OrchestrationError.noPromptsFound
        }

        // Step 3: Rank prompts with LLM
        appState.addActivity(type: .llmThinking, message: "Ranking prompts with LLM")

        let ranked: [RankedPrompt]
        do {
            ranked = try await promptRanker.rankPrompts(from: profile)
            rankedPrompts = ranked
        } catch {
            appState.addActivity(type: .error, message: "Failed to rank prompts", details: error.localizedDescription)
            throw OrchestrationError.rankingFailed
        }

        let topScore = ranked.first?.score ?? 0
        appState.addActivity(
            type: .success,
            message: "Ranked \(ranked.count) prompts (top score: \(topScore))",
            details: ranked.prefix(3).map { "\($0.rank) Score \($0.score): \($0.prompt.question)" }.joined(separator: "\n")
        )

        // Step 4: Generate profile analysis
        appState.addActivity(type: .llmThinking, message: "Generating profile analysis")

        do {
            let analysis = try await summaryGenerator.generateAnalysis(from: profile)
            profileAnalysis = analysis

            appState.addActivity(
                type: .success,
                message: "Profile analysis complete",
                details: "Personality: \(analysis.personalitySummary)\n\nStrategy: \(analysis.conversationStrategy)"
            )
        } catch {
            appState.addActivity(type: .warning, message: "Profile analysis failed, continuing without it")
        }

        // Step 5: Select prompt (auto vs manual)
        if isAutoMode {
            // Auto mode: Select best prompt automatically
            guard let bestPrompt = ranked.first else {
                throw OrchestrationError.noPromptsFound
            }

            selectedPrompt = bestPrompt
            appState.addActivity(
                type: .success,
                message: "Auto-selected best prompt (score: \(bestPrompt.score))",
                details: "Q: \(bestPrompt.prompt.question)\nA: \(bestPrompt.prompt.answer)"
            )

            // Generate replies immediately
            try await generateReplies(for: bestPrompt, profile: profile, appState: appState, isAutoMode: true)

        } else {
            // Manual mode: Show prompt selection UI
            showPromptSelection = true
            appState.addActivity(type: .info, message: "Showing top 3 prompts for manual selection")
        }
    }

    /// Generates reply options for a selected prompt
    func generateReplies(
        for prompt: RankedPrompt,
        profile: HingeProfile,
        appState: AppState,
        isAutoMode: Bool
    ) async throws {
        selectedPrompt = prompt

        appState.addActivity(type: .llmThinking, message: "Generating 3 reply styles")

        do {
            let replies = try await llmService.generateProfileReplies(
                for: prompt.prompt,
                profile: profile,
                analysis: profileAnalysis
            )

            generatedReplies = replies

            appState.addActivity(
                type: .llmResponse,
                message: "Generated \(replies.count) reply options",
                details: replies.map { "\($0.style.icon) \($0.style.rawValue): \($0.message)" }.joined(separator: "\n\n")
            )

            if isAutoMode {
                // Auto mode: Auto-select best reply (witty style by default)
                if replies.first(where: { $0.style == .witty }) != nil || !replies.isEmpty {
                    appState.addActivity(type: .success, message: "Auto-selected witty reply")
                    // In auto mode, we would automatically send here
                    // For now, just show the options
                    showReplyOptions = true
                }
            } else {
                // Manual mode: Show reply selection UI
                showReplyOptions = true
            }

        } catch {
            appState.addActivity(type: .error, message: "Failed to generate replies", details: error.localizedDescription)
            throw OrchestrationError.replyGenerationFailed
        }
    }
        */

    /// Sends a selected reply to the Hinge app
    func sendReply(
        _ reply: ProfileReply,
        textFieldCoords: CGPoint,
        sendButtonCoords: CGPoint,
        appState: AppState
    ) async throws {
        appState.addActivity(type: .info, message: "Sending reply", details: reply.message)

        do {
            // Click text field
            try await inputAutomation.click(at: textFieldCoords)
            try await Task.sleep(nanoseconds: 300_000_000) // 0.3s

            // Type message
            try await inputAutomation.typeText(reply.message)
            try await Task.sleep(nanoseconds: 500_000_000) // 0.5s

            // Click send button
            try await inputAutomation.click(at: sendButtonCoords)

            appState.addActivity(type: .success, message: "Reply sent successfully!")

            // Reset state
            reset()

        } catch {
            appState.addActivity(type: .error, message: "Failed to send reply", details: error.localizedDescription)
            throw error
        }
    }

    /// Resets the orchestrator state
    func reset() {
        currentProfile = nil
        rankedPrompts = []
        profileAnalysis = nil
        generatedReplies = []
        selectedPrompt = nil
        showPromptSelection = false
        showReplyOptions = false
    }

    /// Handles manual prompt selection
    func selectPrompt(_ prompt: RankedPrompt, profile: HingeProfile, appState: AppState) async {
        // TEMPORARILY DISABLED FOR SCROLL TESTING
        appState.addActivity(type: .info, message: "Prompt selection temporarily disabled during scroll testing")
    }

    /// Cancels the current workflow
    func cancel() {
        isAnalyzing = false // Stop any ongoing analysis
        showPromptSelection = false
        showReplyOptions = false
    }
}
