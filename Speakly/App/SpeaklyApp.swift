import SwiftUI

@main
struct SpeaklyApp: App {
    @State private var speech = SpeechController()
    @State private var history = HistoryStore()
    @State private var library = VoiceLibrary()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(speech)
                .environment(history)
                .environment(library)
        }
    }
}
