import Foundation
import Combine

/// Journal entries, saved as one JSON file on this device.
final class JournalStore: ObservableObject {
    @Published private(set) var entries: [JournalEntry] = []
    private let url: URL

    init(url: URL = URL.documentsDirectory.appending(path: "journal.json")) {
        self.url = url
        guard let data = try? Data(contentsOf: url) else { return }
        url.excludeFromBackup()
        do {
            entries = try JSONDecoder().decode([JournalEntry].self, from: data)
        } catch {
            // Keep the unreadable file so the next save cannot overwrite it.
            let backup = url.appendingPathExtension("corrupt-\(Int(Date().timeIntervalSince1970))")
            try? FileManager.default.moveItem(at: url, to: backup)
        }
    }

    /// Adds a new entry, or replaces the one with the same id.
    func save(_ entry: JournalEntry) {
        entries.removeAll { $0.id == entry.id }
        entries.append(entry)
        entries.sort { $0.date > $1.date }
        persist()
    }

    /// One quick mood check-in per day; picking again replaces it.
    func checkIn(_ mood: Mood, on date: Date = Date()) {
        let old = entries.first { $0.text.isEmpty && Calendar.current.isDate($0.date, inSameDayAs: date) }
        save(JournalEntry(id: old?.id ?? UUID(), date: date, mood: mood, text: ""))
    }

    func delete(_ entry: JournalEntry) {
        entries.removeAll { $0.id == entry.id }
        persist()
    }

    func deleteAll() {
        entries = []
        persist()
    }

    var todaysMood: Mood? {
        entries.first { $0.mood != nil && Calendar.current.isDateInToday($0.date) }?.mood
    }

    /// Consecutive days with an entry, counting back from today (or yesterday).
    func streak(today: Date = Date(), calendar: Calendar = .current) -> Int {
        let days = Set(entries.map { calendar.startOfDay(for: $0.date) })
        var day = calendar.startOfDay(for: today)
        if !days.contains(day) {
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
        var count = 0
        while days.contains(day) {
            count += 1
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
        return count
    }

    var exportText: String {
        entries.map { entry in
            "\(entry.date.formatted(date: .long, time: .shortened))  \(entry.mood?.title ?? "")\n\(entry.text)"
                + (entry.tags.isEmpty ? "" : "\n" + entry.tags.map { "#\($0)" }.joined(separator: " "))
        }
        .joined(separator: "\n\n")
    }

    private func persist() {
        do {
            try JSONEncoder().encode(entries).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            url.excludeFromBackup()
        } catch {
            print("Could not save journal: \(error)")
        }
    }
}

extension URL {
    /// Keeps private files out of iCloud and computer backups. An atomic write resets this, so call it after each one.
    func excludeFromBackup() {
        var url = self
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? url.setResourceValues(values)
    }
}
