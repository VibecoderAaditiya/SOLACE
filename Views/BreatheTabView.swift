import SwiftUI

struct BreathingPattern: Identifiable, Hashable {
    let id: String
    let name: String
    let benefit: String
    let phases: [Phase]

    struct Phase: Hashable {
        let label: String
        let seconds: Int
        let scale: CGFloat
    }

    static let all = [
        BreathingPattern(id: "478", name: "4-7-8 Relax", benefit: "Wind down before sleep", phases: [
            Phase(label: "Inhale", seconds: 4, scale: 1.25),
            Phase(label: "Hold", seconds: 7, scale: 1.25),
            Phase(label: "Exhale", seconds: 8, scale: 0.8)]),
        BreathingPattern(id: "box", name: "Box Breathing", benefit: "Steady your focus", phases: [
            Phase(label: "Inhale", seconds: 4, scale: 1.25),
            Phase(label: "Hold", seconds: 4, scale: 1.25),
            Phase(label: "Exhale", seconds: 4, scale: 0.8),
            Phase(label: "Hold", seconds: 4, scale: 0.8)]),
        BreathingPattern(id: "calm", name: "Even Breathing", benefit: "A simple reset", phases: [
            Phase(label: "Inhale", seconds: 5, scale: 1.25),
            Phase(label: "Exhale", seconds: 5, scale: 0.8)])
    ]
}

struct BreatheTabView: View {
    @ObservedObject private var sound = AmbientSoundManager.shared
    @State private var minutes = 3
    @State private var active: BreathingPattern?

    var body: some View {
        NavigationStack {
            List {
                Buddy(line: "Breathe with me? Tap here.") { active = BreathingPattern.all[0] }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())

                Section {
                    Picker("Length", selection: $minutes) {
                        ForEach([1, 3, 5, 10], id: \.self) { Text("\($0) min").tag($0) }
                    }
                    .pickerStyle(.segmented)
                    ForEach(BreathingPattern.all) { pattern in
                        Button {
                            active = pattern
                        } label: {
                            row(pattern.name, pattern.benefit, "play.circle.fill")
                        }
                    }
                } header: {
                    Text("Breathing")
                }

                Section("Grounding") {
                    NavigationLink("5-4-3-2-1 senses") { GroundingView() }
                    NavigationLink("Hold your blob") { HoldBlobView() }
                }

                Section("Sounds") {
                    ForEach(AmbientSoundManager.availableTracks) { track in
                        let playing = sound.currentTrack == track
                        Button {
                            sound.toggle(track)
                        } label: {
                            row(track.title, track.subtitle, playing ? "stop.fill" : track.icon)
                        }
                        .accessibilityAddTraits(playing ? .isSelected : [])
                    }
                }
            }
            .navigationTitle("Breathe")
            .fullScreenCover(item: $active) { BreathingSessionView(pattern: $0, minutes: minutes) }
        }
    }

    private func row(_ title: String, _ subtitle: String, _ icon: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).foregroundStyle(Color.primary)
                Text(subtitle).font(.caption).foregroundStyle(Color.secondary)
            }
            Spacer()
            Image(systemName: icon).font(.title3)
        }
    }
}

struct BreathingSessionView: View {
    let pattern: BreathingPattern
    let minutes: Int
    @Environment(\.dismiss) private var dismiss
    @State private var label = "Get ready"
    @State private var scale: CGFloat = 0.8
    @State private var finished = false

    var body: some View {
        VStack(spacing: 48) {
            HStack {
                Spacer()
                Button("Done") { dismiss() }
            }
            Spacer()
            BlobMascot(size: 190, eyesClosed: !finished && label != "Get ready")
                .scaleEffect(scale)
            Text(label)
                .font(.system(.title, design: .serif))
                .contentTransition(.opacity)
            Spacer()
            Text(pattern.name).font(.footnote).foregroundStyle(.secondary)
        }
        .padding(24)
        // .task is cancelled on dismiss, so no timer can outlive the screen.
        .task { await run() }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func run() async {
        do {
            try await Task.sleep(for: .seconds(1.5))
            let end = Date().addingTimeInterval(Double(minutes * 60))
            while Date() < end {
                for phase in pattern.phases {
                    label = phase.label
                    SolaceHaptics.gentleTouch()
                    withAnimation(.easeInOut(duration: Double(phase.seconds))) { scale = phase.scale }
                    try await Task.sleep(for: .seconds(phase.seconds))
                }
            }
            label = "Well done"
            finished = true
            withAnimation { scale = 1 }
            SolaceHaptics.success()
        } catch {}
    }
}

struct GroundingView: View {
    @State private var step = 0
    private let steps = [
        "Name 5 things you can see",
        "Name 4 things you can touch",
        "Name 3 things you can hear",
        "Name 2 things you can smell",
        "Name 1 thing you can taste"
    ]

    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            BlobMascot()
            Text(step < steps.count ? steps[step] : "You're here. Nicely done.")
                .font(.system(.title2, design: .serif))
                .multilineTextAlignment(.center)
            Spacer()
            Button(step < steps.count ? "Next" : "Start again") {
                SolaceHaptics.pulse()
                withAnimation { step = step < steps.count ? step + 1 : 0 }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(32)
        .navigationTitle("Grounding")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct HoldBlobView: View {
    @GestureState private var holding = false

    var body: some View {
        VStack(spacing: 32) {
            BlobMascot(size: 220, eyesClosed: holding)
                .scaleEffect(holding ? 0.92 : 1)
                .animation(.spring, value: holding)
                .gesture(DragGesture(minimumDistance: 0).updating($holding) { _, state, _ in state = true })
            Text(holding ? "Breathe slowly. You're okay." : "Press and hold")
                .foregroundStyle(.secondary)
        }
        .navigationTitle("Hold")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: holding) {
            while holding && !Task.isCancelled {
                SolaceHaptics.heartbeat()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }
}

#Preview {
    BreatheTabView()
}
