import Foundation
import AppKit

/// Service for extracting structured profile data from OCR text
@MainActor
class ProfileExtractor {
    private let ocrService = OCRService.shared

    enum ExtractionError: LocalizedError {
        case noScreenshots
        case ocrFailed

        var errorDescription: String? {
            switch self {
            case .noScreenshots:
                return "No screenshots provided"
            case .ocrFailed:
                return "OCR processing failed"
            }
        }
    }

    /// Extracts structured profile data from an array of screenshots
    /// - Parameter screenshots: Array of profile screenshots (6-9 images)
    /// - Returns: Structured HingeProfile with parsed data
    func extractProfile(from screenshots: [NSImage]) async throws -> HingeProfile {
        guard !screenshots.isEmpty else {
            throw ExtractionError.noScreenshots
        }

        Logger.shared.log("Extracting profile from \(screenshots.count) screenshots", emoji: "🔍")

        // OCR all screenshots
        var allText: [String] = []
        for (index, screenshot) in screenshots.enumerated() {
            Logger.shared.log("Processing screenshot \(index + 1)/\(screenshots.count)", emoji: "📝")

            guard let text = try? await ocrService.recognizeText(from: screenshot) else {
                Logger.shared.log("OCR failed for screenshot \(index + 1)", emoji: "⚠️")
                continue
            }

            allText.append(text)
        }

        let fullText = allText.joined(separator: "\n\n")

        Logger.shared.log("OCR complete. Parsing profile data...", emoji: "🧩")

        // Parse profile fields
        let name = extractName(from: fullText)
        let age = extractAge(from: fullText)
        let location = extractLocation(from: fullText)
        let bio = extractBio(from: fullText)
        let jobEducation = extractJobEducation(from: fullText)
        let interests = extractInterests(from: fullText)
        let prompts = extractPrompts(from: allText)

        Logger.shared.log("Profile extraction complete", emoji: "✅")
        Logger.shared.log("Found: \(prompts.count) prompts, \(interests.count) interests", emoji: "📊")

        return HingeProfile(
            name: name,
            age: age,
            location: location,
            bio: bio,
            prompts: prompts,
            interests: interests,
            jobEducation: jobEducation,
            fullText: fullText
        )
    }

    // MARK: - Field Extraction Methods

    /// Extracts name (usually first line or after "My name is")
    private func extractName(from text: String) -> String? {
        let lines = text.components(separatedBy: .newlines).filter { !$0.isEmpty }

        // Try to find name in first few lines
        for line in lines.prefix(5) {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)

            // Skip common UI elements
            if trimmed.contains("Lives in") || trimmed.contains("miles away") ||
               trimmed.contains("Hinge") || trimmed.count < 2 {
                continue
            }

            // Name is usually short (2-30 chars) and doesn't contain numbers
            if trimmed.count <= 30 && !trimmed.contains(where: { $0.isNumber }) {
                return trimmed
            }
        }

