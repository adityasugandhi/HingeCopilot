import Foundation
import CoreGraphics
import AppKit

enum ScrollDirection {
    case up
    case down

    var scrollAmount: Int32 {
        switch self {
        case .up: return 10
        case .down: return -10
        }
    }
}

enum ScrollPosition {
    case top
    case middle
    case bottom
}

class ScrollService {
    static let shared = ScrollService()

    private init() {}

    // MARK: - Scroll Window

    func scroll(direction: ScrollDirection, windowBounds: CGRect, amount: Int = 5) async {
        Logger.shared.log("Scrolling iPhone Mirroring \(direction == .up ? "up" : "down") using drag gestures", emoji: "🔄")

        // Calculate center point of iPhone Mirroring window
        let centerX = windowBounds.midX
        let centerY = windowBounds.midY

        // Drag distance (200 pixels = good swipe distance)
        let dragDistance: CGFloat = 200

        // Calculate start and end points for drag gesture
        let startPoint: CGPoint
        let endPoint: CGPoint

        if direction == .down {
            // To scroll DOWN, we swipe UP (drag from bottom to top)
            startPoint = CGPoint(x: centerX, y: centerY + dragDistance / 2)
            endPoint = CGPoint(x: centerX, y: centerY - dragDistance / 2)
        } else {
            // To scroll UP, we swipe DOWN (drag from top to bottom)
            startPoint = CGPoint(x: centerX, y: centerY - dragDistance / 2)
            endPoint = CGPoint(x: centerX, y: centerY + dragDistance / 2)
        }

        Logger.shared.log("Drag from \(startPoint) to \(endPoint)", emoji: "👆")

        // Perform multiple swipes
        for i in 0..<amount {
            Logger.shared.log("Swipe \(i + 1)/\(amount)", emoji: "📲")

            await InputAutomationService.shared.drag(
                from: startPoint,
                to: endPoint,
                duration: 0.3 // 300ms per swipe
            )

            // Wait between swipes to allow UI to settle
            try? await Task.sleep(nanoseconds: 500_000_000) // 500ms
        }

        Logger.shared.log("Scroll complete: \(amount) swipes performed", emoji: "✅")

        // Extra wait for content to fully settle
        try? await Task.sleep(nanoseconds: 300_000_000) // 300ms
    }

    // MARK: - Scroll to Position

    func scrollToPosition(_ position: ScrollPosition, windowBounds: CGRect) async {
        Logger.shared.log("Scrolling to \(position)", emoji: "📍")

        switch position {
        case .top:
            // Scroll up many times to reach the top
            await scroll(direction: .up, windowBounds: windowBounds, amount: 20)
        case .middle:
            // First scroll to top, then scroll down a bit
            await scroll(direction: .up, windowBounds: windowBounds, amount: 20)
            try? await Task.sleep(nanoseconds: 500_000_000) // 500ms
            await scroll(direction: .down, windowBounds: windowBounds, amount: 10)
        case .bottom:
            // Scroll down many times to reach the bottom
            await scroll(direction: .down, windowBounds: windowBounds, amount: 20)
        }

        // Extra wait for content to settle
        try? await Task.sleep(nanoseconds: 500_000_000) // 500ms
    }

    // MARK: - Capture at Multiple Positions

    func captureAtMultiplePositions(windowID: CGWindowID, windowBounds: CGRect) async throws -> [NSImage] {
        var images: [NSImage] = []

        // Positions to capture
        let positions: [ScrollPosition] = [.top, .middle, .bottom]

        for position in positions {
            // Scroll to position
            await scrollToPosition(position, windowBounds: windowBounds)

            // Capture window at this position
            let image = try await WindowCaptureService.shared.captureWindow(windowID: windowID)
            images.append(image)

            Logger.shared.log("Captured image at \(position) position", emoji: "📸")

            // Wait a bit before next scroll
            try? await Task.sleep(nanoseconds: 500_000_000) // 500ms
        }

        return images
    }

    // MARK: - Smart Scroll Detection

    /// Detects if we've reached the end of scrollable content
    func detectScrollEnd(previousImage: NSImage, currentImage: NSImage) async -> Bool {
        // Compare images to see if they're similar (indicating no more content to scroll)
        // This is a simplified version - in production you might want more sophisticated comparison
        guard let prevCGImage = previousImage.cgImage,
              let currCGImage = currentImage.cgImage else {
            return false
        }

        // Simple comparison: if dimensions are different, definitely not the same
        if prevCGImage.width != currCGImage.width || prevCGImage.height != currCGImage.height {
            return false
        }

        // For now, return false to always scroll the predetermined amount
        // Future enhancement: implement pixel comparison
        return false
    }

    // MARK: - Reset Scroll Position

    func resetScrollPosition(windowBounds: CGRect) async {
        Logger.shared.log("Resetting scroll position to top", emoji: "⬆️")
        await scrollToPosition(.top, windowBounds: windowBounds)
    }
}
