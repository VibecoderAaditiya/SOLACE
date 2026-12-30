import SwiftUI

extension Color {
    /// The app icon green. Used for the mascot and accents.
    static let sage = Color(red: 0.310, green: 0.482, blue: 0.392)
}

extension Mood {
    var color: Color {
        switch self {
        case .happy: return Color(red: 0.86, green: 0.64, blue: 0.24)
        case .excited: return Color(red: 0.85, green: 0.47, blue: 0.42)
        case .neutral: return Color(red: 0.40, green: 0.60, blue: 0.50)
        case .sad: return Color(red: 0.37, green: 0.54, blue: 0.72)
        case .angry: return Color(red: 0.74, green: 0.34, blue: 0.30)
        case .anxious: return Color(red: 0.55, green: 0.48, blue: 0.71)
        }
    }
}

extension View {
    /// The one card style in the app: flat, grouped-background, continuous corners.
    func card() -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(Color(uiColor: .secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
