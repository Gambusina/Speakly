import SwiftUI

enum Theme {
    static let accent = Color(red: 0.36, green: 0.34, blue: 0.93)
    static let accentBright = Color(red: 0.49, green: 0.36, blue: 0.98)
    static let accentEnd = Color(red: 0.71, green: 0.30, blue: 0.93)

    static let gradient = LinearGradient(
        colors: [accentBright, accentEnd],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let cardBackground = Color(.secondarySystemGroupedBackground)
    static let pageBackground = Color(.systemGroupedBackground)
    static let cardCornerRadius: CGFloat = 24
}

extension View {
    /// Applies the standard rounded card background.
    func card() -> some View {
        background(
            Theme.cardBackground,
            in: RoundedRectangle(cornerRadius: Theme.cardCornerRadius, style: .continuous)
        )
    }
}

/// Subtle press-down scale used for the circular playback controls.
struct PressScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.93 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}
