import AVFoundation
import Observation
import os

private let speechLogger = Logger(subsystem: "com.bionic.speakly", category: "SpeechController")

/// Owns the `AVSpeechSynthesizer` and exposes observable playback state for the UI.
@MainActor
@Observable
final class SpeechController: NSObject {
    enum Status: Equatable {
        case idle
        case speaking
        case paused
    }

    private(set) var status: Status = .idle
    /// UTF-16 range of the word currently being spoken, for highlighting in the editor.
    private(set) var spokenRange: NSRange?
    /// 0...1 progress through the utterance.
    private(set) var progress: Double = 0

    @ObservationIgnored private let synthesizer = AVSpeechSynthesizer()
    @ObservationIgnored private var currentUtterance: AVSpeechUtterance?
    @ObservationIgnored private var totalLength: Int = 0

    override init() {
        super.init()
        synthesizer.delegate = self

        // Pause playback if a phone call, Siri, or another app interrupts our audio.
        _ = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            let rawType = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            Task { @MainActor [weak self] in
                guard let rawType, let type = AVAudioSession.InterruptionType(rawValue: rawType) else { return }
                self?.handleInterruption(type)
            }
        }
    }

    // MARK: - Controls

    func speak(text: String, voice: AVSpeechSynthesisVoice?, rate: Float, pitch: Float, volume: Float) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        if synthesizer.isSpeaking || synthesizer.isPaused {
            currentUtterance = nil
            synthesizer.stopSpeaking(at: .immediate)
        }

        SpeechAudioSession.activate()

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = min(max(rate, AVSpeechUtteranceMinimumSpeechRate), AVSpeechUtteranceMaximumSpeechRate)
        utterance.pitchMultiplier = min(max(pitch, 0.5), 2.0)
        utterance.volume = min(max(volume, 0), 1)
        utterance.preUtteranceDelay = 0.02
        utterance.postUtteranceDelay = 0.05

        currentUtterance = utterance
        totalLength = max(1, (text as NSString).length)
        spokenRange = nil
        progress = 0
        status = .speaking
        speechLogger.info("speak: voice=\(voice?.identifier ?? "nil", privacy: .public) rate=\(rate, format: .fixed(precision: 2)) chars=\(trimmed.count, privacy: .public)")
        synthesizer.speak(utterance)
    }

    func pause() {
        guard status == .speaking else { return }
        if synthesizer.pauseSpeaking(at: .word) {
            status = .paused
        }
    }

    func resume() {
        guard status == .paused else { return }
        SpeechAudioSession.activate()
        if synthesizer.continueSpeaking() {
            status = .speaking
        } else {
            reset()
        }
    }

    func stop() {
        guard status != .idle else { return }
        currentUtterance = nil
        synthesizer.stopSpeaking(at: .immediate)
        reset()
        SpeechAudioSession.deactivate()
    }

    // MARK: - Private

    private func reset() {
        status = .idle
        spokenRange = nil
        progress = 0
        totalLength = 0
        currentUtterance = nil
    }

    private func handleInterruption(_ type: AVAudioSession.InterruptionType) {
        guard type == .began, status == .speaking else { return }
        if synthesizer.pauseSpeaking(at: .immediate) {
            status = .paused
        } else {
            reset()
        }
    }
}

// MARK: - AVSpeechSynthesizerDelegate

extension SpeechController: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        Task { @MainActor [weak self] in
            guard let self, utterance === self.currentUtterance else { return }
            self.status = .speaking
            speechLogger.debug("didStart")
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor [weak self] in
            guard let self, utterance === self.currentUtterance else { return }
            speechLogger.debug("didFinish")
            self.reset()
            SpeechAudioSession.deactivate()
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor [weak self] in
            guard let self, utterance === self.currentUtterance else { return }
            speechLogger.debug("didCancel")
            self.reset()
        }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        willSpeakRangeOfSpeechString characterRange: NSRange,
        utterance: AVSpeechUtterance
    ) {
        Task { @MainActor [weak self] in
            guard let self, utterance === self.currentUtterance else { return }
            self.spokenRange = characterRange
            let end = characterRange.location + characterRange.length
            self.progress = self.totalLength > 0 ? min(1, Double(end) / Double(self.totalLength)) : 0
        }
    }
}

// MARK: - Audio session

/// Configures the shared audio session so speech plays with the silent switch on,
/// continues in the background, and ducks other audio while speaking.
enum SpeechAudioSession {
    static func activate() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
    }

    static func deactivate() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
