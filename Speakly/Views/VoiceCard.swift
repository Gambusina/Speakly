import SwiftUI

/// The voice selector row plus speed, pitch, and volume sliders.
struct VoiceCard: View {
    let title: String
    let subtitle: String
    let quality: String?
    let onTapVoice: () -> Void
    @Binding var rateMultiplier: Double
    @Binding var pitch: Double
    @Binding var volume: Double

    var body: some View {
        VStack(spacing: 0) {
            Button(action: onTapVoice) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Theme.gradient)
                            .frame(width: 38, height: 38)
                        Image(systemName: "waveform")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(title)
                                .font(.headline)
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
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Voice, \(title)")
            .accessibilityHint("Opens the voice picker")

            Divider()
                .padding(.horizontal, 16)
                .opacity(0.7)

            VStack(spacing: 12) {
                TuningSlider(
                    icon: "speedometer",
                    value: $rateMultiplier,
                    range: 0.5...2.0,
                    step: 0.05,
                    label: String(format: "%.2f×", rateMultiplier),
                    accessibilityLabel: "Speed"
                )
                TuningSlider(
                    icon: "tuningfork",
                    value: $pitch,
                    range: 0.5...2.0,
                    step: 0.05,
                    label: String(format: "%.1f×", pitch),
                    accessibilityLabel: "Pitch"
                )
                TuningSlider(
                    icon: "speaker.wave.2.fill",
                    value: $volume,
                    range: 0...1,
                    step: 0.05,
                    label: "\(Int((volume * 100).rounded()))%",
                    accessibilityLabel: "Volume"
                )
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 14)
        }
        .card()
    }
}

private struct TuningSlider: View {
    let icon: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let label: String
    let accessibilityLabel: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 20)
            Slider(value: $value, in: range, step: step)
                .tint(Theme.accent)
                .accessibilityLabel(accessibilityLabel)
            Text(label)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 50, alignment: .trailing)
        }
    }
}

/// Small capsule tag for Enhanced / Premium voices.
struct QualityBadge: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 9, weight: .heavy))
            .tracking(0.4)
            .foregroundStyle(Theme.accent)
            .padding(.horizontal, 6)
            .padding(.vertical, 2.5)
            .background(Theme.accent.opacity(0.14), in: Capsule())
    }
}
