import SwiftUI

struct CalibrationView: View {
    @EnvironmentObject var appState: AppState
    @State private var isCapturingTextField = false
    @State private var isCapturingSendButton = false
    @State private var countdown: Int = 0
    @State private var showingResetAlert = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Calibration")
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text("Set up click coordinates for automation")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Divider()

                // Instructions
                GroupBox {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("How to calibrate:")
                            .fontWeight(.semibold)

                        Text("1. Click 'Capture Text Field' below")
                        Text("2. Move your mouse to the text input field in iPhone Mirroring")
                        Text("3. Wait for the countdown (5 seconds)")
                        Text("4. The position will be saved automatically")
                        Text("5. Repeat for the Send button")
                    }
                    .font(.body)
                } label: {
                    Label("Instructions", systemImage: "info.circle")
                }

                // Text Field Calibration
                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Text Field Position")
                                    .fontWeight(.semibold)

                                if appState.textFieldCoordinates != .zero {
                                    Text("X: \(Int(appState.textFieldCoordinates.x)), Y: \(Int(appState.textFieldCoordinates.y))")
                                        .font(.system(.caption, design: .monospaced))
                                        .foregroundColor(.secondary)
                                } else {
                                    Text("Not calibrated")
                                        .font(.caption)
                                        .foregroundColor(.orange)
                                }
                            }

                            Spacer()

                            if appState.textFieldCoordinates != .zero {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                    .imageScale(.large)
                            }
                        }

                        Button(isCapturingTextField ? "Capturing in \(countdown)..." : "Capture Text Field") {
                            captureTextFieldPosition()
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(isCapturingTextField || isCapturingSendButton)
                    }
                } label: {
                    Label("Text Field", systemImage: "text.cursor")
                }

                // Send Button Calibration
                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Send Button Position")
                                    .fontWeight(.semibold)

                                if appState.sendButtonCoordinates != .zero {
                                    Text("X: \(Int(appState.sendButtonCoordinates.x)), Y: \(Int(appState.sendButtonCoordinates.y))")
                                        .font(.system(.caption, design: .monospaced))
                                        .foregroundColor(.secondary)
                                } else {
                                    Text("Not calibrated")
                                        .font(.caption)
                                        .foregroundColor(.orange)
                                }
                            }

                            Spacer()

                            if appState.sendButtonCoordinates != .zero {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                    .imageScale(.large)
                            }
                        }

                        Button(isCapturingSendButton ? "Capturing in \(countdown)..." : "Capture Send Button") {
                            captureSendButtonPosition()
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(isCapturingTextField || isCapturingSendButton)
                    }
                } label: {
                    Label("Send Button", systemImage: "paperplane.fill")
                }

                // Test Coordinates
                if appState.textFieldCoordinates != .zero && appState.sendButtonCoordinates != .zero {
                    GroupBox {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Test your calibration by clicking the buttons below:")
                                .font(.body)

                            HStack(spacing: 12) {
                                Button("Test Text Field Click") {
                                    Task {
                                        await testClick(at: appState.textFieldCoordinates, name: "Text Field")
                                    }
                                }
                                .buttonStyle(.bordered)

                                Button("Test Send Button Click") {
                                    Task {
                                        await testClick(at: appState.sendButtonCoordinates, name: "Send Button")
                                    }
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                    } label: {
                        Label("Test Calibration", systemImage: "checkmark.circle")
                    }
                }

                // Reset
                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Reset all calibration coordinates to default values.")
                            .font(.body)
                            .foregroundColor(.secondary)

                        Button("Reset Calibration") {
                            showingResetAlert = true
                        }
                        .buttonStyle(.bordered)
                        .tint(.red)
                    }
                } label: {
                    Label("Reset", systemImage: "arrow.counterclockwise")
                }

                Spacer()
            }
            .padding()
        }
        .alert("Reset Calibration", isPresented: $showingResetAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) {
                resetCalibration()
            }
        } message: {
            Text("Are you sure you want to reset all calibration coordinates?")
        }
    }

    // MARK: - Capture Functions

    private func captureTextFieldPosition() {
        isCapturingTextField = true
        countdown = 5

        appState.addLog("Capturing text field position in 5 seconds...", emoji: "⏱️")

        Task {
            for i in (1...5).reversed() {
                countdown = i
                try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
            }

            let position = InputAutomationService.shared.getCurrentMousePosition()
            await MainActor.run {
                appState.textFieldCoordinates = position
                appState.addLog("Text field position captured: \(position)", emoji: "✅")
                isCapturingTextField = false
            }
        }
    }

    private func captureSendButtonPosition() {
        isCapturingSendButton = true
        countdown = 5

        appState.addLog("Capturing send button position in 5 seconds...", emoji: "⏱️")

        Task {
            for i in (1...5).reversed() {
                countdown = i
                try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
            }

            let position = InputAutomationService.shared.getCurrentMousePosition()
            await MainActor.run {
                appState.sendButtonCoordinates = position
                appState.addLog("Send button position captured: \(position)", emoji: "✅")
                isCapturingSendButton = false
            }
        }
    }

    private func testClick(at point: CGPoint, name: String) async {
        appState.addLog("Testing click at \(name): \(point)", emoji: "🎯")

        do {
            try await InputAutomationService.shared.click(at: point)
            appState.addLog("Test click successful!", emoji: "✅")
        } catch {
            appState.addLog("Test click failed: \(error.localizedDescription)", emoji: "❌")
        }
    }

    private func resetCalibration() {
        appState.textFieldCoordinates = .zero
        appState.sendButtonCoordinates = .zero
        appState.addLog("Calibration reset", emoji: "🔄")
    }
}
