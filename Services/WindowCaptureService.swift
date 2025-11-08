import Foundation
import CoreGraphics
import AppKit
import ScreenCaptureKit

enum WindowCaptureError: Error {
    case windowNotFound
    case captureFailedPermission
    case captureFailed

    var localizedDescription: String {
        switch self {
        case .windowNotFound:
            return "iPhone Mirroring window not found"
        case .captureFailedPermission:
            return "Screen recording permission denied"
        case .captureFailed:
            return "Failed to capture window"
        }
    }
}

class WindowCaptureService {
    static let shared = WindowCaptureService()

    private init() {}

    // MARK: - Find iPhone Mirroring Window

    func findIPhoneMirroringWindow() -> CGWindowID? {
        let options = CGWindowListOption(arrayLiteral: .excludeDesktopElements, .optionOnScreenOnly)
        guard let windowList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return nil
        }

        // Search for window with "iPhone Mirroring" or similar title
        for window in windowList {
            if let windowName = window[kCGWindowName as String] as? String,
               let windowOwner = window[kCGWindowOwnerName as String] as? String,
               let windowID = window[kCGWindowNumber as String] as? CGWindowID {

                // Check if it's the iPhone Mirroring window
                if windowName.contains("iPhone") || windowOwner.contains("iPhone") ||
                   windowName.contains("Mirroring") || windowOwner.contains("Mirroring") {
                    Logger.shared.log("Found window: \(windowName) owned by \(windowOwner)", emoji: "🪟")
                    return windowID
                }
            }
        }

        Logger.shared.log("iPhone Mirroring window not found", emoji: "⚠️")
        return nil
    }

    // MARK: - Get Window Bounds

    func getWindowBounds(for windowID: CGWindowID) -> CGRect? {
        let options = CGWindowListOption(arrayLiteral: .excludeDesktopElements, .optionOnScreenOnly)
        guard let windowList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return nil
        }

        for window in windowList {
            if let id = window[kCGWindowNumber as String] as? CGWindowID,
               id == windowID,
               let bounds = window[kCGWindowBounds as String] as? [String: CGFloat] {
                return CGRect(
                    x: bounds["X"] ?? 0,
                    y: bounds["Y"] ?? 0,
                    width: bounds["Width"] ?? 0,
                    height: bounds["Height"] ?? 0
                )
            }
        }

        return nil
    }

    // MARK: - ScreenCaptureKit Helper Methods

    @available(macOS 12.3, *)
    private func findSCWindow(for windowID: CGWindowID) async throws -> SCWindow {
        let content = try await SCShareableContent.excludingDesktopWindows(
            false,
            onScreenWindowsOnly: true
        )

        guard let window = content.windows.first(where: { $0.windowID == windowID }) else {
            Logger.shared.log("Window ID \(windowID) not found in SCShareableContent", emoji: "⚠️")
            throw WindowCaptureError.windowNotFound
        }

        return window
    }

    @available(macOS 12.3, *)
    func findIPhoneMirroringWindowModern() async throws -> SCWindow? {
        let content = try await SCShareableContent.excludingDesktopWindows(
            false,
            onScreenWindowsOnly: true
        )

        // Search for iPhone Mirroring window
        for window in content.windows {
            // Check window title
            if let title = window.title,
               (title.contains("iPhone") || title.contains("Mirroring")) {
                Logger.shared.log("Found window: \(title) owned by \(window.owningApplication?.applicationName ?? "Unknown")", emoji: "🪟")
                return window
            }

            // Check application name
            if let appName = window.owningApplication?.applicationName,
               (appName.contains("iPhone") || appName.contains("Mirroring")) {
                Logger.shared.log("Found window owned by: \(appName)", emoji: "🪟")
                return window
            }
        }

        Logger.shared.log("iPhone Mirroring window not found", emoji: "⚠️")
        return nil
    }

    // MARK: - Capture Window (Modern - ScreenCaptureKit)

    @available(macOS 14.0, *)
    private func captureWindowModern(windowID: CGWindowID) async throws -> NSImage {
        // Find the SCWindow object
        let scWindow = try await findSCWindow(for: windowID)

        // Create content filter for specific window
        let filter = SCContentFilter(desktopIndependentWindow: scWindow)

        // Configure capture settings
        let config = SCStreamConfiguration()
        config.width = Int(filter.contentRect.width * CGFloat(filter.pointPixelScale))
        config.height = Int(filter.contentRect.height * CGFloat(filter.pointPixelScale))
        config.showsCursor = false
        config.ignoreShadowsSingleWindow = false
        config.captureResolution = .best

        // Capture the image
        let cgImage = try await SCScreenshotManager.captureImage(
            contentFilter: filter,
            configuration: config
        )

        let image = NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
        Logger.shared.log("Captured window image (ScreenCaptureKit): \(cgImage.width)x\(cgImage.height)", emoji: "📸")
        return image
    }

    // MARK: - Capture Window (Legacy - CGWindowListCreateImage)

    @available(macOS, deprecated: 15.0, message: "Use ScreenCaptureKit instead")
    private func captureWindowLegacy(windowID: CGWindowID) async throws -> NSImage {
        guard let cgImage = CGWindowListCreateImage(
            .null,
            .optionIncludingWindow,
            windowID,
            [.boundsIgnoreFraming, .bestResolution]
        ) else {
            throw WindowCaptureError.captureFailed
        }

        let image = NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
        Logger.shared.log("Captured window image (legacy): \(cgImage.width)x\(cgImage.height)", emoji: "📸")
        return image
    }

    // MARK: - Capture Window (Public API)

    func captureWindow(windowID: CGWindowID) async throws -> NSImage {
        if #available(macOS 14.0, *) {
            // Use modern ScreenCaptureKit
            return try await captureWindowModern(windowID: windowID)
        } else {
            // Fallback to legacy API
            return try await captureWindowLegacy(windowID: windowID)
        }
    }

    // MARK: - Capture Specific Region

    func captureRegion(windowID: CGWindowID, region: CGRect) async throws -> NSImage {
        // First capture the entire window
        let fullImage = try await captureWindow(windowID: windowID)

        guard let cgImage = fullImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw WindowCaptureError.captureFailed
        }

        // Crop to the specific region
        guard let croppedCGImage = cgImage.cropping(to: region) else {
            throw WindowCaptureError.captureFailed
        }

        let croppedImage = NSImage(cgImage: croppedCGImage, size: NSSize(width: croppedCGImage.width, height: croppedCGImage.height))
        Logger.shared.log("Captured region: \(region)", emoji: "✂️")
        return croppedImage
    }

    // MARK: - Save Image for Debugging

    func saveImage(_ image: NSImage, filename: String) {
        guard let data = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: data),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            return
        }

        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        try? pngData.write(to: url)
        Logger.shared.log("Saved debug image to: \(url.path)", emoji: "💾")
    }
}

extension NSImage {
    var cgImage: CGImage? {
        var rect = CGRect(origin: .zero, size: self.size)
        return self.cgImage(forProposedRect: &rect, context: nil, hints: nil)
    }
}
