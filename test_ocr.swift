#!/usr/bin/env swift

import Foundation
import AppKit
import Vision

print("🔍 Testing OCR Functionality\n")

// Create a test image with text
func createTestImage(with text: String) -> NSImage {
    let size = CGSize(width: 400, height: 200)
    let image = NSImage(size: size)

    image.lockFocus()

    // White background
    NSColor.white.setFill()
    NSRect(origin: .zero, size: size).fill()

    // Black text
    let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 24),
        .foregroundColor: NSColor.black
    ]

    let textRect = CGRect(x: 20, y: 80, width: 360, height: 100)
    text.draw(in: textRect, withAttributes: attributes)

    image.unlockFocus()

    return image
}

// Perform OCR
func recognizeText(from image: NSImage) -> String? {
    guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        print("❌ Failed to convert NSImage to CGImage")
        return nil
    }

    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true

    let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])

    do {
        try handler.perform([request])

        guard let observations = request.results as? [VNRecognizedTextObservation] else {
            print("❌ No text observations found")
            return nil
        }

        let recognizedStrings = observations.compactMap { observation in
            observation.topCandidates(1).first?.string
        }

        return recognizedStrings.joined(separator: "\n")
    } catch {
        print("❌ OCR failed: \(error)")
        return nil
    }
}

// Test cases
let testCases = [
    "Hey! How's your day going?",
    "Want to grab coffee sometime?",
    "That's hilarious! Tell me more 😊"
]

print("Running OCR tests...\n")

for (index, testText) in testCases.enumerated() {
    print("Test \(index + 1): \"\(testText)\"")

    // Create test image
    let testImage = createTestImage(with: testText)

    // Save test image for debugging
    if let tiffData = testImage.tiffRepresentation,
       let bitmap = NSBitmapImageRep(data: tiffData),
       let pngData = bitmap.representation(using: .png, properties: [:]) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("test_ocr_\(index + 1).png")
        try? pngData.write(to: url)
        print("  📸 Saved test image: \(url.path)")
    }

    // Perform OCR
    if let recognized = recognizeText(from: testImage) {
        let match = recognized.trimmingCharacters(in: .whitespacesAndNewlines) == testText
        if match {
            print("  ✅ OCR succeeded: \(recognized)")
        } else {
            print("  ⚠️  OCR result differs")
            print("     Expected: \(testText)")
            print("     Got: \(recognized)")
        }
    } else {
        print("  ❌ OCR failed")
    }

    print("")
}

print("✅ OCR tests complete!")
