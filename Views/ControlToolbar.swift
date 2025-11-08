import SwiftUI

struct ControlToolbar: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var profileOrchestrator: ProfileAnalysisOrchestrator
    @StateObject private var liveCapture = LiveCaptureService.shared
    @State private var showingSettings = false

    var body: some View {
        HStack(spacing: 16) {
            // App Title
            HStack(spacing: 8) {
                Image(systemName: "heart.fill")
                    .foregroundColor(.pink)
                Text("Hinge Copilot")
                    .font(.title2)
                    .fontWeight(.bold)
            }

            Spacer()

            // Mode Controls
            HStack(spacing: 12) {
                // Operation Mode
                HStack(spacing: 6) {
                    Text("Operation:")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Picker("", selection: $appState.operationMode) {
                        ForEach(OperationMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 280)
                    .help(appState.operationMode.description)
                }

                Divider()
                    .frame(height: 30)

                // Execution Mode
                HStack(spacing: 6) {
                    Text("Execution:")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Picker("", selection: $appState.executionMode) {
                        ForEach(ExecutionMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 160)
                    .help(appState.executionMode.description)
                }

                Divider()
                    .frame(height: 30)

                // Scroll Distance Control
                HStack(spacing: 6) {
                    Text("Scroll:")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    HStack(spacing: 4) {
                        TextField("", value: $appState.scrollDistance, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 70)
                            .multilineTextAlignment(.center)
                            .help("Scroll distance in pixels (100-1000)")

                        Text("px")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        // Stepper for easy adjustment
                        Stepper("", value: $appState.scrollDistance, in: 50...1000, step: 50)
                            .labelsHidden()
                            .help("Adjust scroll distance")
                    }
                }
            }

            Spacer()

            // Control Buttons
            HStack(spacing: 12) {
                // Start/Stop Button
                Button(action: {
                    toggleRunning()
                }) {
                    Label(
                        appState.isRunning ? "Stop" : "Start",
                        systemImage: appState.isRunning ? "stop.fill" : "play.fill"
                    )
                }
                .buttonStyle(.borderedProminent)
                .tint(appState.isRunning ? .red : .green)
                .disabled(appState.isProcessing)

                // Settings Button
                Button(action: {
                    showingSettings = true
                }) {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .buttonStyle(.bordered)

                // Calibration Button
                NavigationLink(destination: CalibrationView()) {
                    Label("Calibration", systemImage: "target")
                }
                .buttonStyle(.bordered)

                // Status Indicator
                Circle()
                    .fill(appState.isRunning ? Color.green : Color.gray)
                    .frame(width: 12, height: 12)
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.5), lineWidth: 1)
                    )
            }
        }
        .padding()
        .background(Color(NSColor.windowBackgroundColor))
        .sheet(isPresented: $showingSettings) {
            SetupView()
                .frame(width: 600, height: 500)
        }
    }

    private func toggleRunning() {
        if appState.isRunning {
            // Stop
            appState.isRunning = false
            liveCapture.stopCapture()
            profileOrchestrator.cancel()
            appState.addActivity(type: .info, message: "Stopped")
        } else {
            // Start based on operation mode
            Task {
                if appState.isProfileMode {
                    await startProfileAnalysis()
                } else {
                    await startLiveCapture()
                }
            }
        }
    }

    private func startLiveCapture() async {
        // Find iPhone Mirroring window
        appState.addActivity(type: .info, message: "Looking for iPhone Mirroring window...")

        guard let windowID = WindowCaptureService.shared.findIPhoneMirroringWindow() else {
            appState.addActivity(type: .error, message: "iPhone Mirroring window not found")
            return
        }

        appState.currentWindowID = windowID
        if let bounds = WindowCaptureService.shared.getWindowBounds(for: windowID) {
            appState.windowBounds = bounds
        }

        appState.addActivity(type: .success, message: "Found iPhone Mirroring window")

        // Start live capture
        liveCapture.startCapture(windowID: windowID)
        appState.isRunning = true

        appState.addActivity(type: .success, message: "Live capture started")
    }

    private func startProfileAnalysis() async {
        // Find iPhone Mirroring window
        appState.addActivity(type: .info, message: "Looking for iPhone Mirroring window...")

        guard let windowID = WindowCaptureService.shared.findIPhoneMirroringWindow() else {
            appState.addActivity(type: .error, message: "iPhone Mirroring window not found")
            return
        }

        appState.currentWindowID = windowID
        guard let bounds = WindowCaptureService.shared.getWindowBounds(for: windowID) else {
            appState.addActivity(type: .error, message: "Could not get window bounds")
            return
        }

        appState.windowBounds = bounds
        appState.addActivity(type: .success, message: "Found iPhone Mirroring window")

        // Start live capture so user can see the iPhone screen
        liveCapture.startCapture(windowID: windowID)
        appState.isRunning = true

        // Start profile analysis
        appState.isProcessing = true

        do {
            try await profileOrchestrator.analyzeProfile(
                windowID: windowID,
                windowBounds: bounds,
                appState: appState,
                isAutoMode: appState.isAutoMode
            )
        } catch {
            appState.addActivity(type: .error, message: "Profile analysis failed", details: error.localizedDescription)
        }

        appState.isProcessing = false
        appState.isRunning = false
    }
}
