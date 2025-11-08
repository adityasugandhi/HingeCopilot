import SwiftUI

/// View for displaying and selecting ranked prompts in Manual mode
struct PromptSelectionView: View {
    let rankedPrompts: [RankedPrompt]
    let onSelect: (RankedPrompt) -> Void
    let onCancel: () -> Void

    @State private var selectedPrompt: RankedPrompt?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Select Opening Prompt")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("Choose which prompt to respond to")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button("Cancel") {
                    onCancel()
                }
                .keyboardShortcut(.escape, modifiers: [])
            }
            .padding()

            Divider()

            // Prompt list (show top 3 in manual mode)
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(Array(rankedPrompts.prefix(3))) { rankedPrompt in
                        PromptCardView(
                            rankedPrompt: rankedPrompt,
                            isSelected: selectedPrompt?.id == rankedPrompt.id
                        )
                        .onTapGesture {
                            selectedPrompt = rankedPrompt
                        }
                    }
                }
                .padding()
            }

            Divider()

            // Action buttons
            HStack {
                Text(selectedPrompt == nil ? "Select a prompt to continue" : "Ready to generate replies")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Button("Continue") {
                    if let selected = selectedPrompt {
                        onSelect(selected)
                    }
                }
                .disabled(selectedPrompt == nil)
                .keyboardShortcut(.return, modifiers: [])
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .frame(width: 700, height: 500)
    }
}

/// Card view for a single ranked prompt
struct PromptCardView: View {
    let rankedPrompt: RankedPrompt
    let isSelected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header with rank and score
            HStack {
                Text(rankedPrompt.rank)
                    .font(.title)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Score: \(rankedPrompt.score)")
                        .font(.headline)
                        .foregroundColor(scoreColor)

                    Text("Engagement Potential")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.blue)
                        .font(.title2)
                }
            }

            Divider()

            // Prompt Q&A
            VStack(alignment: .leading, spacing: 8) {
                Text(rankedPrompt.prompt.question)
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Text(rankedPrompt.prompt.answer)
                    .font(.body)
                    .fontWeight(.medium)
            }

            // Reasoning
            VStack(alignment: .leading, spacing: 4) {
                Text("Why this works:")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .textCase(.uppercase)

                Text(rankedPrompt.reasoning)
                    .font(.subheadline)
                    .foregroundColor(.primary)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(Color.secondary.opacity(0.1))
            .cornerRadius(8)

            // Conversation angle
            VStack(alignment: .leading, spacing: 4) {
                Text("Conversation angle:")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .textCase(.uppercase)

                Text(rankedPrompt.conversationAngle)
                    .font(.subheadline)
                    .foregroundColor(.primary)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(Color.blue.opacity(0.1))
            .cornerRadius(8)
        }
        .padding()
        .background(isSelected ? Color.blue.opacity(0.1) : Color.secondary.opacity(0.05))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
        )
    }

    private var scoreColor: Color {
        switch rankedPrompt.score {
        case 90...100: return .green
        case 80..<90: return .blue
        case 70..<80: return .orange
        default: return .gray
        }
    }
}

// MARK: - Preview

struct PromptSelectionView_Previews: PreviewProvider {
    static var previews: some View {
        PromptSelectionView(
            rankedPrompts: [
                RankedPrompt(
                    prompt: ProfilePrompt(
                        question: "I'm looking for",
                        answer: "Someone to explore hidden coffee shops and debate whether pineapple belongs on pizza",
                        screenPosition: 0
                    ),
                    score: 92,
                    reasoning: "Highly specific interests that create multiple conversation hooks. Shows personality and humor.",
                    conversationAngle: "Ask about their favorite hidden coffee shop or playfully defend/attack pineapple pizza."
                ),
                RankedPrompt(
                    prompt: ProfilePrompt(
                        question: "My simple pleasures",
                        answer: "Morning runs along the waterfront, a perfectly brewed espresso, and getting lost in a good book",
                        screenPosition: 1
                    ),
                    score: 85,
                    reasoning: "Reveals lifestyle and values. Multiple topics to connect on (fitness, coffee, reading).",
                    conversationAngle: "Share your own morning routine or ask for book recommendations."
                ),
                RankedPrompt(
                    prompt: ProfilePrompt(
                        question: "Together we could",
                        answer: "Try every taco truck in the city",
                        screenPosition: 2
                    ),
                    score: 78,
                    reasoning: "Fun and adventurous but somewhat generic. Easy conversation starter about food.",
                    conversationAngle: "Suggest a specific taco place or share your favorite food adventure."
                )
            ],
            onSelect: { _ in },
            onCancel: {}
        )
    }
}
