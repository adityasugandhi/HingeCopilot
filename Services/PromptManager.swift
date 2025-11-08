import Foundation

class PromptManager: ObservableObject {
    static let shared = PromptManager()

    @Published var systemPrompt: String = ""
    private let promptFilePath: URL
    private var fileMonitor: DispatchSourceFileSystemObject?

    private init() {
        // Default prompt file location
        let appDirectory = FileManager.default.currentDirectoryPath
        promptFilePath = URL(fileURLWithPath: appDirectory).appendingPathComponent("system_prompt.txt")

        // Load initial prompt
        loadPrompt()

        // Setup file monitoring for hot reload
        setupFileMonitoring()
    }

    func loadPrompt() {
        if FileManager.default.fileExists(atPath: promptFilePath.path) {
            do {
                systemPrompt = try String(contentsOf: promptFilePath, encoding: .utf8)
                Logger.shared.log("Loaded system prompt from file", emoji: "📄")
            } catch {
                Logger.shared.error("Failed to load system prompt: \(error.localizedDescription)")
                systemPrompt = getDefaultPrompt()
            }
        } else {
            // Create default prompt file if it doesn't exist
            systemPrompt = getDefaultPrompt()
            savePrompt()
        }
    }

    func savePrompt() {
        do {
            try systemPrompt.write(to: promptFilePath, atomically: true, encoding: .utf8)
            Logger.shared.log("Saved system prompt to file", emoji: "💾")
        } catch {
            Logger.shared.error("Failed to save system prompt: \(error.localizedDescription)")
        }
    }

    func updatePrompt(_ newPrompt: String) {
        systemPrompt = newPrompt
        savePrompt()
    }

    private func getDefaultPrompt() -> String {
        return """
        You are a charming, witty dating conversation assistant helping craft engaging replies for dating app conversations.

        Your goal is to generate natural, flirty, and genuine responses that:
        - Show genuine interest and curiosity
        - Are playful and fun without being inappropriate
        - Keep the conversation flowing naturally
        - Match the energy and tone of the conversation
        - Are 1-2 sentences maximum (brief and punchy)
        - Avoid being creepy, desperate, or overly aggressive
        - Use humor when appropriate
        - Ask engaging questions to keep the conversation going

        Focus on being authentic, warm, and interesting. Make the person want to continue the conversation!
        """
    }

    private func setupFileMonitoring() {
        guard FileManager.default.fileExists(atPath: promptFilePath.path) else {
            return
        }

        let fileDescriptor = open(promptFilePath.path, O_EVTONLY)
        guard fileDescriptor >= 0 else {
            return
        }

        let queue = DispatchQueue(label: "com.hingecopilot.promptmonitor")
        fileMonitor = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fileDescriptor,
            eventMask: .write,
            queue: queue
        )

        fileMonitor?.setEventHandler { [weak self] in
            DispatchQueue.main.async {
                self?.loadPrompt()
                Logger.shared.log("System prompt reloaded (file changed)", emoji: "🔄")
            }
        }

        fileMonitor?.setCancelHandler {
            close(fileDescriptor)
        }

        fileMonitor?.resume()
    }

    deinit {
        fileMonitor?.cancel()
    }
}
