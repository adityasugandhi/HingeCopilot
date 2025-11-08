import Foundation
import SwiftUI

@MainActor
class AppState: ObservableObject {
    // Status
    @Published var status: String = "Ready"
    @Published var isProcessing: Bool = false
    @Published var isRunning: Bool = false // Live capture running

    // Mode
    @Published var operationMode: OperationMode = .profile // Default to profile analysis
    @Published var executionMode: ExecutionMode = .manual

    // MARK: - Initialization

    init() {
        // Register global emergency stop hotkey (Escape key)
        setupEmergencyStopHotkey()
    }

    private func setupEmergencyStopHotkey() {
        CarbonHotkeyMonitor.shared.register { @MainActor in
            self.emergencyStop()
        }
    }

    /// Emergency stop - immediately halt all operations
    func emergencyStop() {
        isRunning = false
        isProcessing = false
        LiveCaptureService.shared.stopCapture()
        addActivity(type: .warning, message: "Emergency stop triggered (Escape ⎋)")
        Logger.shared.log("EMERGENCY STOP activated via Escape key", emoji: "🛑")
    }

    // Legacy compatibility
    var mode: ExecutionMode {
        get { executionMode }
        set { executionMode = newValue }
    }
    var isAutoMode: Bool { executionMode == .auto }
    var isChatMode: Bool { operationMode == .chat }
    var isProfileMode: Bool { operationMode == .profile }

    // LLM & Response
    @Published var lastResponse: String = ""
    @Published var generatedReply: String = "" // For manual mode editing
    @Published var llmConfig: LLMConfig = LLMConfig()

    // Activity Logs (new system)
    @Published var activityLogs: [ActivityLogEntry] = []

    // Legacy logs (keep for compatibility)
    @Published var logs: [LogEntry] = []

    // Window tracking
    @Published var currentWindowID: CGWindowID?
    @Published var windowBounds: CGRect = .zero

    // Scroll configuration
    @Published var scrollDistance: Double = 500 // Pixels to scroll per gesture

    // Calibration coordinates
    @Published var textFieldCoordinates: CGPoint = .zero
    @Published var sendButtonCoordinates: CGPoint = .zero

    // MARK: - Activity Log Methods

    func addActivity(type: ActivityType, message: String, details: String? = nil) {
        let entry = ActivityLogEntry(type: type, message: message, details: details)
        activityLogs.append(entry)
        Logger.shared.log(message, emoji: type.emoji)
    }

    func clearActivityLogs() {
        activityLogs.removeAll()
    }

    // MARK: - Legacy Log Methods (keep for compatibility)

    func addLog(_ message: String, emoji: String = "ℹ️") {
        let entry = LogEntry(message: message, emoji: emoji, timestamp: Date())
        logs.append(entry)
        Logger.shared.log(message, emoji: emoji)
    }

    func clearLogs() {
        logs.removeAll()
    }
}

struct LogEntry: Identifiable {
    let id = UUID()
    let message: String
    let emoji: String
    let timestamp: Date

    var formattedTimestamp: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: timestamp)
    }
}
