import SwiftUI

/// The main text input card with placeholder, live highlight, and a stats footer.
struct EditorCard: View {
    @Binding var text: String
    @Binding var isEditing: Bool
    let highlight: NSRange?
    let onUserEdit: () -> Void

    @AppStorage("rateMultiplier") private var rateMultiplier = 1.0

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                SpeakingTextView(
                    text: $text,
                    isEditing: $isEditing,
                    highlight: highlight,
                    onUserEdit: onUserEdit
                )
                if text.isEmpty {
                    Text("Type or paste text to hear it spoken")
                        .font(EditorTypography.font)
                        .foregroundStyle(.tertiary)
                        .padding(.top, 16)
                        .padding(.leading, 12)
                        .allowsHitTesting(false)
                }
            }
            .frame(maxHeight: .infinity)

            Divider()
                .opacity(0.6)
                .padding(.horizontal, 16)

            footer
        }
        .card()
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous))
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Text(statsText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 8)
            Text(SpeechMetrics.estimatedDurationLabel(for: text, rateMultiplier: rateMultiplier))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
            Button {
                text = ""
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(.tertiary)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .opacity(text.isEmpty ? 0 : 1)
            .disabled(text.isEmpty)
            .accessibilityLabel("Clear text")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
    }

    private var statsText: String {
        let characters = SpeechMetrics.characterCount(in: text)
        guard characters > 0 else { return "No text yet" }
        let words = SpeechMetrics.wordCount(in: text)
        let wordLabel = words == 1 ? "word" : "words"
        let characterLabel = characters == 1 ? "character" : "characters"
        return "\(words) \(wordLabel) · \(characters) \(characterLabel)"
    }
}
