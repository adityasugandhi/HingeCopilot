import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var profileOrchestrator = ProfileAnalysisOrchestrator()

    var body: some View {
        MainSplitView()
            .frame(minWidth: 1000, minHeight: 700)
            .environmentObject(profileOrchestrator)
            .sheet(isPresented: $profileOrchestrator.showPromptSelection) {
                if let profile = profileOrchestrator.currentProfile {
                    PromptSelectionView(
                        rankedPrompts: profileOrchestrator.rankedPrompts,
                        onSelect: { prompt in
                            Task {
                                await profileOrchestrator.selectPrompt(prompt, profile: profile, appState: appState)
                            }
                        },
                        onCancel: {
                            profileOrchestrator.cancel()
                        }
                    )
                }
            }
            .sheet(isPresented: $profileOrchestrator.showReplyOptions) {
                if let selectedPrompt = profileOrchestrator.selectedPrompt {
                    ReplyOptionsView(
                        selectedPrompt: selectedPrompt,
                        replies: profileOrchestrator.generatedReplies,
                        analysis: profileOrchestrator.profileAnalysis,
                        onSend: { reply in
                            Task {
                                do {
                                    try await profileOrchestrator.sendReply(
                                        reply,
                                        textFieldCoords: appState.textFieldCoordinates,
                                        sendButtonCoords: appState.sendButtonCoordinates,
                                        appState: appState
                                    )
                                } catch {
                                    appState.addActivity(type: .error, message: "Failed to send reply")
                                }
                            }
                        },
                        onEdit: { reply in
                            appState.generatedReply = reply.message
                            profileOrchestrator.showReplyOptions = false
                        },
                        onCancel: {
                            profileOrchestrator.cancel()
                        }
                    )
                }
            }
    }
}
