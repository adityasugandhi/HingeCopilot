import SwiftUI

struct StatusView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var permissionsManager = PermissionsManager.shared
    @StateObject private var hotkeyMonitor = HotkeyMonitor.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Hinge Copilot")
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text("Press ⌥⌘H to generate and send a flirty reply")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()

                Divider()

                // Status Section
                GroupBox {
                    HStack {
                        Image(systemName: appState.isProcessing ? "circle.fill" : "circle")
                            .foregroundColor(appState.isProcessing ? .green : .gray)
                            .imageScale(.large)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Status")
                                .font(.headline)
                            Text(appState.status)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        if appState.isProcessing {
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                    }
                    .padding(.vertical, 8)
                } label: {
                    Label("Current Status", systemImage: "info.circle")
                }

                // Permissions Section
                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        PermissionRow(
                            name: "Accessibility",
                            granted: permissionsManager.hasAccessibility,
                            icon: "hand.point.up.left.fill"
                        )

                        PermissionRow(
                            name: "Screen Recording",
                            granted: permissionsManager.hasScreenRecording,
                            icon: "rectangle.on.rectangle"
                        )

                        PermissionRow(
                            name: "Input Monitoring",
                            granted: permissionsManager.hasInputMonitoring,
                            icon: "keyboard.fill"
                        )
                    }
                    .padding(.vertical, 8)
                } label: {
                    Label("Permissions", systemImage: "lock.shield")
                }

                // LLM Configuration
                GroupBox {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Endpoint:")
                                .fontWeight(.medium)
                            Text(appState.llmConfig.endpoint)
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(.secondary)
                        }

                        HStack {
                            Text("Model:")
                                .fontWeight(.medium)
                            Text(appState.llmConfig.model)
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(.secondary)
                        }

                        Button("Test Connection") {
                            Task {
                                await testLLMConnection()
                            }
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding(.vertical, 8)
                } label: {
                    Label("LLM Configuration", systemImage: "brain")
                }

                // Last Response
                if !appState.lastResponse.isEmpty {
                    GroupBox {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(appState.lastResponse)
                                .font(.body)
                                .textSelection(.enabled)

                            HStack {
                                Spacer()
                                Button("Copy") {
                                    InputAutomationService.shared.copyToClipboard(appState.lastResponse)
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .padding(.vertical, 8)
                    } label: {
                        Label("Last Generated Reply", systemImage: "text.bubble")
                    }
                }

                // Logs Section
                GroupBox {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(appState.logs.suffix(20).reversed()) { log in
                                HStack(alignment: .top, spacing: 8) {
                                    Text(log.emoji)
                                    Text(log.formattedTimestamp)
                                        .font(.system(.caption, design: .monospaced))
                                        .foregroundColor(.secondary)
                                    Text(log.message)
                                        .font(.caption)
                                    Spacer()
                                }
                                .padding(.vertical, 2)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: 200)

                    HStack {
                        Spacer()
                        Button("Clear Logs") {
                            appState.clearLogs()
                        }
                        .buttonStyle(.bordered)
                    }
                } label: {
                    Label("Activity Log", systemImage: "list.bullet.rectangle")
                }

                Spacer()
            }
            .padding()
        }
    }

    private func testLLMConnection() async {
        appState.addLog("Testing LLM connection...", emoji: "🔌")

        do {
            let isHealthy = try await LocalLLMService.shared.checkHealth()
            if isHealthy {
                appState.addLog("LLM connection successful!", emoji: "✅")
            }
        } catch {
            appState.addLog("LLM connection failed: \(error.localizedDescription)", emoji: "❌")
        }
    }
}

struct PermissionRow: View {
    let name: String
    let granted: Bool
    let icon: String

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(granted ? .green : .orange)
                .frame(width: 24)

            Text(name)
                .fontWeight(.medium)

            Spacer()

            Image(systemName: granted ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(granted ? .green : .orange)
        }
    }
}
