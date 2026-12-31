import Foundation

struct SleepSummary: Equatable {
    var hours: Double
    var deepHours = 0.0
    var remHours = 0.0
    var bedtime: Date?
    var wake: Date?

    static let goal = 8.0

    var verdict: String {
        switch hours {
        case 7...: return "Well rested"
        case 5..<7: return "A bit short"
        default: return "Very short night"
        }
    }

    /// Total time covered. A watch and a phone can record the same night, so overlaps count once.
    static func covered(_ intervals: [DateInterval]) -> TimeInterval {
        var total = 0.0
        var end = Date.distantPast
        for interval in intervals.sorted(by: { $0.start < $1.start }) where interval.end > end {
            total += interval.end.timeIntervalSince(max(interval.start, end))
            end = interval.end
        }
        return total
    }
}
