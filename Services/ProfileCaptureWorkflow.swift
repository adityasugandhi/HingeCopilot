import Foundation
import AppKit
import SwiftUI

/// State machine for manual profile capture workflow
enum CaptureState: Equatable {
    case idle
    case awaitingScrollApproval
    case scrolling
    case settling
    case capturing
    case processingOCR
    case awaitingTextVerification(text: String)
    case addingToCollection
    case completed
}

@MainActor
class ProfileCaptureWorkflow: ObservableObject {
    // Services
    private let twoFingerScrollService = TwoFingerScrollService.shared
    private let captureService = WindowCaptureService.shared
    private let ocrService = OCRService.shared
    private let scrollEndDetector = ScrollEndDetector.shared

    // State
    @Published var currentState: CaptureState = .idle
    @Published var capturedScreenshots: [ApprovedScreenshot] = []
    @Published var currentPreviewImage: NSImage?
    @Published var currentOCRText: String?

    // End detection
    private var previousOCRText: String?
    private var scrollCount: Int = 0
    private let maxScrollAttempts: Int = 20

    // Configuration
    var windowID: CGWindowID?
    var windowBounds: CGRect = .zero

    /// User requests next scroll
    func requestNextScroll() {
        guard currentState == .idle else { return }
        currentState = .awaitingScrollApproval
        Logger.shared.log("Awaiting scroll approval", emoji: "⏸️")
    }

    /// User approves scroll - execute the full capture workflow
    func approveScrollAndCapture() async {
        // Check max scroll safety
        scrollCount += 1
        if scrollCount >= maxScrollAttempts {
            Logger.shared.log("⚠️ Reached max scroll attempts (\(maxScrollAttempts)). Profile capture may be complete.", emoji: "🛑")
        }

        // Scroll
        currentState = .scrolling
        Logger.shared.log("Performing two-finger scroll (attempt \(scrollCount)/\(maxScrollAttempts))", emoji: "👆👆")

        await twoFingerScrollService.performTwoFingerScroll(
            direction: .down,
            windowBounds: windowBounds,
            distance: 250,
            duration: 0.4
        )

        // Settle
        currentState = .settling
        Logger.shared.log("Waiting for UI to settle (2s)", emoji: "⏱️")
        try? await Task.sleep(nanoseconds: 2_000_000_000) // 2s

        // Capture
        currentState = .capturing
        Logger.shared.log("Capturing screenshot", emoji: "📸")

        guard let windowID = windowID,
              let image = try? await captureService.captureWindow(windowID: windowID) else {
            Logger.shared.log("Failed to capture screenshot", emoji: "❌")
            currentState = .idle
            return
        }

        currentPreviewImage = image

        // OCR
        currentState = .processingOCR
        Logger.shared.log("Processing OCR", emoji: "🔍")

        guard let text = try? await ocrService.recognizeText(from: image) else {
            Logger.shared.log("OCR failed", emoji: "❌")
            currentState = .idle
            return
        }

        currentOCRText = text

        // Check if we've reached the end by comparing with previous text
        if let previousText = previousOCRText {
            let hasReachedEnd = scrollEndDetector.hasReachedEndByText(
                previousText: previousText,
                currentText: text,
                threshold: 0.8
            )

            if hasReachedEnd {
                Logger.shared.log("🎯 END OF PROFILE DETECTED - Text is very similar to previous capture", emoji: "🛑")
                Logger.shared.log("Consider marking capture as complete if you've captured all sections", emoji: "💡")
            }
        }

        // Store current text for next comparison
        previousOCRText = text

        // Await verification
        currentState = .awaitingTextVerification(text: text)
        Logger.shared.log("Awaiting text verification", emoji: "✓")
    }

    /// User approves the OCR text
    func approveText() {
        guard case .awaitingTextVerification = currentState,
              let image = currentPreviewImage,
              let text = currentOCRText else {
            return
        }

        currentState = .addingToCollection

        let approved = ApprovedScreenshot(
            image: image,
            ocrText: text,
            timestamp: Date()
        )

        capturedScreenshots.append(approved)
        Logger.shared.log("Screenshot approved and added to collection (#\(capturedScreenshots.count))", emoji: "✅")

        // Reset for next capture
        currentPreviewImage = nil
        currentOCRText = nil
        currentState = .idle
    }

    /// User requests retry (recapture current position)
    func retryCapture() async {
        Logger.shared.log("Retrying capture", emoji: "🔄")
        currentState = .capturing

        guard let windowID = windowID,
              let image = try? await captureService.captureWindow(windowID: windowID) else {
            Logger.shared.log("Retry capture failed", emoji: "❌")
            currentState = .idle
            return
        }

        currentPreviewImage = image

        // Re-run OCR
        currentState = .processingOCR
        guard let text = try? await ocrService.recognizeText(from: image) else {
            Logger.shared.log("Retry OCR failed", emoji: "❌")
            currentState = .idle
            return
        }

        currentOCRText = text
        currentState = .awaitingTextVerification(text: text)
    }

    /// User skips current screenshot
    func skipCurrent() {
        Logger.shared.log("Skipping current screenshot", emoji: "⏭️")
        currentPreviewImage = nil
        currentOCRText = nil
        currentState = .idle
    }

    /// Mark capture as complete
    func markComplete() {
        currentState = .completed
        Logger.shared.log("Profile capture complete! Total screenshots: \(capturedScreenshots.count)", emoji: "🎉")
    }

    /// Reset workflow
    func reset() {
        currentState = .idle
        capturedScreenshots.removeAll()
        currentPreviewImage = nil
        currentOCRText = nil
        previousOCRText = nil
        scrollCount = 0
        Logger.shared.log("Workflow reset", emoji: "🔄")
    }
}
