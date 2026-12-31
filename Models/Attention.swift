import Foundation

/// Today's numbers from Apple Health. nil means there is nothing to show.
struct Vitals: Equatable {
    var heart: Double?
    var restingHeart: Double?
    var steps: Double?
    var calories: Double?
    var distanceKm: Double?
    /// Average walking speed in metres per second.
    var walkingSpeed: Double?
    var exerciseMinutes: Double?
    var heartMin: Double?
    var heartMax: Double?
    var hourlySteps: [Double] = []
    var sleep: SleepSummary?

    static let stepGoal = 8_000.0
    static let calorieGoal = 400.0
}

/// The one thing the blob should point at.
enum Attention: Equatable {
    case heart, steps, calories, sleep, mood

    var message: String {
        switch self {
        case .heart: return "Heart is high. Breathe with me?"
        case .steps: return "Few steps. Little walk?"
        case .calories: return "Let's stretch a bit?"
        case .sleep: return "Short night. Go gently."
        case .mood: return "How are you today?"
        }
    }

    static func first(_ vitals: Vitals, hasMood: Bool, hour: Int) -> Attention? {
        if let resting = vitals.restingHeart, resting > 100 { return .heart }
        if hour < 12, let sleep = vitals.sleep, sleep.hours < 5 { return .sleep }
        // Activity is only worth a nudge once most of the day has passed.
        if hour >= 15, let steps = vitals.steps, steps < Vitals.stepGoal / 2 { return .steps }
        if hour >= 18, let calories = vitals.calories, calories < Vitals.calorieGoal / 2 { return .calories }
        return hasMood ? nil : .mood
    }
}
