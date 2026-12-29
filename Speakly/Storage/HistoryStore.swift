import Foundation
import Observation

/// Stores recently spoken texts in `UserDefaults` so they can be replayed.
@MainActor
@Observable
final class HistoryStore {
    struct Entry: Codable, Identifiable, Hashable {
        let id: UUID
        let text: String
        let date: Date
    }

    private(set) var items: [Entry] = []

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let storageKey = "history.v1"
    @ObservationIgnored private let limit = 30

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    /// Records a text at the top of history, de-duplicating and capping the list.
    func record(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        items.removeAll { $0.text == trimmed }
        items.insert(Entry(id: UUID(), text: trimmed, date: .now), at: 0)
        if items.count > limit {
            items = Array(items.prefix(limit))
        }
        save()
    }

    func remove(_ entry: Entry) {
        items.removeAll { $0.id == entry.id }
        save()
    }

    func remove(at offsets: IndexSet) {
        items.remove(atOffsets: offsets)
        save()
    }

    func clear() {
        items.removeAll()
        save()
    }

    private func load() {
        guard let data = defaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([Entry].self, from: data) else {
            return
        }
        items = decoded
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            defaults.set(data, forKey: storageKey)
        }
    }
}
