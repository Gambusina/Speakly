import SwiftUI

/// Floating transport controls: stop, play/pause, replay, plus a progress capsule.
struct PlaybackBar: View {
    let status: SpeechController.Status
    let progress: Double
    let canPlay: Bool
    let onPlayPause: () -> Void
    let onStop: () -> Void
    let onReplay: () -> Void

    private var isActive: Bool { status != .idle }

    private var playSymbol: String {
        status == .speaking ? "pause.fill" : "play.fill"
    }

    private var playAccessibilityLabel: String {
        switch status {
        case .idle: return "Play"
        case .speaking: return "Pause"
        case .paused: return "Resume"
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            if isActive {
                ProgressCapsule(progress: progress)
                    .transition(.opacity)
            }

            HStack {
                CircleControl(
                    systemImage: "stop.fill",
                    accessibilityLabel: "Stop",
                    isEnabled: isActive,
                    action: onStop
                )
                Spacer()
                Button(action: onPlayPause) {
                    Image(systemName: playSymbol)
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(.white)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 68, height: 68)
                        .background(Theme.gradient, in: Circle())
                        .shadow(color: Theme.accent.opacity(0.4), radius: 12, y: 6)
                        .opacity(canPlay || isActive ? 1 : 0.45)
                }
                .buttonStyle(PressScaleButtonStyle())
                .disabled(!canPlay && !isActive)
                .accessibilityLabel(playAccessibilityLabel)
                Spacer()
                CircleControl(
                    systemImage: "arrow.counterclockwise",
                    accessibilityLabel: "Replay from start",
                    isEnabled: canPlay,
                    action: onReplay
                )
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 14)
        .padding(.bottom, 14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 34, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.10), radius: 18, y: 8)
    }
}

/// A thin rounded progress track that fills as speech advances.
struct ProgressCapsule: View {
    var progress: Double

    var body: some View {
        GeometryReader { geo in
            let clamped = min(max(progress, 0), 1)
            let fillWidth = geo.size.width * clamped
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.08))
                Capsule()
                    .fill(Theme.gradient)
                    .frame(width: fillWidth > 0 ? max(6, fillWidth) : 0)
                    .animation(.linear(duration: 0.25), value: clamped)
            }
        }
        .frame(height: 5)
        .accessibilityHidden(true)
    }
}

private struct CircleControl: View {
    let systemImage: String
    let accessibilityLabel: String
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(isEnabled ? Color.primary : Color.secondary.opacity(0.4))
                .frame(width: 50, height: 50)
                .background(Color.primary.opacity(isEnabled ? 0.07 : 0.035), in: Circle())
        }
        .buttonStyle(PressScaleButtonStyle())
        .disabled(!isEnabled)
        .accessibilityLabel(accessibilityLabel)
    }
}
