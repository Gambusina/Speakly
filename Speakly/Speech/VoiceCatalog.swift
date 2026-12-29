import AVFoundation
import Foundation

/// Helpers for grouping and describing system speech voices.
/// All functions here operate on already-loaded voice lists; see `VoiceLibrary`
/// for loading voices from the system.
enum VoiceCatalog {
    struct Group: Identifiable {
        let id: String
        let title: String
        let voices: [AVSpeechSynthesisVoice]
    }

    static func languageTitle(for language: String) -> String {
        Locale.current.localizedString(forIdentifier: language) ?? language
    }

    static func qualityLabel(for voice: AVSpeechSynthesisVoice?) -> String? {
        switch voice?.quality {
        case .premium: return "Premium"
        case .enhanced: return "Enhanced"
        default: return nil
        }
    }

    static func displayName(for voice: AVSpeechSynthesisVoice?, isAutomatic: Bool) -> String {
        if isAutomatic { return "Automatic" }
        return voice?.name ?? "System Default"
    }

    static func subtitle(for voice: AVSpeechSynthesisVoice?, isAutomatic: Bool) -> String {
        guard let voice else { return "System default voice" }
        let language = languageTitle(for: voice.language)
        if isAutomatic {
            return "\(voice.name) · \(language)"
        }
        var parts = [language]
        if voice.voiceTraits.contains(.isPersonalVoice) {
            parts.append("Personal")
        }
        return parts.joined(separator: " · ")
    }

    /// Picks the best installed voice matching the user's preferred languages.
    static func preferredVoiceForDevice(from voices: [AVSpeechSynthesisVoice]) -> AVSpeechSynthesisVoice? {
        let usable = voices.filter { !$0.voiceTraits.contains(.isNoveltyVoice) }
        let preferred = Locale.preferredLanguages
        for language in preferred {
            let exact = usable.filter { $0.language.caseInsensitiveCompare(language) == .orderedSame }
            if let best = exact.sorted(by: voiceOrder).first { return best }
        }
        for language in preferred {
            let base = baseLanguage(of: language)
            let matches = usable.filter { baseLanguage(of: $0.language) == base }
            if let best = matches.sorted(by: voiceOrder).first { return best }
        }
        return usable.sorted(by: voiceOrder).first
    }

    /// Groups voices by language, excluding novelty/joke voices.
    /// Groups for the user's preferred languages come first.
    static func grouped(_ voices: [AVSpeechSynthesisVoice]) -> [Group] {
        let usable = voices.filter { !$0.voiceTraits.contains(.isNoveltyVoice) }
        let byLanguage = Dictionary(grouping: usable, by: \.language)
        let groups = byLanguage.map { language, voices in
            Group(
                id: language,
                title: languageTitle(for: language),
                voices: voices.sorted(by: voiceOrder)
            )
        }
        return groups.sorted { lhs, rhs in
            let leftRank = languageRank(lhs.id)
            let rightRank = languageRank(rhs.id)
            if leftRank != rightRank { return leftRank < rightRank }
            return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
        }
    }

    private static func voiceOrder(_ a: AVSpeechSynthesisVoice, _ b: AVSpeechSynthesisVoice) -> Bool {
        if a.quality.rawValue != b.quality.rawValue {
            return a.quality.rawValue > b.quality.rawValue
        }
        let comparison = a.name.localizedCaseInsensitiveCompare(b.name)
        if comparison != .orderedSame {
            return comparison == .orderedAscending
        }
        return a.identifier < b.identifier
    }

    private static func languageRank(_ language: String) -> Int {
        let preferred = Locale.preferredLanguages
        if let index = preferred.firstIndex(of: language) { return index }
        let base = baseLanguage(of: language)
        if let index = preferred.firstIndex(where: { baseLanguage(of: $0) == base }) {
            return preferred.count + index
        }
        return .max
    }

    private static func baseLanguage(of identifier: String) -> String {
        identifier.split(separator: "-").first.map(String.init)?.lowercased() ?? identifier.lowercased()
    }
}
