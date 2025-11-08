import SwiftUI
import AppKit

/// Displays approved screenshots in a horizontal scrolling gallery
struct ScreenshotGalleryView: View {
    let screenshots: [ApprovedScreenshot]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header
            HStack {
                Text("Captured Screenshots")
                    .font(.headline)
                    .foregroundColor(.primary)

                Spacer()

                Text("\(screenshots.count) screenshots")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 12)

            // Horizontal gallery
            if screenshots.isEmpty {
                // Empty state
                VStack(spacing: 12) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)

                    Text("No screenshots captured yet")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    Text("Click 'Next Scroll' to capture your first screenshot")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(40)
            } else {
                // Gallery with screenshots
                ScrollView(.horizontal, showsIndicators: true) {
                    HStack(spacing: 12) {
                        ForEach(screenshots) { screenshot in
                            ScreenshotThumbnailView(screenshot: screenshot)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                }
            }
        }
        .frame(height: 280)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }
}

/// Individual screenshot thumbnail in the gallery
struct ScreenshotThumbnailView: View {
    let screenshot: ApprovedScreenshot

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Screenshot image
            if let cgImage = screenshot.image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
                Image(decorative: cgImage, scale: 1.0)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 140, height: 180)
                    .cornerRadius(6)
                    .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
            } else {
                // Fallback if image can't be displayed
                Rectangle()
                    .fill(Color.secondary.opacity(0.3))
                    .frame(width: 140, height: 180)
                    .cornerRadius(6)
                    .overlay(
                        Image(systemName: "photo")
                            .foregroundColor(.secondary)
                    )
            }

            // OCR text preview (first 2 lines)
            Text(screenshot.ocrText.prefix(80))
                .font(.caption2)
                .foregroundColor(.secondary)
                .lineLimit(2)
                .frame(width: 140, alignment: .leading)

            // Timestamp
            HStack {
                Image(systemName: "clock")
                    .font(.caption2)
                Text(screenshot.formattedTimestamp)
                    .font(.caption2)
            }
            .foregroundColor(.secondary)
        }
        .padding(8)
        .background(Color(NSColor.windowBackgroundColor))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(screenshot.isSelected ? Color.blue : Color.clear, lineWidth: 2)
        )
    }
}

// MARK: - Preview
struct ScreenshotGalleryView_Previews: PreviewProvider {
    static var previews: some View {
        // Preview with empty state
        ScreenshotGalleryView(screenshots: [])
            .frame(width: 800, height: 300)
            .padding()

        // Preview with sample screenshots
        let sampleScreenshots = [
            ApprovedScreenshot(
                image: NSImage(systemSymbolName: "photo", accessibilityDescription: nil) ?? NSImage(),
                ocrText: "Sample OCR text from the first screenshot showing profile information",
                timestamp: Date()
            ),
            ApprovedScreenshot(
                image: NSImage(systemSymbolName: "photo", accessibilityDescription: nil) ?? NSImage(),
                ocrText: "Second screenshot with different text content from Hinge profile",
                timestamp: Date().addingTimeInterval(-120)
            )
        ]

        ScreenshotGalleryView(screenshots: sampleScreenshots)
            .frame(width: 800, height: 300)
            .padding()
    }
}
