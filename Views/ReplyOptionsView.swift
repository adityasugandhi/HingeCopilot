import SwiftUI

/// View for displaying multiple reply options with profile analysis
struct ReplyOptionsView: View {
    let selectedPrompt: RankedPrompt
    let replies: [ProfileReply]
    let analysis: ProfileAnalysis?
    let onSend: (ProfileReply) -> Void
    let onEdit: (ProfileReply) -> Void
    let onCancel: () -> Void

    @State private var selectedReply: ProfileReply?
    @State private var showAnalysis: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Choose Your Reply")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("Responding to: \(selectedPrompt.prompt.question)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Button("Cancel") {
                    onCancel()
                }
                .keyboardShortcut(.escape, modifiers: [])
            }
            .padding()

            Divider()

            HSplitView {
                // Left: Reply options
                VStack(alignment: .leading, spacing: 0) {
                    Text("Reply Options")
                        .font(.headline)
                        .padding()

                    ScrollView {
                        VStack(spacing: 12) {
                            // Original prompt context
                            PromptContextCard(prompt: selectedPrompt.prompt)
                                .padding(.horizontal)

                            // Reply options
                            ForEach(replies, id: \.style) { reply in
                                ReplyCardView(
                                    reply: reply,
                                    isSelected: selectedReply?.style == reply.style,
                                    onSelect: { selectedReply = reply },
                                    onEdit: { onEdit(reply) },
                                    onCopy: { copyToClipboard(reply.message) }
                                )
                                .padding(.horizontal)
                            }
                        }
                        .padding(.vertical)
                    }

                    Divider()

                    // Action buttons
                    HStack {
                        if selectedReply != nil {
                            Text("Ready to send")
                                .font(.caption)
                                .foregroundColor(.green)
                        } else {
                            Text("Select a reply to continue")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Button("Edit Selected") {
                            if let selected = selectedReply {
                                onEdit(selected)
                            }
                        }
                        .disabled(selectedReply == nil)

                        Button("Send") {
                            if let selected = selectedReply {
                                onSend(selected)
                            }
                        }
                        .disabled(selectedReply == nil)
                        .keyboardShortcut(.return, modifiers: [])
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                }
                .frame(minWidth: 400)

                // Right: Profile analysis
                if let analysis = analysis {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Text("Profile Insights")
                                .font(.headline)

                            Spacer()

                            Button(action: { showAnalysis.toggle() }) {
                                Image(systemName: showAnalysis ? "chevron.up" : "chevron.down")
                            }
                            .buttonStyle(.plain)
                        }
                        .padding()

                        if showAnalysis {
                            ScrollView {
                                ProfileAnalysisCard(analysis: analysis)
                                    .padding()
                            }
                        }
                    }
                    .frame(minWidth: 300, idealWidth: 350)
                }
            }
        }
        .frame(minWidth: 900, minHeight: 600)
    }

    private func copyToClipboard(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}

/// Card showing the original prompt context
struct PromptContextCard: View {
    let prompt: ProfilePrompt

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Their Prompt")
                .font(.caption)
                .foregroundColor(.secondary)
                .textCase(.uppercase)

            VStack(alignment: .leading, spacing: 4) {
                Text(prompt.question)
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Text(prompt.answer)
                    .font(.body)
                    .fontWeight(.medium)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.purple.opacity(0.1))
        .cornerRadius(12)
    }
}

/// Card for a single reply option
struct ReplyCardView: View {
    let reply: ProfileReply
    let isSelected: Bool
    let onSelect: () -> Void
    let onEdit: () -> Void
    let onCopy: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Style header
            HStack {
                Text(reply.style.icon)
                    .font(.title2)

                VStack(alignment: .leading, spacing: 2) {
                    Text(reply.style.rawValue)
                        .font(.headline)

                    Text(reply.style.description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.blue)
                        .font(.title3)
                }
            }

            Divider()

            // Message
            Text(reply.message)
                .font(.body)
                .padding(.vertical, 8)
                .textSelection(.enabled)

            // Action buttons
            HStack(spacing: 8) {
                Button(action: onCopy) {
                    Label("Copy", systemImage: "doc.on.doc")
                        .font(.caption)
                }
                .buttonStyle(.plain)

                Button(action: onEdit) {
                    Label("Edit", systemImage: "pencil")
                        .font(.caption)
                }
                .buttonStyle(.plain)

                Spacer()

                Text("\(reply.message.count) characters")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(isSelected ? styleColor.opacity(0.15) : Color.secondary.opacity(0.05))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isSelected ? styleColor : Color.clear, lineWidth: 2)
        )
        .onTapGesture {
            onSelect()
        }
    }

    private var styleColor: Color {
        switch reply.style {
        case .witty: return .orange
        case .thoughtful: return .blue
        case .flirty: return .pink
        }
    }
}

