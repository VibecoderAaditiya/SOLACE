import SwiftUI
import Charts

private struct VitalStyle {
    let colors: [Color]
    static let heart = VitalStyle(colors: [Color(red: 1.0, green: 0.18, blue: 0.33), Color(red: 1.0, green: 0.45, blue: 0.38)])
    static let steps = VitalStyle(colors: [Color(red: 0.0, green: 0.48, blue: 1.0), Color(red: 0.25, green: 0.82, blue: 1.0)])
    static let calories = VitalStyle(colors: [Color(red: 1.0, green: 0.62, blue: 0.0), Color(red: 1.0, green: 0.86, blue: 0.1)])
}

/// Heart, steps and calories as three rings inside one another.
struct ConcentricRings: View {
    let vitals: Vitals
    var width: CGFloat = 13
    /// Bumps the outer ring, as if something tapped it.
    var knocked = false

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            ZStack {
                ring((vitals.heart ?? 0) / 180, .heart, side - width)
                    .scaleEffect(knocked ? 1.045 : 1)
                    .animation(.spring(response: 0.2, dampingFraction: 0.35), value: knocked)
                ring((vitals.steps ?? 0) / Vitals.stepGoal, .steps, side - width * 3.4)
                ring((vitals.calories ?? 0) / Vitals.calorieGoal, .calories, side - width * 5.8)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Heart \(number(vitals.heart)) beats per minute, \(number(vitals.steps)) steps, \(number(vitals.calories)) calories")
    }

    private func ring(_ value: Double, _ style: VitalStyle, _ diameter: CGFloat) -> some View {
        let progress = min(value, 1)
        return ZStack {
            Circle().stroke(style.colors[0].opacity(0.17), lineWidth: width)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(AngularGradient(colors: style.colors, center: .center, startAngle: .zero,
                                        endAngle: .degrees(360 * max(progress, 0.01))),
                        style: StrokeStyle(lineWidth: width, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: style.colors[0].opacity(0.45), radius: 4)
                .animation(.spring(response: 0.8), value: progress)
        }
        .frame(width: diameter, height: diameter)
    }
}

private func number(_ value: Double?, _ digits: Int = 0) -> String {
    value.map { $0.formatted(.number.precision(.fractionLength(digits))) } ?? "–"
}

/// Opens when the rings are tapped.
struct VitalsDetail: View {
    let vitals: Vitals
    @Environment(\.dismiss) private var dismiss

    /// Minutes and seconds per kilometre.
    private var pace: String {
        guard let speed = vitals.walkingSpeed, speed > 0 else { return "–" }
        let seconds = Int(1000 / speed)
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    var body: some View {
        NavigationStack {
            List {
                RingsCompanion(vitals: vitals)
                    .listRowBackground(Color.clear)

                Section("Heart") {
                    row("Latest", number(vitals.heart), "bpm", .heart)
                    row("Resting", number(vitals.restingHeart), "bpm", .heart)
                    row("Range today", "\(number(vitals.heartMin)) to \(number(vitals.heartMax))", "bpm", .heart)
                }
                Section("Walking") {
                    row("Steps", number(vitals.steps), "of \(number(Vitals.stepGoal))", .steps)
                    row("Distance", number(vitals.distanceKm, 2), "km", .steps)
                    row("Average pace", pace, "min/km", .steps)
                    if !vitals.hourlySteps.isEmpty {
                        Chart(Array(vitals.hourlySteps.enumerated()), id: \.offset) { hour, steps in
                            BarMark(x: .value("Hour", hour), y: .value("Steps", steps))
                        }
                        .chartXScale(domain: 0...23)
                        .foregroundStyle(VitalStyle.steps.colors[0])
                        .frame(height: 120)
                        .accessibilityLabel("Steps by hour")
                    }
                }
                Section("Energy") {
                    row("Active calories", number(vitals.calories), "kcal", .calories)
                    row("Exercise", number(vitals.exerciseMinutes), "min", .calories)
                }
            }
            .navigationTitle("Today")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }

    private func row(_ title: String, _ value: String, _ unit: String, _ style: VitalStyle) -> some View {
        HStack {
            Circle().fill(style.colors[0]).frame(width: 9, height: 9)
            Text(title)
            Spacer()
            Text(value).fontWeight(.semibold).monospacedDigit()
            Text(unit).foregroundStyle(.secondary)
        }
    }
}

/// Last night, from Apple Health, or typed in when nothing recorded it.
struct SleepCard: View {
    let sleep: SleepSummary?
    // "yyyy-MM-dd|hours"
    @AppStorage("manualSleep") private var manual = ""

    private var today: String { Date().formatted(.iso8601.year().month().day()) }

    private var typed: Double? {
        let parts = manual.split(separator: "|")
        return parts.count == 2 && parts[0] == today ? Double(parts[1]) : nil
    }

    var body: some View {
        let shown = sleep ?? typed.map { SleepSummary(hours: $0) }

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Sleep", systemImage: "moon.zzz.fill").font(.headline)
                    .foregroundStyle(.indigo)
                Spacer()
                Text(shown?.verdict ?? "No record").font(.footnote).foregroundStyle(.secondary)
            }
            if let shown {
                Text("\(Int(shown.hours))h \(Int(shown.hours * 60) % 60)m")
                    .font(.title.weight(.semibold)).monospacedDigit()
                ProgressView(value: min(shown.hours / SleepSummary.goal, 1)).tint(.indigo)
                if let bed = shown.bedtime, let wake = shown.wake {
                    Text("\(bed.formatted(date: .omitted, time: .shortened)) to \(wake.formatted(date: .omitted, time: .shortened))   Deep \(number(shown.deepHours, 1))h   REM \(number(shown.remHours, 1))h")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            if sleep == nil {
                Stepper(typed == nil ? "How long did you sleep?" : "Adjust hours",
                        value: Binding { typed ?? 7 } set: { manual = "\(today)|\($0)" },
                        in: 0...16, step: 0.5)
                    .font(.subheadline)
            }
        }
        .card()
    }
}
