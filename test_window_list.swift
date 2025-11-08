#!/usr/bin/env swift

import Foundation
import CoreGraphics

print("🪟 Testing Window Listing\n")

let options = CGWindowListOption(arrayLiteral: .excludeDesktopElements, .optionOnScreenOnly)
guard let windowList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
    print("❌ Failed to get window list")
    exit(1)
}

print("✅ Found \(windowList.count) windows\n")

var windowsByOwner: [String: [(name: String, id: CGWindowID, size: String)]] = [:]

for window in windowList {
    let windowName = window[kCGWindowName as String] as? String ?? "(no name)"
    let windowOwner = window[kCGWindowOwnerName as String] as? String ?? "Unknown"
    let windowID = window[kCGWindowNumber as String] as? CGWindowID ?? 0
    let boundsDict = window[kCGWindowBounds as String] as? [String: CGFloat] ?? [:]

    let width = Int(boundsDict["Width"] ?? 0)
    let height = Int(boundsDict["Height"] ?? 0)
    let sizeStr = "\(width)x\(height)"

    if width > 50 {  // Filter very small windows
        if windowsByOwner[windowOwner] == nil {
            windowsByOwner[windowOwner] = []
        }
        windowsByOwner[windowOwner]?.append((name: windowName, id: windowID, size: sizeStr))
    }
}

// Show windows grouped by owner
print("Windows by Application:")
print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n")

for (owner, windows) in windowsByOwner.sorted(by: { $0.key < $1.key }) {
    print("[\(owner)] - \(windows.count) window(s)")

    for (index, window) in windows.prefix(5).enumerated() {
        print("  \(index + 1). \(window.name) [\(window.size)]")
    }

    if windows.count > 5 {
        print("  ... and \(windows.count - 5) more")
    }
    print("")
}

// Check for iPhone/Mirroring
print("\n🔍 Looking for iPhone Mirroring...")
let iphoneWindows = windowList.filter { window in
    let name = (window[kCGWindowName as String] as? String ?? "")
    let owner = (window[kCGWindowOwnerName as String] as? String ?? "")
    return name.contains("iPhone") || owner.contains("iPhone") ||
           name.contains("Mirroring") || owner.contains("Mirroring")
}

if iphoneWindows.isEmpty {
    print("⚠️  No iPhone Mirroring windows found")
    print("   Please open iPhone Mirroring app")
} else {
    print("✅ Found \(iphoneWindows.count) iPhone-related window(s):")
    for window in iphoneWindows {
        let name = window[kCGWindowName as String] as? String ?? "(no name)"
        let owner = window[kCGWindowOwnerName as String] as? String ?? "Unknown"
        let id = window[kCGWindowNumber as String] as? CGWindowID ?? 0
        print("   - Owner: \(owner), Name: \(name), ID: \(id)")
    }
}

print("\n✅ Window listing complete!")
