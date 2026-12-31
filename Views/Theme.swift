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
    /// Liquid Glass on iOS 26, frosted material before that.
    @ViewBuilder
    func glass(_ shape: some Shape) -> some View {
        if #available(iOS 26, *) {
            glassEffect(.regular, in: shape)
        } else {
            background(.ultraThinMaterial, in: shape)
                .overlay(shape.stroke(.white.opacity(0.35), lineWidth: 1))
        }
    }

    /// The one card style in the app.
    func card() -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .glass(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

/// Soft colour behind the glass; glass over a flat grey looks like plain grey.
struct GlassBackground: View {
    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground)
            Circle().fill(Color.sage.opacity(0.28)).frame(width: 340).blur(radius: 90).offset(x: -140, y: -260)
            Circle().fill(.blue.opacity(0.14)).frame(width: 300).blur(radius: 90).offset(x: 160, y: -40)
            Circle().fill(.orange.opacity(0.12)).frame(width: 300).blur(radius: 90).offset(x: -100, y: 300)
        }
        .ignoresSafeArea()
    }
}