/// Card showing profile analysis insights
struct ProfileAnalysisCard: View {
    let analysis: ProfileAnalysis

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Personality summary
            AnalysisSection(
                title: "Personality",
                icon: "person.fill",
                color: .purple,
                content: analysis.personalitySummary
            )

            // Conversation strategy
            AnalysisSection(
                title: "Strategy",
                icon: "lightbulb.fill",
                color: .yellow,
                content: analysis.conversationStrategy
            )

            // Shared interests
            if !analysis.sharedInterests.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Shared Interests", systemImage: "heart.fill")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.pink)

                    FlowLayout(spacing: 8) {
                        ForEach(analysis.sharedInterests, id: \.self) { interest in
                            Text(interest)
                                .font(.caption)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.pink.opacity(0.2))
                                .cornerRadius(16)
                        }
                    }
                }
                .padding()
                .background(Color.pink.opacity(0.1))
                .cornerRadius(12)
            }

            // Conversation tips
            if !analysis.conversationTips.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Tips", systemImage: "checkmark.seal.fill")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.green)

                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(analysis.conversationTips, id: \.self) { tip in
                            HStack(alignment: .top, spacing: 8) {
                                Text("•")
                                    .foregroundColor(.green)
                                Text(tip)
                                    .font(.caption)
                            }
                        }
                    }
                }
                .padding()
                .background(Color.green.opacity(0.1))
                .cornerRadius(12)
            }
        }
    }
}

/// Reusable analysis section component
struct AnalysisSection: View {
    let title: String
    let icon: String
    let color: Color
    let content: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(color)

            Text(content)
                .font(.caption)
                .foregroundColor(.primary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
}

/// Simple flow layout for tags
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowResult(in: proposal.replacingUnspecifiedDimensions().width, subviews: subviews, spacing: spacing)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(in: bounds.width, subviews: subviews, spacing: spacing)
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + result.positions[index].x, y: bounds.minY + result.positions[index].y), proposal: .unspecified)
        }
    }

    struct FlowResult {
        var size: CGSize = .zero
        var positions: [CGPoint] = []

        init(in maxWidth: CGFloat, subviews: Subviews, spacing: CGFloat) {
            var x: CGFloat = 0
            var y: CGFloat = 0
            var lineHeight: CGFloat = 0

            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)

                if x + size.width > maxWidth && x > 0 {
                    x = 0
                    y += lineHeight + spacing
                    lineHeight = 0
                }

                positions.append(CGPoint(x: x, y: y))
                lineHeight = max(lineHeight, size.height)
                x += size.width + spacing
            }

            self.size = CGSize(width: maxWidth, height: y + lineHeight)
        }
    }
}

// MARK: - Preview

struct ReplyOptionsView_Previews: PreviewProvider {
    static var previews: some View {
        ReplyOptionsView(
            selectedPrompt: RankedPrompt(
                prompt: ProfilePrompt(
                    question: "I'm looking for",
                    answer: "Someone to explore hidden coffee shops and debate whether pineapple belongs on pizza",
                    screenPosition: 0
                ),
                score: 92,
                reasoning: "Great conversation hooks",
                conversationAngle: "Ask about coffee or pizza preferences"
            ),
            replies: [
                ProfileReply(style: .witty, message: "I'm team pineapple all the way - what's your stance? Also, I know a great hidden spot in the Mission with the best cortados."),
                ProfileReply(style: .thoughtful, message: "I love the idea of finding hidden coffee gems. What's been your favorite discovery so far?"),
                ProfileReply(style: .flirty, message: "Pineapple on pizza AND coffee adventures? I think we might be soulmates. When's our first coffee date?")
            ],
            analysis: ProfileAnalysis(
                personalitySummary: "Adventurous foodie with strong opinions and a love for coffee culture. Values exploring local spots and engaging debates.",
                conversationStrategy: "Lead with humor about the pizza debate, then pivot to coffee. Show you share their adventurous spirit.",
                sharedInterests: ["Coffee", "Food", "Exploring", "Debate"],
                conversationTips: [
                    "Don't be neutral on the pizza question - pick a side!",
                    "Ask for specific coffee shop recommendations",
                    "Show enthusiasm for trying new places",
                    "Keep it playful, not too serious"
                ]
            ),
            onSend: { _ in },
            onEdit: { _ in },
            onCancel: {}
        )
    }
}
