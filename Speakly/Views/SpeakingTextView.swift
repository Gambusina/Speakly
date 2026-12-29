import SwiftUI
import UIKit

/// Shared editor typography so the UIKit text view and the SwiftUI placeholder match.
enum EditorTypography {
    static var uiFont: UIFont {
        let size: CGFloat = 19
        let base = UIFont.systemFont(ofSize: size, weight: .regular)
        let font: UIFont
        if let descriptor = base.fontDescriptor.withDesign(.rounded) {
            font = UIFont(descriptor: descriptor, size: size)
        } else {
            font = base
        }
        return UIFontMetrics(forTextStyle: .body).scaledFont(for: font)
    }

    static var font: Font { Font(uiFont) }
}

/// A `UITextView` wrapper that supports highlighting the word currently being spoken.
struct SpeakingTextView: UIViewRepresentable {
    @Binding var text: String
    @Binding var isEditing: Bool
    var highlight: NSRange?
    var onUserEdit: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.delegate = context.coordinator
        textView.backgroundColor = .clear
        textView.textColor = .label
        textView.tintColor = UIColor(Theme.accent)
        textView.font = EditorTypography.uiFont
        textView.adjustsFontForContentSizeCategory = true
        textView.textContainerInset = UIEdgeInsets(top: 16, left: 12, bottom: 16, right: 12)
        textView.textContainer.lineFragmentPadding = 0
        textView.alwaysBounceVertical = true
        textView.keyboardDismissMode = .interactive
        textView.text = text
        return textView
    }

    func updateUIView(_ textView: UITextView, context: Context) {
        context.coordinator.parent = self

        if textView.text != text, textView.markedTextRange == nil {
            textView.text = text
            context.coordinator.appliedHighlight = nil
        }

        applyHighlight(to: textView, coordinator: context.coordinator)
    }

    private func applyHighlight(to textView: UITextView, coordinator: Coordinator) {
        let storage = textView.textStorage
        let length = storage.length

        let validRange: NSRange? = highlight.flatMap { range in
            guard range.location != NSNotFound, range.location >= 0, range.location < length else { return nil }
            let upper = min(NSMaxRange(range), length)
            guard upper > range.location else { return nil }
            return NSRange(location: range.location, length: upper - range.location)
        }

        guard coordinator.appliedHighlight != validRange else { return }

        if let old = coordinator.appliedHighlight {
            let clamped = NSIntersectionRange(old, NSRange(location: 0, length: length))
            if clamped.length > 0 {
                storage.removeAttribute(.backgroundColor, range: clamped)
            }
        }

        if let new = validRange {
            storage.addAttribute(
                .backgroundColor,
                value: UIColor(Theme.accent).withAlphaComponent(0.28),
                range: new
            )
            if !textView.isFirstResponder {
                textView.scrollRangeToVisible(new)
            }
        }

        coordinator.appliedHighlight = validRange
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: SpeakingTextView
        var appliedHighlight: NSRange?

        init(_ parent: SpeakingTextView) {
            self.parent = parent
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            if !parent.isEditing {
                parent.isEditing = true
            }
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            if parent.isEditing {
                parent.isEditing = false
            }
        }

        func textViewDidChange(_ textView: UITextView) {
            let newText = textView.text ?? ""
            if parent.text != newText {
                parent.text = newText
            }
            parent.onUserEdit()
        }
    }
}
