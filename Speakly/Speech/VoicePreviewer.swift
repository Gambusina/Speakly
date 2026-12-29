import AVFoundation
import Observation

/// Speaks a short sample phrase in a given voice so users can audition voices
/// in the picker without disturbing the main playback controller.
@MainActor
@Observable
final class VoicePreviewer: NSObject {
    /// Identifier of the voice currently being previewed, if any.
    private(set) var previewingIdentifier: String?

    @ObservationIgnored private let synthesizer = AVSpeechSynthesizer()
    @ObservationIgnored private var currentUtterance: AVSpeechUtterance?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func preview(voice: AVSpeechSynthesisVoice?, identifier: String, rate: Float) {
        stop()
        guard let voice else { return }

        SpeechAudioSession.activate()

        let utterance = AVSpeechUtterance(string: "Hello! This is how I sound.")
        utterance.voice = voice
        utterance.rate = min(max(rate, AVSpeechUtteranceMinimumSpeechRate), AVSpeechUtteranceMaximumSpeechRate)

        currentUtterance = utterance
        previewingIdentifier = identifier
        synthesizer.speak(utterance)
    }

    func stop() {
        currentUtterance = nil
        if synthesizer.isSpeaking || synthesizer.isPaused {
            synthesizer.stopSpeaking(at: .immediate)
        }
        previewingIdentifier = nil
    }
}

extension VoicePreviewer: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor [weak self] in
            guard let self, utterance === self.currentUtterance else { return }
            self.currentUtterance = nil
            self.previewingIdentifier = nil
        }
    }
}
