import AVFoundation
import SwiftUI
import UIKit

struct ContentView: View {
    @Environment(SpeechController.self) private var speech
    @Environment(HistoryStore.self) private var history
    @Environment(VoiceLibrary.self) private var library

    @AppStorage("voiceIdentifier") private var voiceIdentifier = ""
    @AppStorage("rateMultiplier") private var rateMultiplier = 1.0
    @AppStorage("pitch") private var pitch = 1.0
    @AppStorage("volume") private var volume = 1.0

    @State private var text = ""
    @State private var isEditing = false
    @State private var showVoicePicker = false
    @State private var showHistory = false

    #if DEBUG
    init() {
        // Lets `simctl launch ... -demoText "..."` pre-fill the editor for screenshots.
        if let demo = UserDefaults.standard.string(forKey: "demoText") {
            _text = State(initialValue: demo)
        }
        // Screenshots of the typing state: `simctl launch ... -demoEditing YES`.
        if UserDefaults.standard.bool(forKey: "demoEditing") {
            _isEditing = State(initialValue: true)
        }
    }
    #endif

    private var trimmedText: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var isActive: Bool { speech.status != .idle }
    private var isAutomatic: Bool { voiceIdentifier.isEmpty }
    /// Pure cache lookup — never touches the speech daemon while rendering.
    private var selectedVoice: AVSpeechSynthesisVoice? { library.resolve(identifier: voiceIdentifier) }

    private var voiceTitle: String {
        VoiceCatalog.displayName(for: selectedVoice, isAutomatic: isAutomatic)
    }

    private var voiceSubtitle: String {
        if let voice = selectedVoice {
            return VoiceCatalog.subtitle(for: voice, isAutomatic: isAutomatic)
        }
        return library.isLoaded ? "System default voice" : "Loading voices…"
    }

    private var voiceQuality: String? {
        isAutomatic ? nil : VoiceCatalog.qualityLabel(for: selectedVoice)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                EditorCard(
                    text: $text,
                    isEditing: $isEditing,
                    highlight: isActive ? speech.spokenRange : nil,
                    onUserEdit: {
                        if isActive { speech.stop() }
                    }
                )
                .frame(maxHeight: .infinity)

                if !isEditing {
                    VoiceCard(
                        title: voiceTitle,
                        subtitle: voiceSubtitle,
                        quality: voiceQuality,
                        onTapVoice: {
                            hideKeyboard()
                            showVoicePicker = true
                        },
                        rateMultiplier: $rateMultiplier,
                        pitch: $pitch,
                        volume: $volume
                    )
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(ScreenBackground())
            .navigationTitle("Speakly")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        hideKeyboard()
                        showHistory = true
                    } label: {
                        Image(systemName: "clock.arrow.circlepath")
                    }
                    .accessibilityLabel("History")
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { hideKeyboard() }
                        .fontWeight(.semibold)
                }
            }
            .safeAreaInset(edge: .bottom) {
                // Always visible, including while typing, so playback controls
                // never disappear behind the keyboard.
                PlaybackBar(
                    status: speech.status,
                    progress: speech.progress,
                    canPlay: !trimmedText.isEmpty,
                    onPlayPause: handlePlayPause,
                    onStop: { speech.stop() },
                    onReplay: { startSpeaking() }
                )
                .frame(maxWidth: 620)
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 6)
            }
            .animation(.snappy(duration: 0.28), value: isEditing)
            .sheet(isPresented: $showVoicePicker) {
                VoicePickerView(selectedIdentifier: $voiceIdentifier)
            }
            .sheet(isPresented: $showHistory) {
                HistorySheet { newText in
                    if isActive { speech.stop() }
                    text = newText
                }
            }
            .onChange(of: voiceIdentifier) { _, _ in
                if isActive { speech.stop() }
            }
            .task {
                library.loadIfNeeded()
                #if DEBUG
                await runDemoHooksIfNeeded()
                #endif
            }
        }
    }

    // MARK: - Actions

    private func handlePlayPause() {
        switch speech.status {
        case .idle:
            startSpeaking()
        case .speaking:
            speech.pause()
        case .paused:
            speech.resume()
        }
    }

    private func startSpeaking() {
        guard !trimmedText.isEmpty else { return }
        hideKeyboard()
        isEditing = false
        history.record(trimmedText)
        speech.speak(
            text: text,
            voice: selectedVoice,
            rate: AVSpeechUtteranceDefaultSpeechRate * Float(rateMultiplier),
            pitch: Float(pitch),
            volume: Float(volume)
        )
    }

    private func hideKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }

    #if DEBUG
    /// Screenshot helpers driven by launch arguments, e.g.
    /// `xcrun simctl launch booted com.bionic.speakly -demoAutoplay YES -demoSheet voice`.
    private func runDemoHooksIfNeeded() async {
        let defaults = UserDefaults.standard
        if defaults.bool(forKey: "demoAutoplay") {
            try? await Task.sleep(for: .milliseconds(800))
            startSpeaking()
        }
        if let sheet = defaults.string(forKey: "demoSheet") {
            try? await Task.sleep(for: .milliseconds(500))
            switch sheet {
            case "voice":
                showVoicePicker = true
            case "history":
                showHistory = true
            default:
                break
            }
        }
    }
    #endif
}

/// Page background with a soft accent glow behind the navigation title.
struct ScreenBackground: View {
    var body: some View {
        ZStack {
            Theme.pageBackground
            RadialGradient(
                colors: [Theme.accent.opacity(0.18), .clear],
                center: UnitPoint(x: 0.1, y: 0.0),
                startRadius: 0,
                endRadius: 480
            )
        }
        .ignoresSafeArea()
    }
}

#Preview {
    ContentView()
        .environment(SpeechController())
        .environment(HistoryStore())
        .environment(VoiceLibrary())
}
