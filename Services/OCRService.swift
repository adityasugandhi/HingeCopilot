import Foundation
import Vision
import AppKit

enum OCRError: Error {
    case noTextFound
    case visionFailed(Error)
    case invalidImage

    var localizedDescription: String {
        switch self {
        case .noTextFound:
            return "No text found in image"
        case .visionFailed(let error):
            return "Vision OCR failed: \(error.localizedDescription)"
        case .invalidImage:
            return "Invalid image for OCR"
        }
    }
}

class OCRService {
    static let shared = OCRService()

    private init() {}

    // MARK: - Recognize Text

    func recognizeText(from image: NSImage) async throws -> String {
        guard let cgImage = image.cgImage else {
            throw OCRError.invalidImage
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error = error {
                    continuation.resume(throwing: OCRError.visionFailed(error))
                    return
                }

                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(throwing: OCRError.noTextFound)
                    return
                }

                let recognizedStrings = observations.compactMap { observation in
                    observation.topCandidates(1).first?.string
                }

                if recognizedStrings.isEmpty {
                    continuation.resume(throwing: OCRError.noTextFound)
                    return
                }

                let fullText = recognizedStrings.joined(separator: "\n")
                continuation.resume(returning: fullText)
            }

            // Configure for high accuracy
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["en-US"]

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])

            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: OCRError.visionFailed(error))
            }
        }
    }

    // MARK: - Recognize Text with Detailed Results

    func recognizeTextDetailed(from image: NSImage) async throws -> [RecognizedTextBlock] {
        guard let cgImage = image.cgImage else {
            throw OCRError.invalidImage
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error = error {
                    continuation.resume(throwing: OCRError.visionFailed(error))
                    return
                }

                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(throwing: OCRError.noTextFound)
                    return
                }

                let blocks = observations.compactMap { observation -> RecognizedTextBlock? in
                    guard let topCandidate = observation.topCandidates(1).first else {
                        return nil
                    }

                    return RecognizedTextBlock(
                        text: topCandidate.string,
                        confidence: topCandidate.confidence,
                        boundingBox: observation.boundingBox
                    )
                }

                if blocks.isEmpty {
                    continuation.resume(throwing: OCRError.noTextFound)
                    return
                }

                continuation.resume(returning: blocks)
            }

            // Configure for high accuracy
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["en-US"]

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])

            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: OCRError.visionFailed(error))
            }
        }
    }

    // MARK: - Multi-Region OCR

    func recognizeTextFromMultipleImages(_ images: [NSImage]) async throws -> String {
        var allText: [String] = []

        for (index, image) in images.enumerated() {
            do {
                let text = try await recognizeText(from: image)
                allText.append(text)
                Logger.shared.log("OCR completed for region \(index + 1): \(text.count) characters", emoji: "📝")
            } catch {
                Logger.shared.log("OCR failed for region \(index + 1): \(error.localizedDescription)", emoji: "⚠️")
                // Continue with other images even if one fails
            }
        }

        if allText.isEmpty {
            throw OCRError.noTextFound
        }

        // Remove duplicates (text might overlap between scroll positions)
        let uniqueText = removeDuplicateLines(from: allText)
        return uniqueText
    }

    // MARK: - Helper: Remove Duplicate Lines

    private func removeDuplicateLines(from textBlocks: [String]) -> String {
        var seenLines = Set<String>()
        var uniqueLines: [String] = []

        for block in textBlocks {
            let lines = block.components(separatedBy: .newlines)
            for line in lines {
                let trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmedLine.isEmpty && !seenLines.contains(trimmedLine) {
                    seenLines.insert(trimmedLine)
                    uniqueLines.append(trimmedLine)
                }
            }
        }

        return uniqueLines.joined(separator: "\n")
    }
}

// MARK: - Supporting Types

struct RecognizedTextBlock {
    let text: String
    let confidence: Float
    let boundingBox: CGRect

    var isHighConfidence: Bool {
        confidence > 0.8
    }
}
