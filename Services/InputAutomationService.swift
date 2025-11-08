import Foundation
import CoreGraphics
import AppKit

enum InputAutomationError: Error {
    case clickFailed
    case pasteFailed
    case invalidCoordinates

    var localizedDescription: String {
        switch self {
        case .clickFailed:
            return "Failed to perform click"
        case .pasteFailed:
            return "Failed to paste text"
        case .invalidCoordinates:
            return "Invalid coordinates for click"
        }
    }
}

class InputAutomationService {
    static let shared = InputAutomationService()

    private init() {}

    // MARK: - Click at Point

    func click(at point: CGPoint) async throws {
        Logger.shared.log("Clicking at point: \(point)", emoji: "👆")

        // Create mouse down event
        guard let mouseDown = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseDown,
            mouseCursorPosition: point,
            mouseButton: .left
        ) else {
            throw InputAutomationError.clickFailed
        }

        // Create mouse up event
        guard let mouseUp = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseUp,
            mouseCursorPosition: point,
            mouseButton: .left
        ) else {
            throw InputAutomationError.clickFailed
        }

        // Post the events
        mouseDown.post(tap: .cghidEventTap)
        try? await Task.sleep(nanoseconds: 50_000_000) // 50ms
        mouseUp.post(tap: .cghidEventTap)

        // Wait for click to register
        try? await Task.sleep(nanoseconds: 200_000_000) // 200ms
    }

    // MARK: - Double Click

    func doubleClick(at point: CGPoint) async throws {
        Logger.shared.log("Double-clicking at point: \(point)", emoji: "👆👆")

        try await click(at: point)
        try? await Task.sleep(nanoseconds: 100_000_000) // 100ms
        try await click(at: point)
    }

    // MARK: - Copy to Clipboard

    func copyToClipboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        Logger.shared.log("Copied to clipboard: \(text.prefix(50))...", emoji: "📋")
    }

    // MARK: - Paste from Clipboard

    func paste() async throws {
        Logger.shared.log("Pasting from clipboard (Cmd+V)", emoji: "📝")

        // Send Cmd+V
        try await sendKeyCombo(key: .v, modifiers: .maskCommand)

        // Wait for paste to complete
        try? await Task.sleep(nanoseconds: 300_000_000) // 300ms
    }

    // MARK: - Send Key Combination

    func sendKeyCombo(key: KeyCode, modifiers: CGEventFlags) async throws {
        let keyCode = key.rawValue

        // Key down
        guard let keyDownEvent = CGEvent(
            keyboardEventSource: nil,
            virtualKey: keyCode,
            keyDown: true
        ) else {
            throw InputAutomationError.pasteFailed
        }
        keyDownEvent.flags = modifiers
        keyDownEvent.post(tap: .cghidEventTap)

        try? await Task.sleep(nanoseconds: 50_000_000) // 50ms

        // Key up
        guard let keyUpEvent = CGEvent(
            keyboardEventSource: nil,
            virtualKey: keyCode,
            keyDown: false
        ) else {
            throw InputAutomationError.pasteFailed
        }
        keyUpEvent.flags = modifiers
        keyUpEvent.post(tap: .cghidEventTap)
    }

    // MARK: - Type Text (Alternative to Paste)

    func typeText(_ text: String) async throws {
        Logger.shared.log("Typing text: \(text.prefix(50))...", emoji: "⌨️")

        for char in text {
            let string = String(char)
            let data = Data(string.utf8)

            guard let keyDownEvent = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: true) else {
                continue
            }
            keyDownEvent.keyboardSetUnicodeString(stringLength: data.count, unicodeString: data.withUnsafeBytes { $0.bindMemory(to: UniChar.self).baseAddress })
            keyDownEvent.post(tap: .cghidEventTap)

            try? await Task.sleep(nanoseconds: 30_000_000) // 30ms between characters

            guard let keyUpEvent = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: false) else {
                continue
            }
            keyUpEvent.keyboardSetUnicodeString(stringLength: data.count, unicodeString: data.withUnsafeBytes { $0.bindMemory(to: UniChar.self).baseAddress })
            keyUpEvent.post(tap: .cghidEventTap)
        }
    }

    // MARK: - Complete Workflow: Click, Paste, Send

    func injectAndSend(
        text: String,
        textFieldPoint: CGPoint,
        sendButtonPoint: CGPoint
    ) async throws {
        Logger.shared.log("Starting inject and send workflow", emoji: "🚀")

        // Step 1: Click on text field
        try await click(at: textFieldPoint)
        Logger.shared.log("Clicked text field", emoji: "✅")

        try? await Task.sleep(nanoseconds: 500_000_000) // 500ms

        // Step 2: Copy text to clipboard
        copyToClipboard(text)

        try? await Task.sleep(nanoseconds: 200_000_000) // 200ms

        // Step 3: Paste (Cmd+V)
        try await paste()
        Logger.shared.log("Pasted text", emoji: "✅")

        try? await Task.sleep(nanoseconds: 500_000_000) // 500ms

        // Step 4: Click send button
        try await click(at: sendButtonPoint)
        Logger.shared.log("Clicked send button", emoji: "✅")

        try? await Task.sleep(nanoseconds: 300_000_000) // 300ms

        Logger.shared.log("Inject and send completed successfully", emoji: "🎉")
    }

    // MARK: - Get Current Mouse Position (for calibration)

    func getCurrentMousePosition() -> CGPoint {
        return NSEvent.mouseLocation
    }

    // MARK: - Move Mouse to Point (for debugging)

    func moveMouse(to point: CGPoint) async {
        guard let moveEvent = CGEvent(
            mouseEventSource: nil,
            mouseType: .mouseMoved,
            mouseCursorPosition: point,
            mouseButton: .left
        ) else {
            return
        }

        moveEvent.post(tap: .cghidEventTap)
        try? await Task.sleep(nanoseconds: 100_000_000) // 100ms
    }

    // MARK: - Drag Gesture (for scrolling/swiping)

    /// Performs a drag gesture from one point to another
    /// This simulates a touch swipe gesture for iPhone Mirroring
    func drag(from startPoint: CGPoint, to endPoint: CGPoint, duration: TimeInterval = 0.3) async {
        Logger.shared.log("Dragging from \(startPoint) to \(endPoint)", emoji: "👆📲")

        // Calculate the number of steps for smooth animation
        let steps = 15
        let stepDuration = duration / Double(steps)
        let stepDelayNanos = UInt64(stepDuration * 1_000_000_000)

        // Calculate delta for each step
        let deltaX = (endPoint.x - startPoint.x) / CGFloat(steps)
        let deltaY = (endPoint.y - startPoint.y) / CGFloat(steps)

        // Mouse down at start point
        guard let mouseDown = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseDown,
            mouseCursorPosition: startPoint,
            mouseButton: .left
        ) else {
            Logger.shared.log("Failed to create mouse down event", emoji: "❌")
            return
        }
        mouseDown.post(tap: .cghidEventTap)
        try? await Task.sleep(nanoseconds: 10_000_000) // 10ms

        // Move mouse in steps from start to end
        for step in 1...steps {
            let currentPoint = CGPoint(
                x: startPoint.x + (deltaX * CGFloat(step)),
                y: startPoint.y + (deltaY * CGFloat(step))
            )

            guard let dragEvent = CGEvent(
                mouseEventSource: nil,
                mouseType: .leftMouseDragged,
                mouseCursorPosition: currentPoint,
                mouseButton: .left
            ) else {
                continue
            }

            dragEvent.post(tap: .cghidEventTap)
            try? await Task.sleep(nanoseconds: stepDelayNanos)
        }

        // Mouse up at end point
        guard let mouseUp = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseUp,
            mouseCursorPosition: endPoint,
            mouseButton: .left
        ) else {
            Logger.shared.log("Failed to create mouse up event", emoji: "❌")
            return
        }
        mouseUp.post(tap: .cghidEventTap)

        Logger.shared.log("Drag gesture completed", emoji: "✅")
    }
}

// MARK: - Key Codes

enum KeyCode: CGKeyCode {
    case a = 0x00
    case b = 0x0B
    case c = 0x08
    case d = 0x02
    case e = 0x0E
    case f = 0x03
    case g = 0x05
    case h = 0x04
    case i = 0x22
    case j = 0x26
    case k = 0x28
    case l = 0x25
    case m = 0x2E
    case n = 0x2D
    case o = 0x1F
    case p = 0x23
    case q = 0x0C
    case r = 0x0F
    case s = 0x01
    case t = 0x11
    case u = 0x20
    case v = 0x09
    case w = 0x0D
    case x = 0x07
    case y = 0x10
    case z = 0x06

    case returnKey = 0x24
    case tab = 0x30
    case space = 0x31
    case delete = 0x33
    case escape = 0x35
}
