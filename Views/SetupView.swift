import SwiftUI

struct SetupView: View {
    @StateObject private var permissionsManager = PermissionsManager.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Setup Instructions")
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text("Follow these steps to set up Hinge Copilot")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Divider()

                // Step 1: Ollama Setup
                SetupStepView(
                    stepNumber: 1,
                    title: "Install and Run Ollama",
                    icon: "brain",
                    color: .blue
                ) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Install Ollama from ollama.ai and run the local LLM:")
                            .font(.body)

                        CodeBlockView(code: """
                        # Install Ollama
                        brew install ollama

                        # Pull the model
                        ollama pull kimi:k2-thinking

                        # Start Ollama server
                        ollama serve
                        """)

                        Text("Verify it's running:")
                            .font(.body)

                        CodeBlockView(code: "curl http://localhost:11434/api/tags")
                    }
                }

                // Step 2: Permissions
                SetupStepView(
                    stepNumber: 2,
                    title: "Grant Required Permissions",
                    icon: "lock.shield",
                    color: .orange
                ) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Grant the following permissions in System Preferences:")
                            .font(.body)

                        ForEach(PermissionType.allCases, id: \.self) { permission in
                            PermissionSetupRow(permission: permission)
                        }

                        Button("Open System Preferences") {
                            permissionsManager.openSystemPreferences(for: .accessibility)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }

                // Step 3: iPhone Mirroring
                SetupStepView(
                    stepNumber: 3,
                    title: "Start iPhone Mirroring",
                    icon: "iphone",
                    color: .purple
                ) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("1. Open iPhone Mirroring on your Mac")
                        Text("2. Connect to your iPhone")
                        Text("3. Open the Hinge app and navigate to a conversation")
                        Text("4. Keep the iPhone Mirroring window visible")
                    }
                    .font(.body)
                }

                // Step 4: Calibration
                SetupStepView(
                    stepNumber: 4,
                    title: "Calibrate Coordinates",
                    icon: "target",
                    color: .green
                ) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Switch to the Calibration tab to set up:")
                            .font(.body)

                        Text("• Text field location")
                        Text("• Send button location")

                        Text("This tells the app where to click to send messages.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                // Step 5: Usage
                SetupStepView(
                    stepNumber: 5,
                    title: "Using Hinge Copilot",
                    icon: "heart.fill",
                    color: .pink
                ) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Once everything is set up:")
                            .font(.body)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("1. Have a Hinge conversation open in iPhone Mirroring")
                            Text("2. Press ⌥⌘H (Option + Command + H)")
                            Text("3. Wait for the app to:")
                            Text("   • Capture the conversation")
                            Text("   • Extract text with OCR")
                            Text("   • Generate a witty reply")
                            Text("   • Send the message automatically")
                        }
                        .font(.body)

                        Text("Check the Status tab for real-time progress.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.top, 8)
                    }
                }

                // Environment Variables (Optional)
                SetupStepView(
                    stepNumber: 6,
                    title: "Environment Variables (Optional)",
                    icon: "gearshape.2",
                    color: .gray
                ) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Customize the LLM configuration:")
                            .font(.body)

                        CodeBlockView(code: """
                        export LOCAL_LLM_ENDPOINT="http://localhost:11434"
                        export LOCAL_LLM_MODEL="kimi:k2-thinking"
                        """)

                        Text("Then restart the app to apply changes.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()
            }
            .padding()
        }
    }
}

struct SetupStepView<Content: View>: View {
    let stepNumber: Int
    let title: String
    let icon: String
    let color: Color
    @ViewBuilder let content: Content

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: icon)
                        .foregroundColor(color)
                        .imageScale(.large)

                    Text(title)
                        .font(.headline)

                    Spacer()
                }

                content
            }
            .padding(.vertical, 8)
        } label: {
            Label("Step \(stepNumber)", systemImage: "\(stepNumber).circle.fill")
                .foregroundColor(color)
        }
    }
}

struct PermissionSetupRow: View {
    let permission: PermissionType
    @StateObject private var permissionsManager = PermissionsManager.shared

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: permission.icon)
                .foregroundColor(isGranted ? .green : .orange)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 4) {
                Text(permission.rawValue)
                    .fontWeight(.medium)

                Text(permission.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            if isGranted {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            } else {
                Button("Grant") {
                    permissionsManager.openSystemPreferences(for: permission)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(.vertical, 4)
    }

    private var isGranted: Bool {
        switch permission {
        case .accessibility:
            return permissionsManager.hasAccessibility
        case .screenRecording:
            return permissionsManager.hasScreenRecording
        case .inputMonitoring:
            return permissionsManager.hasInputMonitoring
        }
    }
}

struct CodeBlockView: View {
    let code: String

    var body: some View {
        Text(code)
            .font(.system(.caption, design: .monospaced))
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.secondary.opacity(0.1))
            .cornerRadius(8)
            .textSelection(.enabled)
    }
}
