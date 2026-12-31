import SwiftUI
import Charts

struct InsightsTabView: View {
    @EnvironmentObject private var store: JournalStore
    @State private var writing: Draft?

    private var recent: [JournalEntry] {
        let start = Calendar.current.date(byAdding: .day, value: -30, to: Date())!
        return store.entries.filter { $0.date >= start }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if store.entries.isEmpty {
                        VStack(spacing: 16) {
                            BlobMascot(size: 120)
                            Text("Check in a few times and your patterns show up here.")
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 80)
                    } else {
                        Buddy(line: store.streak() > 1 ? "\(store.streak()) days in a row! Add a note?" : "Tell me about today and watch this grow.",
                              mood: store.todaysMood) { writing = Draft(mood: store.todaysMood) }
                        stats
                        week
                        moods
                    }
                }
                .padding(16)
            }
            .background(GlassBackground())
            .navigationTitle("Insights")
            .sheet(item: $writing) { EntryEditor(draft: $0) }
        }
    }

    private var stats: some View {
        let written = store.entries.filter { !$0.text.isEmpty }
        let words = written.reduce(0) { $0 + $1.text.split(whereSeparator: \.isWhitespace).count }
        return HStack {
            stat(store.streak(), "Day streak")
            stat(written.count, "Written")
            stat(words, "Words")
        }
        .card()
    }

    private func stat(_ value: Int, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text("\(value)").font(.title.weight(.semibold)).monospacedDigit()
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var week: some View {
        let calendar = Calendar.current
        let days = (0..<7).reversed().map { calendar.date(byAdding: .day, value: -$0, to: Date())! }
        return VStack(alignment: .leading, spacing: 12) {
            Text("Check-ins this week").font(.headline)
            Chart(days, id: \.self) { day in
                let count = store.entries.filter { calendar.isDate($0.date, inSameDayAs: day) }.count
                BarMark(x: .value("Day", day, unit: .day), y: .value("Entries", count), width: 14)
                    .clipShape(Capsule())
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) {
                    AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                }
            }
            .foregroundStyle(Color.sage)
            .frame(height: 140)
        }
        .card()
    }

    private var moods: some View {
        let counts = Mood.allCases
            .map { mood in (mood: mood, count: recent.filter { $0.mood == mood }.count) }
            .filter { $0.count > 0 }
            .sorted { $0.count > $1.count }
        return VStack(alignment: .leading, spacing: 12) {
            Text("Moods, last 30 days").font(.headline)
            if counts.isEmpty {
                Text("No moods logged yet.").foregroundStyle(.secondary)
            } else {
                Chart(counts, id: \.mood) { item in
                    BarMark(x: .value("Count", item.count), y: .value("Mood", item.mood.title))
                        .foregroundStyle(item.mood.color)
                        .annotation(position: .trailing) {
                            Text("\(item.count)").font(.caption).foregroundStyle(.secondary)
                        }
                }
                .chartXAxis(.hidden)
                .frame(height: CGFloat(counts.count) * 36)
            }
        }
        .card()
    }
}

#Preview {
    InsightsTabView().environmentObject(JournalStore())
}
