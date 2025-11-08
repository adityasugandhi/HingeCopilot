import Foundation
import AppKit

/// Represents a screenshot that has been captured and approved by the user
struct ApprovedScreenshot: Identifiable {
    let id = UUID()
    let image: NSImage
    let ocrText: String
    let timestamp: Date
    var isSelected: Bool = false

    var formattedTimestamp: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: timestamp)
    }
}
