import Foundation
import AppKit
import Vision

/// Service for intelligently scrolling through profiles and detecting when scrolling is complete
/// Uses image similarity comparison to detect duplicate screenshots (end of profile)
@MainActor
class SmartScrollService {
    private let windowCaptureService = WindowCaptureService.shared
    private let scrollService = ScrollService.shared
    private let similarityThreshold: Double = 0.95 // 95% similarity = duplicate (more strict)
    private let scrollAmount: Int = 30 // scroll amount (30 events × 10 pixels = 300 pixels)
    private let scrollDelay: TimeInterval = 2.5 // delay between scrolls (give UI time to settle)

    enum SmartScrollError: LocalizedError {
        case noWindowBounds
        case failedToCapture
        case tooFewScreenshots

        var errorDescription: String? {
            switch self {
            case .noWindowBounds:
                return "Window bounds not set"
            case .failedToCapture:
                return "Failed to capture screenshot"
            case .tooFewScreenshots:
                return "Captured fewer than 3 screenshots"
            }
        }
    }

    /// Captures the entire profile by scrolling and detecting duplicates
    /// - Parameters:
    ///   - windowID: The window ID to capture from
    ///   - windowBounds: The bounds of the window for scroll positioning
    ///   - onProgress: Callback for progress updates (current screenshot count)
    /// - Returns: Array of unique screenshots (typically 6-9 images)
    func captureFullProfile(
        windowID: CGWindowID,
        windowBounds: CGRect,
        onProgress: ((Int) -> Void)? = nil
    ) async throws -> [NSImage] {
        guard windowBounds != .zero else {
            throw SmartScrollError.noWindowBounds
        }

        var screenshots: [NSImage] = []
        var consecutiveDuplicates = 0
        let maxScreenshots = 15 // safety limit
        let minScreenshots = 3 // minimum required screenshots

        Logger.shared.log("Starting smart profile capture", emoji: "📸")

        // Capture first screenshot (top of profile)
        Logger.shared.log("Capturing first screenshot", emoji: "📸")
        guard let firstImage = try? await windowCaptureService.captureWindow(windowID: windowID) else {
            Logger.shared.log("Failed to capture first screenshot", emoji: "❌")
            throw SmartScrollError.failedToCapture
        }
        screenshots.append(firstImage)
        Logger.shared.log("First screenshot captured successfully", emoji: "✅")
        onProgress?(screenshots.count)

        // Scroll and capture until we detect end of profile
        while screenshots.count < maxScreenshots {
            // Scroll down
            Logger.shared.log("Scrolling down (iteration \(screenshots.count + 1))", emoji: "⬇️")
            await scrollService.scroll(
                direction: .down,
                windowBounds: windowBounds,
                amount: scrollAmount
            )

            // Wait for UI to settle
            Logger.shared.log("Waiting \(scrollDelay)s for UI to settle", emoji: "⏱️")
            try await Task.sleep(nanoseconds: UInt64(scrollDelay * 1_000_000_000))

            // Capture new screenshot
            Logger.shared.log("Attempting screenshot capture", emoji: "📸")
            guard let newImage = try? await windowCaptureService.captureWindow(windowID: windowID) else {
                Logger.shared.log("Failed to capture screenshot, skipping", emoji: "⚠️")
                continue
            }
            Logger.shared.log("Screenshot captured successfully", emoji: "✅")

            // Compare with previous screenshot
            let previousImage = screenshots.last!
            let similarity = try await calculateImageSimilarity(previousImage, newImage)

            Logger.shared.log("Similarity: \(Int(similarity * 100))%", emoji: "🔍")

            if similarity >= similarityThreshold {
                // Duplicate detected
                consecutiveDuplicates += 1
                Logger.shared.log("Duplicate detected (\(consecutiveDuplicates)/2), similarity: \(Int(similarity * 100))%", emoji: "🔄")

                // Only stop if we have minimum screenshots AND 2 consecutive duplicates
                if screenshots.count >= minScreenshots && consecutiveDuplicates >= 2 {
                    // End of profile reached
                    Logger.shared.log("Profile end detected. Captured \(screenshots.count) screenshots", emoji: "✅")
                    break
                } else if consecutiveDuplicates >= 2 && screenshots.count < minScreenshots {
                    Logger.shared.log("Duplicates detected but only have \(screenshots.count) screenshots, continuing...", emoji: "⚠️")
                    consecutiveDuplicates = 0 // Reset to keep trying
                }
            } else {
                // New unique content
                screenshots.append(newImage)
                consecutiveDuplicates = 0
                onProgress?(screenshots.count)
                Logger.shared.log("Captured screenshot \(screenshots.count), similarity: \(Int(similarity * 100))%", emoji: "📸")
            }
        }

        // Validate we got enough screenshots
        guard screenshots.count >= 3 else {
            throw SmartScrollError.tooFewScreenshots
        }

        Logger.shared.log("Profile capture complete: \(screenshots.count) screenshots", emoji: "🎉")
        return screenshots
    }

