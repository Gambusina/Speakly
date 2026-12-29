# Speakly

A native iOS text-to-speech app built with SwiftUI and `AVFoundation`.

Type or paste any text, pick a voice, tune the speed, pitch, and volume, and
listen back — Speakly highlights the exact word being spoken and keeps a
history of everything you've played.

## Features

- **Speak any text** with the system voices, from a large editor with word and
  character counts plus an estimated duration
- **Live word highlighting** — the word currently being spoken is highlighted
  in the editor and scrolls into view
- **Voice picker** with searchable, language-grouped voices (including quality
  badges for Enhanced/Premium voices) and per-voice audio previews
- **Tuning controls** for speed (0.5×–2×), pitch, and volume
- **Playback transport** with pause/resume, stop, and replay, plus a live
  progress capsule
- **History** of the last 30 played phrases (tap one to load it back into the
  editor, swipe to delete)
- **Settings persisted** with `UserDefaults`, including your last selected voice
- Plays **even with the silent switch on**, ducks other audio while speaking,
  and continues in the background

## Requirements

- Xcode 27+ (or any Xcode that ships the iOS 27 SDK)
- iOS 17.0 or later on device/simulator

## Run

Open `Speakly.xcodeproj` in Xcode, pick the **Speakly** scheme and an
iPhone/iPad simulator or device, then press ⌘R.

Or build from the command line:

```sh
xcodebuild -project Speakly.xcodeproj -scheme Speakly \
  -destination 'platform=iOS Simulator,name=iPhone 17' build
```

To run on a physical device, set your development team for the target in
Xcode's *Signing & Capabilities* pane.

## Project layout

```
Config/
  Info.plist            # partial plist (UIBackgroundModes: audio)
Speakly/
  App/                 # @main entry point
  Speech/              # AVSpeechSynthesizer controller, voice catalog, previewer
  Storage/             # history persistence (UserDefaults)
  Support/             # metrics, theme, shared styles
  Views/               # editor, playback bar, voice picker, history, settings
```

## Architecture notes

- `SpeechController` owns the `AVSpeechSynthesizer` and exposes observable
  state (status, spoken range, progress) to SwiftUI via the Observation
  framework
- `VoiceLibrary` loads system voices on a background queue so view bodies only
  read cached values
- The editor is a `UIViewRepresentable` around `UITextView` so it can apply
  attributed highlighting to the spoken word range
