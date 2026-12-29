import Foundation

/// Pure text statistics and duration estimates for the editor footer.
enum SpeechMetrics {
    /// Approximate words per minute at `AVSpeechUtteranceDefaultSpeechRate` (English).
    static let baseWordsPerMinute: Double = 175

    static func wordCount(in text: String) -> Int {
        text.split(whereSeparator: { $0.isWhitespace }).count
    }

    static func characterCount(in text: String) -> Int {
        text.count
    }

    static func estimatedDuration(for text: String, rateMultiplier: Double) -> TimeInterval {
        let words = Double(wordCount(in: text))
        guard words > 0 else { return 0 }
        let wordsPerMinute = baseWordsPerMinute * max(rateMultiplier, 0.1)
        return words / wordsPerMinute * 60
    }

    static func formattedDuration(_ duration: TimeInterval) -> String {
        let seconds = Int(duration.rounded())
        guard seconds > 0 else { return "0s" }
        if seconds < 60 { return "\(seconds)s" }
        let minutes = seconds / 60
        let remainder = seconds % 60
        return remainder == 0 ? "\(minutes)m" : "\(minutes)m \(remainder)s"
    }

    static func estimatedDurationLabel(for text: String, rateMultiplier: Double) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "–" }
        return "≈ " + formattedDuration(estimatedDuration(for: trimmed, rateMultiplier: rateMultiplier))
    }
}
