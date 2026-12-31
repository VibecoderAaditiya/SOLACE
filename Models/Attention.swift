import Foundation

/// Today's numbers from Apple Health. nil means there is nothing to show.
struct Vitals: Equatable {
    var heart: Double?
    var restingHeart: Double?
    var steps: Double?
    var calories: Double?

    static let stepGoal = 8_000.0
    static let calorieGoal = 400.0
}

/// The one thing the blob should point at.
enum Attention: Equatable {
    case heart, steps, calories, mood

    var message: String {
        switch self {
        case .heart: return "Resting heart rate is high. Sit and breathe?"
        case .steps: return "Few steps so far. Little walk?"
        case .calories: return "Not much movement yet. Stretch?"
        case .mood: return "How are you today?"
        }
    }

    static func first(_ vitals: Vitals, hasMood: Bool, hour: Int) -> Attention? {
        if let resting = vitals.restingHeart, resting > 100 { return .heart }
        // Activity is only worth a nudge once most of the day has passed.
        if hour >= 15, let steps = vitals.steps, steps < Vitals.stepGoal / 2 { return .steps }
        if hour >= 18, let calories = vitals.calories, calories < Vitals.calorieGoal / 2 { return .calories }
        return hasMood ? nil : .mood
    }
}
