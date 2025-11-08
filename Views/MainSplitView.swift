import SwiftUI

struct MainSplitView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var hotkeyMonitor = HotkeyMonitor.shared
    @StateObject private var permissionsManager = PermissionsManager.shared

    var body: some View {
        VStack(spacing: 0) {
            // Top Control Toolbar
            ControlToolbar()

            Divider()

            // Main Split View (50/50)
            HSplitView {
                // Left Panel: Live iPhone Screen
                LiveCaptureView()
                    .frame(minWidth: 300, idealWidth: 400, maxWidth: .infinity)

                // Right Panel: Activity Feed & Controls
                ActivityFeedView()
                    .frame(minWidth: 300, idealWidth: 400, maxWidth: .infinity)
            }

            Divider()

            // Bottom Status Bar
            BottomStatusBar()
        }
        .onAppear {
            setupApp()
        }
    }

    private func setupApp() {
        // Check permissions
        permissionsManager.checkAllPermissions()

        // Setup hotkey monitoring
        if permissionsManager.hasAccessibility {
            hotkeyMonitor.startMonitoring {
                await runHingeCopilotPipeline()
            }
            appState.addActivity(type: .success, message: "Hotkey ⌥⌘H registered")
        } else {
            appState.addActivity(type: .warning, message: "Accessibility permission required for hotkey")
        }

        // Load system prompt
        _ = PromptManager.shared

        appState.addActivity(type: .success, message: "Hinge Copilot initialized")
    }

    // MARK: - Main Pipeline (triggered by hotkey)

    @MainActor
    private func runHingeCopilotPipeline() async {
        guard !appState.isProcessing else {
            appState.addActivity(type: .warning, message: "Pipeline already running")
            return
        }

        appState.isProcessing = true
        appState.status = "Running pipeline..."
        appState.addActivity(type: .info, message: "🚀 Pipeline started (⌥⌘H pressed)")

        do {
            // Step 1: Find window
            appState.status = "Finding window..."
            appState.addActivity(type: .info, message: "Finding iPhone Mirroring window")

            guard let windowID = WindowCaptureService.shared.findIPhoneMirroringWindow() else {
                throw NSError(domain: "HingeCopilot", code: 1, userInfo: [NSLocalizedDescriptionKey: "iPhone Mirroring window not found"])
            }

            guard let windowBounds = WindowCaptureService.shared.getWindowBounds(for: windowID) else {
                throw NSError(domain: "HingeCopilot", code: 2, userInfo: [NSLocalizedDescriptionKey: "Could not get window bounds"])
            }

            appState.currentWindowID = windowID
            appState.windowBounds = windowBounds
            appState.addActivity(type: .success, message: "Window found")

            // Step 2: Scroll and capture
            appState.status = "Capturing conversation..."
            appState.addActivity(type: .screenshot, message: "Capturing at multiple scroll positions")

            let images = try await ScrollService.shared.captureAtMultiplePositions(
                windowID: windowID,
                windowBounds: windowBounds
            )

            appState.addActivity(type: .success, message: "Captured \(images.count) screenshots")

            // Step 3: OCR
            appState.status = "Extracting text..."
            appState.addActivity(type: .ocrResult, message: "Performing OCR")

            let conversationText = try await OCRService.shared.recognizeTextFromMultipleImages(images)
            appState.addActivity(
                type: .ocrResult,
                message: "Extracted \(conversationText.count) characters",
                details: conversationText
            )

            // Step 4: Generate reply with LLM
            appState.status = "Generating reply..."
            appState.addActivity(type: .llmThinking, message: "Sending to LLM: \(appState.llmConfig.model)")

            // Build prompt with system prompt
            let systemPrompt = PromptManager.shared.systemPrompt
            let fullPrompt = """
            \(systemPrompt)

            Conversation:
            \(conversationText)

            Generate your reply (1-2 sentences max):
            """

            let reply = try await LocalLLMService.shared.generateReply(from: fullPrompt)
            appState.lastResponse = reply
            appState.generatedReply = reply

            appState.addActivity(
                type: .llmResponse,
                message: "Reply generated",
                details: reply
            )

            // Step 5: Send (Auto mode only)
            if appState.isAutoMode {
                if appState.textFieldCoordinates != .zero && appState.sendButtonCoordinates != .zero {
                    appState.status = "Sending message..."
                    appState.addActivity(type: .info, message: "Auto-sending reply")

                    try await InputAutomationService.shared.injectAndSend(
                        text: reply,
                        textFieldPoint: appState.textFieldCoordinates,
                        sendButtonPoint: appState.sendButtonCoordinates
                    )

                    appState.addActivity(type: .success, message: "Message sent automatically!")
                    appState.generatedReply = "" // Clear after sending
                } else {
                    appState.addActivity(type: .warning, message: "Coordinates not calibrated. Skipping send.")
                }
            } else {
                appState.addActivity(type: .success, message: "Reply ready (Manual mode - review and send)")
            }

            appState.status = "Success!"

        } catch {
            appState.addActivity(type: .error, message: error.localizedDescription)
            appState.status = "Error"
        }

        appState.isProcessing = false
    }
}

// MARK: - Bottom Status Bar

struct BottomStatusBar: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var permissionsManager = PermissionsManager.shared

    var body: some View {
        HStack(spacing: 16) {
            // Connection Status
            StatusIndicator(
                label: "Ollama",
                isConnected: true, // TODO: Add actual health check
                icon: "brain"
            )

            StatusIndicator(
                label: "iPhone",
                isConnected: appState.currentWindowID != nil,
                icon: "iphone"
            )

            StatusIndicator(
                label: "Permissions",
                isConnected: permissionsManager.allPermissionsGranted(),
                icon: "lock.shield"
            )

            Spacer()

            // Hotkey Reminder
            HStack(spacing: 4) {
                Text("Press")
                    .foregroundColor(.secondary)
                Text("⌥⌘H")
                    .font(.system(.body, design: .monospaced))
                    .fontWeight(.bold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(4)
                Text("to trigger")
                    .foregroundColor(.secondary)
            }
            .font(.caption)
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
        .background(Color(NSColor.controlBackgroundColor))
    }
}

struct StatusIndicator: View {
    let label: String
    let isConnected: Bool
    let icon: String

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(isConnected ? Color.green : Color.red)
                .frame(width: 8, height: 8)

            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(.secondary)

            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}
