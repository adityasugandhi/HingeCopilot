import SwiftUI

struct ActivityFeedView: View {
    @EnvironmentObject var appState: AppState
    @State private var expandedEntries: Set<UUID> = []

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Activity Feed")
                    .font(.headline)
                    .foregroundColor(.secondary)

                Spacer()

                Button(action: {
                    appState.clearActivityLogs()
                }) {
                    Label("Clear", systemImage: "trash")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(Color(NSColor.controlBackgroundColor))

            Divider()

            // Activity Log
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        ForEach(appState.activityLogs) { entry in
                            ActivityEntryView(
                                entry: entry,
                                isExpanded: expandedEntries.contains(entry.id)
                            ) {
                                toggleExpanded(entry.id)
                            }
                            .id(entry.id)
                        }

                        if appState.activityLogs.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "text.bubble")
                                    .font(.system(size: 60))
                                    .foregroundColor(.gray.opacity(0.3))

                                Text("No activity yet")
                                    .font(.title3)
                                    .foregroundColor(.secondary)

                                Text("Press Start to begin")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 100)
                        }
                    }
                    .padding()
                }
                .onChange(of: appState.activityLogs.count) { _ in
                    // Auto-scroll to bottom when new entry is added
                    if let lastEntry = appState.activityLogs.last {
                        withAnimation {
                            proxy.scrollTo(lastEntry.id, anchor: .bottom)
                        }
                    }
                }
            }

            // Generated Reply Box (for manual mode)
            if !appState.generatedReply.isEmpty {
                Divider()
                GeneratedReplyBox()
            }
        }
        .background(Color(NSColor.windowBackgroundColor))
    }

    private func toggleExpanded(_ id: UUID) {
        if expandedEntries.contains(id) {
            expandedEntries.remove(id)
        } else {
            expandedEntries.insert(id)
        }
    }
}

// MARK: - Activity Entry View

struct ActivityEntryView: View {
    let entry: ActivityLogEntry
    let isExpanded: Bool
    let onTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .top) {
                Text(entry.formattedTimestamp)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.secondary)
                    .frame(width: 60, alignment: .leading)

                Text(entry.displayMessage)
                    .font(.body)

                Spacer()

                if entry.isExpandable {
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            if isExpanded, let details = entry.details {
                Text(details)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.secondary)
                    .padding(.leading, 60)
                    .padding(.top, 4)
                    .textSelection(.enabled)
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .background(isExpanded ? Color.blue.opacity(0.05) : Color.clear)
        .cornerRadius(6)
        .onTapGesture {
            if entry.isExpandable {
                onTap()
            }
        }
    }
}

// MARK: - Generated Reply Box

struct GeneratedReplyBox: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Generated Reply:")
                .font(.headline)
                .foregroundColor(.secondary)

            if appState.mode == .manual {
                // Editable text editor in manual mode
                TextEditor(text: $appState.generatedReply)
                    .font(.body)
                    .frame(height: 80)
                    .padding(8)
                    .background(Color(NSColor.textBackgroundColor))
                    .cornerRadius(6)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                    )
            } else {
                // Read-only in auto mode
                Text(appState.generatedReply)
                    .font(.body)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.green.opacity(0.1))
                    .cornerRadius(6)
            }

            // Action Buttons
            HStack {
                Button(action: {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(appState.generatedReply, forType: .string)
                    appState.addActivity(type: .success, message: "Copied to clipboard")
                }) {
                    Label("Copy", systemImage: "doc.on.doc")
                }
                .buttonStyle(.bordered)

                if appState.mode == .manual {
                    Spacer()

                    Button(action: {
                        Task {
                            await sendReply()
                        }
                    }) {
                        Label("Send", systemImage: "paperplane.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                }
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
    }

    private func sendReply() async {
        guard appState.textFieldCoordinates != .zero,
              appState.sendButtonCoordinates != .zero else {
            appState.addActivity(type: .error, message: "Coordinates not calibrated")
            return
        }

        appState.isProcessing = true
        appState.status = "Sending message..."
        appState.addActivity(type: .info, message: "Sending reply...")

        do {
            try await InputAutomationService.shared.injectAndSend(
                text: appState.generatedReply,
                textFieldPoint: appState.textFieldCoordinates,
                sendButtonPoint: appState.sendButtonCoordinates
            )

            appState.addActivity(type: .success, message: "Message sent!")
            appState.generatedReply = ""
        } catch {
            appState.addActivity(type: .error, message: "Failed to send: \(error.localizedDescription)")
        }

        appState.isProcessing = false
        appState.status = "Ready"
    }
}
