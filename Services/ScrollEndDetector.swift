import Foundation
import AppKit
import Vision

/// Detects when scrolling has reached the end by comparing consecutive screenshots
class ScrollEndDetector {
    static let shared = ScrollEndDetector()

    private init() {}

    /// Compares two screenshots to determine if they show the same content (end of scroll)
    /// Returns true if the images are very similar (indicating end of scroll)
    func hasReachedEnd(previous: NSImage, current: NSImage, threshold: Double = 0.95) async -> Bool {
        guard let previousCG = previous.cgImage(forProposedRect: nil, context: nil, hints: nil),
              let currentCG = current.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            Logger.shared.log("Failed to convert images to CGImage", emoji: "❌")
            return false
        }

        // Calculate similarity between images
        let similarity = await calculateSimilarity(image1: previousCG, image2: currentCG)

        Logger.shared.log("Image similarity: \(String(format: "%.2f%%", similarity * 100))", emoji: "📊")

        // If similarity is above threshold (e.g., 95%), we've reached the end
        return similarity >= threshold
    }

    /// Calculates similarity between two images using feature comparison
    private func calculateSimilarity(image1: CGImage, image2: CGImage) async -> Double {
        // Simple approach: Compare image hashes
        // For more accuracy, could use Vision framework to compare features

        let hash1 = await imageHash(image1)
        let hash2 = await imageHash(image2)

        // Calculate Hamming distance (how many bits differ)
        let differentBits = hammingDistance(hash1, hash2)
        let totalBits = hash1.count * 64 // Each UInt64 has 64 bits

        // Convert to similarity percentage
        let similarity = 1.0 - (Double(differentBits) / Double(totalBits))

        return similarity
    }

    /// Creates a perceptual hash of an image for comparison
    private func imageHash(_ image: CGImage) async -> [UInt64] {
        // Resize to small size (8x8) for quick comparison
        let size = 8
        guard let resized = resizeImage(image, to: CGSize(width: size, height: size)) else {
            return []
        }

        // Convert to grayscale and get pixel values
        guard let data = resized.dataProvider?.data,
              let bytes = CFDataGetBytePtr(data) else {
            return []
        }

        // Calculate average brightness
        var total: Int = 0
        let pixelCount = size * size

        for i in 0..<pixelCount {
            let offset = i * 4 // RGBA
            let gray = (Int(bytes[offset]) + Int(bytes[offset + 1]) + Int(bytes[offset + 2])) / 3
            total += gray
        }

        let average = total / pixelCount

        // Create hash: 1 if pixel is brighter than average, 0 otherwise
        var hash: UInt64 = 0
        for i in 0..<pixelCount {
            let offset = i * 4
            let gray = (Int(bytes[offset]) + Int(bytes[offset + 1]) + Int(bytes[offset + 2])) / 3

            if gray > average {
                hash |= (1 << i)
            }
        }

        return [hash]
    }

    /// Resizes an image to a smaller size for comparison
    private func resizeImage(_ image: CGImage, to size: CGSize) -> CGImage? {
        let width = Int(size.width)
        let height = Int(size.height)

        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }

        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

        return context.makeImage()
    }

    /// Calculates the Hamming distance between two hashes
    private func hammingDistance(_ hash1: [UInt64], _ hash2: [UInt64]) -> Int {
        guard hash1.count == hash2.count else { return Int.max }

        var distance = 0
        for i in 0..<hash1.count {
            var xor = hash1[i] ^ hash2[i]
            while xor != 0 {
                distance += 1
                xor &= xor - 1 // Clear the lowest set bit
            }
        }

        return distance
    }

    /// Alternative: Compare OCR text to detect end of scroll
    func hasReachedEndByText(previousText: String, currentText: String, threshold: Double = 0.8) -> Bool {
        // Normalize texts
        let prev = previousText.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let curr = currentText.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)

        // If texts are very similar, we've reached the end
        let similarity = stringSimilarity(prev, curr)

        Logger.shared.log("Text similarity: \(String(format: "%.2f%%", similarity * 100))", emoji: "📝")

        return similarity >= threshold
    }

    /// Calculates similarity between two strings using Levenshtein distance
    private func stringSimilarity(_ s1: String, _ s2: String) -> Double {
        let len1 = s1.count
        let len2 = s2.count

        if len1 == 0 && len2 == 0 { return 1.0 }
        if len1 == 0 || len2 == 0 { return 0.0 }

        // Use simple substring matching for efficiency
        let shorter = len1 < len2 ? s1 : s2
        let longer = len1 < len2 ? s2 : s1

        // Check if shorter is contained in longer
        if longer.contains(shorter) {
            return Double(shorter.count) / Double(longer.count)
        }

        // Check for common prefix/suffix
        let commonPrefix = s1.commonPrefix(with: s2).count
        let commonSuffix = String(s1.reversed()).commonPrefix(with: String(s2.reversed())).count
        let maxCommon = max(commonPrefix, commonSuffix)

        let maxLen = max(len1, len2)
        return Double(maxCommon) / Double(maxLen)
    }
}
