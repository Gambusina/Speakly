import AVFoundation
import SwiftUI

/// Searchable list of every installed voice, grouped by language, with previews.
struct VoicePickerView: View {
    @Binding var selectedIdentifier: String

    @Environment(SpeechController.self) private var speech
    @Environment(VoiceLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @AppStorage("rateMultiplier") private var rateMultiplier = 1.0

    @State private var searchText = VoicePickerView.initialSearchText
    @State private var previewer = VoicePreviewer()

    private static let automaticPreviewID = "__automatic__"

    /// Screenshot helper: `simctl launch ... -demoSearch "es"` pre-fills the search.
    private static var initialSearchText: String {
        #if DEBUG
        UserDefaults.standard.string(forKey: "demoSearch") ?? ""
        #else
        ""
        #endif
    }

    private var autoVoice: AVSpeechSynthesisVoice? { library.automaticVoice }
    private var trimmedSearch: String { searchText.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var isSearching: Bool { !trimmedSearch.isEmpty }

    private var filteredGroups: [VoiceCatalog.Group] {
        guard isSearching else { return library.groups }
        return library.groups.compactMap { group in
            let matches = group.voices.filter {
                $0.name.localizedCaseInsensitiveContains(trimmedSearch) ||
                $0.language.localizedCaseInsensitiveContains(trimmedSearch) ||
                group.title.localizedCaseInsensitiveContains(trimmedSearch)
            }
            guard !matches.isEmpty else { return nil }
            return VoiceCatalog.Group(id: group.id, title: group.title, voices: matches)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if library.isLoaded {
                    voiceList
                } else {
                    ProgressView("Loading voices…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(.systemGroupedBackground))
                }
            }
            .navigationTitle("Voice")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search voices"
            )
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .onAppear {
            // Pause ongoing playback so previews are easy to hear.
            speech.pause()
            library.loadIfNeeded()
        }
        .onDisappear {
            previewer.stop()
        }
    }

    private var voiceList: some View {
        List {
            if !isSearching {
                Section {
                    VoiceRow(
                        title: "Automatic",
                        subtitle: VoiceCatalog.subtitle(for: autoVoice, isAutomatic: true),
                        quality: nil,
                        isSelected: selectedIdentifier.isEmpty,
                        isPreviewing: previewer.previewingIdentifier == Self.automaticPreviewID,
                        onSelect: { select("") },
                        onPreview: autoVoice.map { voice in
                            { preview(voice: voice, identifier: Self.automaticPreviewID) }
                        }
                    )
                } footer: {
                    Text("Uses the best voice for your language.")
                }
            }

            if isSearching && filteredGroups.isEmpty {
                ContentUnavailableView {
                    Label("No Voices Found", systemImage: "magnifyingglass")
                } description: {
                    Text("No installed voices match “\(trimmedSearch)”. You can download more in Settings › Accessibility › Spoken Content › Voices.")
                }
                .listRowBackground(Color.clear)
            } else {
                ForEach(filteredGroups) { group in
                    Section(group.title) {
                        ForEach(group.voices, id: \.identifier) { voice in
                            VoiceRow(
                                title: voice.name,
                                subtitle: VoiceCatalog.subtitle(for: voice, isAutomatic: false),
                                quality: VoiceCatalog.qualityLabel(for: voice),
                                isSelected: selectedIdentifier == voice.identifier,
                                isPreviewing: previewer.previewingIdentifier == voice.identifier,
                                onSelect: { select(voice.identifier) },
                                onPreview: { preview(voice: voice, identifier: voice.identifier) }
                            )
                        }
                    }
                }
            }

            Section {
            } footer: {
                Text("Need more voices? Go to Settings › Accessibility › Spoken Content › Voices to download Enhanced and Premium voices.")
            }
        }
        .listStyle(.insetGrouped)
    }

    private func select(_ identifier: String) {
        previewer.stop()
        selectedIdentifier = identifier
        dismiss()
    }

    private func preview(voice: AVSpeechSynthesisVoice, identifier: String) {
        if previewer.previewingIdentifier == identifier {
            previewer.stop()
            return
        }
        previewer.preview(
            voice: voice,
            identifier: identifier,
            rate: AVSpeechUtteranceDefaultSpeechRate * Float(rateMultiplier)
        )
    }
}

private struct VoiceRow: View {
    let title: String
    let subtitle: String
    let quality: String?
    let isSelected: Bool
    let isPreviewing: Bool
    let onSelect: () -> Void
    let onPreview: (() -> Void)?

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onSelect) {
                HStack(spacing: 10) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 21))
                        .foregroundStyle(isSelected ? Theme.accent : Color.secondary.opacity(0.4))
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            if let quality {
                                QualityBadge(text: quality)
                            }
                        }
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(title), \(subtitle)")
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)

            if let onPreview {
                Button(action: onPreview) {
                    Image(systemName: isPreviewing ? "stop.fill" : "speaker.wave.2.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 32, height: 32)
                        .background(Theme.accent.opacity(0.12), in: Circle())
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isPreviewing ? "Stop preview" : "Preview \(title)")
            }
        }
        .padding(.vertical, 2)
    }
}
