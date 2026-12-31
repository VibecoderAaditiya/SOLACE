import SwiftUI

/// Where the blob is heading and what it is doing right now.
@MainActor
final class BlobActor: ObservableObject {
    struct Walk {
        let from: CGFloat, to: CGFloat
        let start: Date
        let duration: Double
    }

    @Published private(set) var trick: (kind: Trick, start: Date)?
    @Published private(set) var walk: Walk?
    @Published var look = CGSize.zero
    private(set) var x: CGFloat = 0

    func perform(_ kind: Trick) {
        let start = Date()
        trick = (kind, start)
        Task {
            try? await Task.sleep(for: .seconds(kind.duration))
            if trick?.start == start { trick = nil }
        }
    }

    /// Returns when the blob has arrived.
    func stroll(to target: CGFloat) async {
        guard abs(target - x) > 1 else { return }
        let duration = max(0.6, Double(abs(target - x)) / 55)
        look = CGSize(width: target > x ? 1 : -1, height: 0)
        walk = Walk(from: x, to: target, start: Date(), duration: duration)
        x = target
        try? await Task.sleep(for: .seconds(duration))
        walk = nil
        look = .zero
    }

    /// Stands still at once, for reduced motion.
    func place(at target: CGFloat) {
        x = target
        walk = nil
    }
}

/// The mascot plus its tricks and walking, redrawn every frame only while moving.
struct LivelyBlob: View {
    @ObservedObject var actor: BlobActor
    var mood: Mood? = nil
    var size: CGFloat = 100
    var leftArm = 50.0
    var rightArm = 50.0
    var pointingSide = 0.0

    var body: some View {
        TimelineView(.animation(paused: actor.trick == nil && actor.walk == nil)) { time in
            frame(at: time.date)
        }
    }

    private func frame(at now: Date) -> some View {
        var x = actor.x
        var step = 0.0
        var bob = 0.0
        if let walk = actor.walk {
            let t = min(1, max(0, now.timeIntervalSince(walk.start) / walk.duration))
            x = walk.from + (walk.to - walk.from) * Pose.smooth(t)
            let paces = max(2, (walk.duration / 0.28).rounded())
            let swing = sin(t * paces * .pi)
            step = abs(swing) < 0.3 ? 0 : (swing > 0 ? 1 : -1)
            bob = -abs(swing) * Double(size) * 0.05
        }
        let trick = actor.trick
        let pose = trick.map { Pose.of($0.kind, now.timeIntervalSince($0.start) / $0.kind.duration) } ?? Pose()

        return BlobMascot(mood: mood, size: size, eyesClosed: trick?.kind == .giggle,
                          leftArm: leftArm + pose.leftArm - step * 8,
                          rightArm: rightArm + pose.rightArm + step * 8,
                          step: step, pointingSide: trick?.kind == .knock ? 1 : pointingSide,
                          look: actor.look)
            .scaleEffect(x: pose.stretchX, y: pose.stretchY, anchor: .bottom)
            .rotation3DEffect(.degrees(pose.turn), axis: (0, 1, 0))
            .rotationEffect(.degrees(pose.tilt + Double(step) * 3), anchor: .bottom)
            .offset(x: x, y: pose.lift + bob)
    }
}

/// A small curious blob for the other screens: it looks around, and invites you to do something.
struct Buddy: View {
    let line: String
    var mood: Mood? = nil
    /// True while the user is busy with the content, so the blob watches that.
    var watching = false
    let action: () -> Void

    @StateObject private var actor = BlobActor()
    @State private var taps = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 6) {
            LivelyBlob(actor: actor, mood: mood, size: 66)
                .onTapGesture {
                    SolaceHaptics.light()
                    actor.perform([.wave, .jump, .spin, .giggle][taps % 4])
                    taps += 1
                }
                .accessibilityAddTraits(.isButton)

            Button(action: action) {
                Text(line)
                    .font(.subheadline)
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(Color.primary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .glass(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)
            Spacer(minLength: 0)
        }
        .onChange(of: watching) { actor.look = watching ? CGSize(width: 0.3, height: 1) : .zero }
        .task {
            guard !reduceMotion else { return }
            actor.perform(.wave)
            // Curious: peeks down at the page, over at its words, then at you.
            let glances: [CGSize] = [.init(width: 0, height: 1), .zero, .init(width: 1, height: 0.2), .zero, .init(width: -0.8, height: 0.8), .zero]
            var i = 0
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1.8))
                if watching { continue }
                actor.look = glances[i % glances.count]
                if i % 6 == 0 && i > 0 { actor.perform(.peek) }
                if i % 9 == 8 { actor.perform(.jump) }
                i += 1
            }
        }
    }
}
