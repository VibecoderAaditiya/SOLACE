import SwiftUI

/// Three separate smartwatch-style rings.
struct VitalRings: View {
    let vitals: Vitals

    var body: some View {
        HStack(alignment: .top, spacing: 18) {
            ring("Heart", "heart.fill", vitals.heart, goal: 180, unit: "bpm",
                 colors: [Color(red: 1.0, green: 0.18, blue: 0.33), Color(red: 1.0, green: 0.45, blue: 0.38)])
            ring("Steps", "figure.walk", vitals.steps, goal: Vitals.stepGoal, unit: "steps",
                 colors: [Color(red: 0.0, green: 0.48, blue: 1.0), Color(red: 0.25, green: 0.82, blue: 1.0)])
            ring("Calories", "flame.fill", vitals.calories, goal: Vitals.calorieGoal, unit: "kcal",
                 colors: [Color(red: 1.0, green: 0.62, blue: 0.0), Color(red: 1.0, green: 0.86, blue: 0.1)])
        }
    }

    private func ring(_ name: String, _ icon: String, _ value: Double?, goal: Double,
                      unit: String, colors: [Color]) -> some View {
        let progress = min((value ?? 0) / goal, 1)
        let text = value.map { $0.formatted(.number.precision(.fractionLength(0))) } ?? "–"

        return VStack(spacing: 10) {
            ZStack {
                Circle().stroke(colors[0].opacity(0.16), lineWidth: 9)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(AngularGradient(colors: colors, center: .center, startAngle: .zero,
                                            endAngle: .degrees(360 * max(progress, 0.01))),
                            style: StrokeStyle(lineWidth: 9, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .shadow(color: colors[0].opacity(0.45), radius: 5)
                    .animation(.spring(response: 0.8), value: progress)
                Image(systemName: icon).font(.title3).foregroundStyle(colors[0])
            }
            .frame(width: 66, height: 66)

            VStack(spacing: 1) {
                Text(text).font(.title3.weight(.semibold)).monospacedDigit()
                Text(unit).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity)
        .glass(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(value == nil ? "\(name), no data" : "\(name), \(text) \(unit)")
    }
}