        return nil
    }

    /// Extracts age (number followed by name or in profile header)
    private func extractAge(from text: String) -> Int? {
        // Pattern: "Name, 28" or "28" standalone
        let agePattern = #"\b(\d{2})\b"#

        guard let regex = try? NSRegularExpression(pattern: agePattern) else {
            return nil
        }

        let range = NSRange(text.startIndex..., in: text)
        let matches = regex.matches(in: text, range: range)

        for match in matches {
            if let ageRange = Range(match.range(at: 1), in: text) {
                let ageString = String(text[ageRange])
                if let age = Int(ageString), age >= 18 && age <= 99 {
                    return age
                }
            }
        }

        return nil
    }

    /// Extracts location (usually "Lives in [City]" or "[City], [State]")
    private func extractLocation(from text: String) -> String? {
        // Pattern: "Lives in X" or standalone city/state
        if let livesInRange = text.range(of: "Lives in ", options: .caseInsensitive) {
            let afterLivesIn = text[livesInRange.upperBound...]
            if let newlineIndex = afterLivesIn.firstIndex(of: "\n") {
                return String(afterLivesIn[..<newlineIndex]).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        // Look for "X miles away" pattern to find location nearby
        let lines = text.components(separatedBy: .newlines)
        for (index, line) in lines.enumerated() where line.contains("miles away") {
            // Location is usually the line before "miles away"
            if index > 0 {
                let previousLine = lines[index - 1].trimmingCharacters(in: .whitespacesAndNewlines)
                if previousLine.count > 2 && previousLine.count < 50 {
                    return previousLine
                }
            }
        }

        return nil
    }

    /// Extracts bio/about section
    private func extractBio(from text: String) -> String? {
        // Bio is usually after "About" or a longer paragraph
        let lines = text.components(separatedBy: .newlines)

        for (index, line) in lines.enumerated() {
            if line.lowercased().contains("about") && index + 1 < lines.count {
                let bioText = lines[index + 1].trimmingCharacters(in: .whitespacesAndNewlines)
                if bioText.count > 20 {
                    return bioText
                }
            }
        }

        return nil
    }

    /// Extracts job and education info
    private func extractJobEducation(from text: String) -> String? {
        var jobEducation: [String] = []

        // Look for job titles (usually before "at" or "in")
        let lines = text.components(separatedBy: .newlines)
        for line in lines {
            let lowercased = line.lowercased()

            // Check for job patterns
            if lowercased.contains(" at ") || lowercased.contains("works at") ||
               lowercased.contains("working at") {
                jobEducation.append(line.trimmingCharacters(in: .whitespacesAndNewlines))
            }

            // Check for education patterns
            if lowercased.contains("graduated from") || lowercased.contains("studied at") ||
               lowercased.contains("degree in") || lowercased.contains("university") {
                jobEducation.append(line.trimmingCharacters(in: .whitespacesAndNewlines))
            }
        }

        return jobEducation.isEmpty ? nil : jobEducation.joined(separator: " • ")
    }

    /// Extracts interests/hobbies (usually tagged items)
    private func extractInterests(from text: String) -> [String] {
        var interests: [String] = []

        // Common interest keywords
        let interestKeywords = [
            "hiking", "travel", "coffee", "wine", "yoga", "fitness", "cooking", "reading",
            "music", "art", "photography", "dancing", "running", "climbing", "skiing",
            "gaming", "movies", "food", "dogs", "cats", "pets", "sports", "basketball",
            "football", "soccer", "tennis", "golf", "meditation", "volunteering"
        ]

        let lowercasedText = text.lowercased()

        for keyword in interestKeywords {
            if lowercasedText.contains(keyword) && !interests.contains(keyword.capitalized) {
                interests.append(keyword.capitalized)
            }
        }

        return interests
    }

    /// Extracts prompts (question/answer pairs) from OCR text
    /// Hinge prompts are usually formatted as:
    /// - Question on one line
    /// - Answer below it
    private func extractPrompts(from textSections: [String]) -> [ProfilePrompt] {
        var prompts: [ProfilePrompt] = []

        // Common Hinge prompt questions
        let promptIndicators = [
            "together we could",
            "don't hate me if",
            "i'm looking for",
            "typical sunday",
            "my simple pleasures",
            "i geek out on",
            "i'm overly competitive about",
            "most spontaneous thing",
            "change my mind about",
            "unusual skill",
            "best travel story",
            "dating me is like",
            "green flag",
            "red flag",
            "i'll fall for you if",
            "the way to win me over",
            "you should leave a comment if",
            "let's make sure we're on the same page about",
            "i'll pick the topic if you start the conversation"
        ]

        for (screenIndex, text) in textSections.enumerated() {
            let lines = text.components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }

            var i = 0
            while i < lines.count {
                let line = lines[i]
                let lowercasedLine = line.lowercased()

                // Check if this line looks like a prompt question
                let isPromptQuestion = promptIndicators.contains { lowercasedLine.contains($0) }

                if isPromptQuestion && i + 1 < lines.count {
                    let question = line
                    let answer = lines[i + 1]

                    // Validate answer isn't another question or UI element
                    if answer.count > 5 && !answer.hasSuffix("?") {
                        let prompt = ProfilePrompt(
                            question: question,
                            answer: answer,
                            screenPosition: screenIndex
                        )
                        prompts.append(prompt)
                        i += 2 // Skip answer line
                        continue
                    }
                }

                i += 1
            }
        }

        Logger.shared.log("Extracted \(prompts.count) prompts", emoji: "💬")

        return prompts
    }
}
