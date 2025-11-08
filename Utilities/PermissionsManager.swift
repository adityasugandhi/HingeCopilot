import Foundation
import AppKit
import CoreGraphics
import ScreenCaptureKit

class PermissionsManager: ObservableObject {
    static let shared = PermissionsManager()

    @Published var hasAccessibility: Bool = false
    @Published var hasScreenRecording: Bool = false
    @Published var hasInputMonitoring: Bool = false

    private init() {
        checkAllPermissions()
    }

    // MARK: - Check All Permissions

    func checkAllPermissions() {
        hasAccessibility = hasAccessibilityPermission()
        hasScreenRecording = hasScreenRecordingPermission()
        hasInputMonitoring = hasInputMonitoringPermission()

        logPermissionStatus()
    }

    // MARK: - Accessibility Permission

    func hasAccessibilityPermission() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: false] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        let _ = AXIsProcessTrustedWithOptions(options)
        Logger.shared.log("Requesting Accessibility permission", emoji: "🔐")
    }

    // MARK: - Screen Recording Permission

    func hasScreenRecordingPermission() -> Bool {
        // Attempt to capture a small portion of the screen
        // Note: This still works on macOS 15+ for permission checking
        // even though CGWindowListCreateImage is deprecated
        if let image = CGWindowListCreateImage(
            CGRect(x: 0, y: 0, width: 1, height: 1),
            .optionOnScreenOnly,
            kCGNullWindowID,
            [.boundsIgnoreFraming]
        ) {
            return image.width > 0
        }
        return false
    }

    @available(macOS 12.3, *)
    func hasScreenRecordingPermissionAsync() async -> Bool {
        // Modern async check using ScreenCaptureKit
        do {
            let _ = try await SCShareableContent.excludingDesktopWindows(
                true,
                onScreenWindowsOnly: true
            )
            return true
        } catch {
            return false
        }
    }

    func requestScreenRecordingPermission() {
        // The system will prompt automatically when we try to capture
        _ = hasScreenRecordingPermission()
        Logger.shared.log("Requesting Screen Recording permission (will prompt on first capture)", emoji: "🔐")
    }

    // MARK: - Input Monitoring Permission

    func hasInputMonitoringPermission() -> Bool {
        // This is typically bundled with Accessibility on modern macOS
        // For a more accurate check, we'd need to attempt to listen for events
        return hasAccessibilityPermission()
    }

    func requestInputMonitoringPermission() {
        Logger.shared.log("Input Monitoring permission (use Accessibility)", emoji: "🔐")
        requestAccessibilityPermission()
    }

    // MARK: - Open System Preferences

    func openSystemPreferences(for permission: PermissionType) {
        let url: String

        switch permission {
        case .accessibility:
            url = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        case .screenRecording:
            url = "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
        case .inputMonitoring:
            url = "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent"
        }

        if let settingsURL = URL(string: url) {
            NSWorkspace.shared.open(settingsURL)
            Logger.shared.log("Opening System Preferences for \(permission)", emoji: "⚙️")
        }
    }

    // MARK: - Permission Status

    func logPermissionStatus() {
        Logger.shared.section("Permission Status", emoji: "🔐")
        Logger.shared.log("Accessibility: \(hasAccessibility ? "✅ Granted" : "❌ Denied")", emoji: hasAccessibility ? "✅" : "❌")
        Logger.shared.log("Screen Recording: \(hasScreenRecording ? "✅ Granted" : "❌ Denied")", emoji: hasScreenRecording ? "✅" : "❌")
        Logger.shared.log("Input Monitoring: \(hasInputMonitoring ? "✅ Granted" : "❌ Denied")", emoji: hasInputMonitoring ? "✅" : "❌")
        Logger.shared.separator()
    }

    func allPermissionsGranted() -> Bool {
        return hasAccessibility && hasScreenRecording && hasInputMonitoring
    }

    func getMissingPermissions() -> [PermissionType] {
        var missing: [PermissionType] = []

        if !hasAccessibility {
            missing.append(.accessibility)
        }
        if !hasScreenRecording {
            missing.append(.screenRecording)
        }
        if !hasInputMonitoring {
            missing.append(.inputMonitoring)
        }

        return missing
    }
}

// MARK: - Permission Type

enum PermissionType: String, CaseIterable {
    case accessibility = "Accessibility"
    case screenRecording = "Screen Recording"
    case inputMonitoring = "Input Monitoring"

    var description: String {
        switch self {
        case .accessibility:
            return "Required for hotkey monitoring and input automation"
        case .screenRecording:
            return "Required for capturing the iPhone Mirroring window"
        case .inputMonitoring:
            return "Required for keyboard input automation"
        }
    }

    var icon: String {
        switch self {
        case .accessibility:
            return "hand.point.up.left.fill"
        case .screenRecording:
            return "rectangle.on.rectangle"
        case .inputMonitoring:
            return "keyboard.fill"
        }
    }
}