    /// Calculates similarity between two images using perceptual hashing
    /// - Returns: Similarity score from 0.0 (completely different) to 1.0 (identical)
    private func calculateImageSimilarity(_ image1: NSImage, _ image2: NSImage) async throws -> Double {
        // Convert to CGImage
        guard let cgImage1 = image1.cgImage(forProposedRect: nil, context: nil, hints: nil),
              let cgImage2 = image2.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return 0.0
        }

        // Quick size check - if dimensions match exactly, do pixel comparison
        if cgImage1.width == cgImage2.width && cgImage1.height == cgImage2.height {
            return try await compareImagesPixelwise(cgImage1, cgImage2)
        }

        // If sizes differ significantly, likely different content
        let sizeRatio = Double(min(cgImage1.width, cgImage2.width)) / Double(max(cgImage1.width, cgImage2.width))
        if sizeRatio < 0.9 {
            return 0.0
        }

        // Use perceptual hash comparison for similar-sized images
        return try await compareImagesPerceptualHash(cgImage1, cgImage2)
    }

    /// Pixel-wise comparison for identical dimensions
    private func compareImagesPixelwise(_ cgImage1: CGImage, _ cgImage2: CGImage) async throws -> Double {
        // Use Vision framework's image similarity
        let request1 = VNGenerateImageFeaturePrintRequest()
        let request2 = VNGenerateImageFeaturePrintRequest()

        let handler1 = VNImageRequestHandler(cgImage: cgImage1, options: [:])
        let handler2 = VNImageRequestHandler(cgImage: cgImage2, options: [:])

        try handler1.perform([request1])
        try handler2.perform([request2])

        guard let observation1 = request1.results?.first as? VNFeaturePrintObservation,
              let observation2 = request2.results?.first as? VNFeaturePrintObservation else {
            return 0.0
        }

        var distance: Float = 0
        try observation1.computeDistance(&distance, to: observation2)

        // Convert distance to similarity (distance is 0-2, we want 0-1 similarity)
        // Distance of 0 = identical, distance of 2 = completely different
        let similarity = 1.0 - Double(min(distance, 2.0)) / 2.0

        return similarity
    }

    /// Perceptual hash comparison for different-sized images
    private func compareImagesPerceptualHash(_ cgImage1: CGImage, _ cgImage2: CGImage) async throws -> Double {
        // Resize both to same small size for comparison
        let targetSize = CGSize(width: 64, height: 64)

        guard let resized1 = resizeImage(cgImage1, to: targetSize),
              let resized2 = resizeImage(cgImage2, to: targetSize) else {
            return 0.0
        }

        // Use pixel-wise comparison on resized images
        return try await compareImagesPixelwise(resized1, resized2)
    }

    /// Resize CGImage to target size
    private func resizeImage(_ cgImage: CGImage, to size: CGSize) -> CGImage? {
        let width = Int(size.width)
        let height = Int(size.height)

        guard let colorSpace = cgImage.colorSpace,
              let context = CGContext(
                data: nil,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
            return nil
        }

        context.interpolationQuality = .high
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        return context.makeImage()
    }

    /// Scrolls back to the top of the profile
    func scrollToTop(in windowBounds: CGRect) async throws {
        guard windowBounds != .zero else {
            throw SmartScrollError.noWindowBounds
        }

        Logger.shared.log("Scrolling back to top", emoji: "⬆️")

        // Scroll up multiple times to ensure we're at the top
        for _ in 0..<10 {
            await scrollService.scroll(direction: .up, windowBounds: windowBounds, amount: scrollAmount)
            try await Task.sleep(nanoseconds: 300_000_000) // 0.3s between scrolls
        }
    }
}
