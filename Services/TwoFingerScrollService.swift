import Foundation
import CoreGraphics
import AppKit

/// Service for simulating two-finger scroll gestures (like trackpad scrolling)
class TwoFingerScrollService {
    static let shared = TwoFingerScrollService()

    private init() {}

    /// Performs a two-finger scroll gesture
    /// This simulates natural trackpad scrolling behavior using scroll wheel events
    func performTwoFingerScroll(
        direction: ScrollDirection,
        windowBounds: CGRect,
        distance: CGFloat = 250,
        duration: TimeInterval = 0.4
    ) async {
        Logger.shared.log("Performing two-finger scroll \(direction == .up ? "up" : "down") with scroll events", emoji: "👆👆")

        // First, move cursor to center of window (required for scroll events to target the window)
        let centerX = windowBounds.midX
        let centerY = windowBounds.midY
        let centerPoint = CGPoint(x: centerX, y: centerY)

        // Move cursor to center without clicking
        if let moveCursor = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: centerPoint, mouseButton: .left) {
            moveCursor.post(tap: .cghidEventTap)
            try? await Task.sleep(nanoseconds: 50_000_000) // 50ms to ensure cursor is positioned
        }

        // Perform smooth scroll with multiple small increments
        await performSmoothScroll(direction: direction, distance: distance, duration: duration)

        Logger.shared.log("Two-finger scroll complete", emoji: "✅")
    }

    /// Performs smooth scroll using scroll wheel events (like trackpad two-finger scroll)
    private func performSmoothScroll(
        direction: ScrollDirection,
        distance: CGFloat,
        duration: TimeInterval
    ) async {
        let steps = 20 // More steps for smoother scrolling
        let stepDuration = duration / Double(steps)
        let stepDelayNanos = UInt64(stepDuration * 1_000_000_000)

        // Calculate scroll delta per step (in pixels)
        // Negative values scroll down (like swiping up on trackpad)
        let totalDelta = direction == .down ? -Int32(distance) : Int32(distance)
        let deltaPerStep = totalDelta / Int32(steps)

        Logger.shared.log("Scroll: \(steps) steps, \(deltaPerStep) pixels per step", emoji: "📊")

        for step in 1...steps {
            // Create scroll wheel event
            // wheelCount: 1 for vertical scroll only
            // wheel1: vertical scroll delta (negative = scroll down)
            guard let scrollEvent = CGEvent(
                scrollWheelEvent2Source: nil,
                units: .pixel, // Use pixel units for smooth trackpad-like scrolling
                wheelCount: 1,
                wheel1: deltaPerStep,
                wheel2: 0,
                wheel3: 0
            ) else {
                Logger.shared.log("Failed to create scroll event", emoji: "❌")
                continue
            }

            // Set continuous scroll property (simulates trackpad momentum)
            scrollEvent.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)

            // Post the scroll event
            scrollEvent.post(tap: .cghidEventTap)

            try? await Task.sleep(nanoseconds: stepDelayNanos)
        }
    }
}
