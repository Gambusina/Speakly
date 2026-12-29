import SwiftUI

/// Sheet listing recently spoken texts. Selecting one loads it back into the editor.
struct HistorySheet: View {
    @Environment(HistoryStore.self) private var history
    @Environment(\.dismiss) private var dismiss

    let onSelect: (String) -> Void

    var body: some View {
        NavigationStack {
            Group {
                if history.items.isEmpty {
                    ContentUnavailableView(
                        "No History Yet",
                        systemImage: "clock.arrow.circlepath",
                        description: Text("Texts you play will appear here so you can replay them anytime.")
                    )
                } else {
                    List {
                        ForEach(history.items) { entry in
                            Button {
                                onSelect(entry.text)
                                dismiss()
                            } label: {
                                HistoryRow(entry: entry)
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete { offsets in
                            history.remove(at: offsets)
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !history.items.isEmpty {
                        Button("Clear", role: .destructive) {
                            history.clear()
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }
}

private struct HistoryRow: View {
    let entry: HistoryStore.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(entry.text)
                .font(.body)
                .foregroundStyle(.primary)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .padding(.vertical, 2)
    }

    private var subtitle: String {
        let dateText: String
        if Calendar.current.isDateInToday(entry.date) {
            dateText = "Today, " + entry.date.formatted(date: .omitted, time: .shortened)
        } else if Calendar.current.isDateInYesterday(entry.date) {
            dateText = "Yesterday"
        } else {
            dateText = entry.date.formatted(date: .abbreviated, time: .omitted)
        }
        let words = SpeechMetrics.wordCount(in: entry.text)
        return "\(dateText) · \(words) \(words == 1 ? "word" : "words")"
    }
}
