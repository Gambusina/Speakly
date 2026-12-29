import AVFoundation
import Observation
import os

private let voiceLibraryLogger = Logger(subsystem: "com.bionic.speakly", category: "VoiceLibrary")

/// Loads and caches the system's speech voices.
///
/// Voice lookup talks to the accessibility speech-asset daemon and can block for a
/// noticeable time — and deadlock if performed during a SwiftUI render pass — so
/// loading happens on a background queue and views only read cached values.
@MainActor
@Observable
final class VoiceLibrary {
    private(set) var groups: [VoiceCatalog.Group] = []
    private(set) var automaticVoice: AVSpeechSynthesisVoice?
    private(set) var isLoaded = false

    @ObservationIgnored private var voicesByIdentifier: [String: AVSpeechSynthesisVoice] = [:]
    @ObservationIgnored private var loadTask: Task<Void, Never>?

    func loadIfNeeded() {
        guard !isLoaded, loadTask == nil else { return }
        loadTask = Task { [weak self] in
            let result = await Self.loadFromSystem()
            guard let self, !Task.isCancelled else { return }
            self.apply(result)
        }
    }

    /// Resolves a persisted voice identifier from the cached list without touching the daemon.
    func resolve(identifier: String) -> AVSpeechSynthesisVoice? {
        guard !identifier.isEmpty else { return automaticVoice }
        return voicesByIdentifier[identifier] ?? automaticVoice
    }

    private func apply(_ result: LoadResult) {
        voicesByIdentifier = Dictionary(
            result.voices.map { ($0.identifier, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        groups = VoiceCatalog.grouped(result.voices)
        automaticVoice = result.automatic
        isLoaded = true
        loadTask = nil
    }

    private struct LoadResult: @unchecked Sendable {
        let voices: [AVSpeechSynthesisVoice]
        let automatic: AVSpeechSynthesisVoice?
    }

    nonisolated private static func loadFromSystem() async -> LoadResult {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let start = CFAbsoluteTimeGetCurrent()
                let voices = AVSpeechSynthesisVoice.speechVoices()
                let listed = CFAbsoluteTimeGetCurrent()
                let automatic = automaticVoice(from: voices)
                let finished = CFAbsoluteTimeGetCurrent()
                voiceLibraryLogger.debug(
                    "Loaded \(voices.count, privacy: .public) voices (list \(listed - start, format: .fixed(precision: 3))s, automatic \(finished - listed, format: .fixed(precision: 3))s, auto=\(automatic?.identifier ?? "nil", privacy: .public))"
                )
                continuation.resume(returning: LoadResult(voices: voices, automatic: automatic))
            }
        }
    }

    nonisolated private static func automaticVoice(from voices: [AVSpeechSynthesisVoice]) -> AVSpeechSynthesisVoice? {
        // Ask the system for the default voice for the user's preferred language(s).
        for language in Locale.preferredLanguages {
            if let voice = AVSpeechSynthesisVoice(language: language) {
                return voice
            }
        }
        // Fallback: derive a sensible choice from the installed voice list.
        return VoiceCatalog.preferredVoiceForDevice(from: voices)
    }
}
