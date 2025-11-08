#!/usr/bin/env swift

import Foundation
import CoreGraphics
import AppKit

print("🪟 Testing Window Capture Functionality\n")

// List all windows
func listAllWindows() -> [(id: CGWindowID, name: String, owner: String, bounds: CGRect)] {
    let options = CGWindowListOption(arrayLiteral: .excludeDesktopElements, .optionOnScreenOnly)
    guard let windowList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
        return []
    }

    var windows: [(id: CGWindowID, name: String, owner: String, bounds: CGRect)] = []

    for window in windowList {
        let windowName = window[kCGWindowName as String] as? String ?? ""
        let windowOwner = window[kCGWindowOwnerName as String] as? String ?? ""
        let windowID = window[kCGWindowNumber as String] as? CGWindowID ?? 0
        let boundsDict = window[kCGWindowBounds as String] as? [String: CGFloat] ?? [:]

        let bounds = CGRect(
            x: boundsDict["X"] ?? 0,
            y: boundsDict["Y"] ?? 0,
            width: boundsDict["Width"] ?? 0,
            height: boundsDict["Height"] ?? 0
        )

        // Only include windows with names or significant size
        if !windowName.isEmpty || bounds.width > 100 {
            windows.append((id: windowID, name: windowName, owner: windowOwner, bounds: bounds))
        }
    }

    return windows
}

// Test 1: List all windows
print("Test 1: Listing All Windows")
print("─────────────────────────────────────")

let windows = listAllWindows()
print("Found \(windows.count) windows\n")

// Group by owner and show first 20
var shown = 0
var lastOwner = ""

for window in windows where shown < 20 {
    if window.owner != lastOwner {
        print("\n[\(window.owner)]")
        lastOwner = window.owner
    }

    let nameStr = window.name.isEmpty ? "(no name)" : window.name
    print("  • ID \(window.id): \(nameStr)")
    print("    Size: \(Int(window.bounds.width))x\(Int(window.bounds.height)) at (\(Int(window.bounds.origin.x)), \(Int(window.bounds.origin.y)))")

    shown += 1
}

if windows.count > 20 {
    print("\n... and \(windows.count - 20) more windows")
}

// Test 2: Find specific windows
print("\n\nTest 2: Finding Target Windows")
print("─────────────────────────────────────")

let targetKeywords = ["iPhone", "Mirroring", "Simulator", "Terminal", "Finder"]

for keyword in targetKeywords {
    let matches = windows.filter { window in
        window.name.contains(keyword) || window.owner.contains(keyword)
    }

    if matches.isEmpty {
        print("⚠️  No windows found matching '\(keyword)'")
    } else {
        print("✅ Found \(matches.count) window(s) matching '\(keyword)':")
        for match in matches.prefix(3) {
            print("   - \(match.owner): \(match.name.isEmpty ? "(no name)" : match.name)")
        }
    }
}

// Test 3: Test screen capture capability
print("\n\nTest 3: Screen Capture Capability")
print("─────────────────────────────────────")

// Try to capture a small region to test permissions
if let testImage = CGWindowListCreateImage(
    CGRect(x: 0, y: 0, width: 100, height: 100),
    .optionOnScreenOnly,
    kCGNullWindowID,
    [.boundsIgnoreFraming]
) {
    if testImage.width > 0 {
        print("✅ Screen Recording permission granted")
        print("   Test capture: \(testImage.width)x\(testImage.height) pixels")
    } else {
        print("⚠️  Screen capture returned empty image")
    }
} else {
    print("❌ Screen Recording permission denied")
    print("   Please grant Screen Recording permission in System Preferences")
}

// Test 4: Capture window by ID (if available)
print("\n\nTest 4: Window Capture by ID")
print("─────────────────────────────────────")

if let firstWindow = windows.first(where: { $0.bounds.width > 200 && $0.bounds.height > 200 }) {
    print("Attempting to capture window:")
    print("  Owner: \(firstWindow.owner)")
    print("  Name: \(firstWindow.name.isEmpty ? "(no name)" : firstWindow.name)")
    print("  Size: \(Int(firstWindow.bounds.width))x\(Int(firstWindow.bounds.height))")

    if let capturedImage = CGWindowListCreateImage(
        .null,
        .optionIncludingWindow,
        firstWindow.id,
        [.boundsIgnoreFraming, .bestResolution]
    ) {
        print("✅ Successfully captured window")
        print("   Image size: \(capturedImage.width)x\(capturedImage.height) pixels")

        // Save to temp file
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("test_window_capture.png")
        let nsImage = NSImage(cgImage: capturedImage, size: NSSize(width: capturedImage.width, height: capturedImage.height))

        if let tiffData = nsImage.tiffRepresentation,
           let bitmap = NSBitmapImageRep(data: tiffData),
           let pngData = bitmap.representation(using: .png, properties: [:]) {
            try? pngData.write(to: tempURL)
            print("   💾 Saved to: \(tempURL.path)")
        }
    } else {
        print("❌ Failed to capture window")
    }
} else {
    print("⚠️  No suitable window found for capture test")
}

print("\n✅ Window capture tests complete!")
