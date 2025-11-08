import SwiftUI
import AppKit

/// Modal view for verifying OCR text before adding screenshot to collection
struct OCRVerificationView: View {
    let screenshot: NSImage
    let ocrText: String
    let onApprove: () -> Void
    let onRetry: () -> Void
    let onSkip: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            // Header
            HStack {
                Image(systemName: "text.viewfinder")
                    .font(.title2)
                    .foregroundColor(.blue)

                Text("Verify OCR Text")
                    .font(.title2)
                    .fontWeight(.semibold)

                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)

            // Content
            HStack(alignment: .top, spacing: 20) {
                // Screenshot preview
                VStack(alignment: .leading, spacing: 8) {
                    Text("Screenshot Preview")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    if let cgImage = screenshot.cgImage(forProposedRect: nil, context: nil, hints: nil) {
                        Image(decorative: cgImage, scale: 1.0)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 200, height: 300)
                            .cornerRadius(8)
                            .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
                    } else {
                        Rectangle()
                            .fill(Color.secondary.opacity(0.3))
                            .frame(width: 200, height: 300)
                            .cornerRadius(8)
                    }
                }

                // OCR text display
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Extracted Text")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Spacer()

                        Text("\(ocrText.count) characters")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }

                    ScrollView {
                        Text(ocrText)
                            .font(.system(.body, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color(NSColor.textBackgroundColor))
                            .cornerRadius(6)
                    }
                    .frame(height: 300)

                    Text("Tip: Review the text to ensure OCR accuracy")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .italic()
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)

            Divider()

            // Action buttons
            HStack(spacing: 12) {
                // Skip button
                Button(action: {
                    dismiss()
                    onSkip()
                }) {
                    Label("Skip", systemImage: "forward.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .keyboardShortcut(.cancelAction)

                // Retry button
                Button(action: {
                    dismiss()
                    onRetry()
                }) {
                    Label("Retry Capture", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .keyboardShortcut("r", modifiers: .command)

                // Approve button (primary action)
                Button(action: {
                    dismiss()
                    onApprove()
                }) {
                    Label("Approve & Add", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .frame(width: 650, height: 500)
        .background(Color(NSColor.windowBackgroundColor))
    }
}

// MARK: - Preview
struct OCRVerificationView_Previews: PreviewProvider {
    static var previews: some View {
        OCRVerificationView(
            screenshot: NSImage(systemSymbolName: "photo", accessibilityDescription: nil) ?? NSImage(),
            ocrText: """
            Sarah, 28

            Lives in San Francisco
            Teacher

            I'm looking for:
            Someone who can make me laugh

            Interests:
            Hiking, Coffee, Reading, Travel

            My simple pleasures:
            A good book and a cup of coffee on a rainy day
            """,
            onApprove: {
                print("Approved")
            },
            onRetry: {
                print("Retry")
            },
            onSkip: {
                print("Skip")
            }
        )
    }
}
