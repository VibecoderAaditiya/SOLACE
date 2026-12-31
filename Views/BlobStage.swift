import SwiftUI

/// The blob's home above the rings. It walks, reacts to taps and points down at what needs attention.
struct BlobStage: View {
    var mood: Mood?
    var attention: Attention?

    private enum Reaction: CaseIterable {
        case wave, jump, spin, giggle

        var line: String {
            switch self {
            case .wave: return "Hi there!"
            case .jump: return "Boing!"
            case .spin: return "Wheee!"
            case .giggle: return "That tickles!"
            }
        }
    }

    @State private var x: CGFloat = 0
    @State private var step = 0.0
    @State private var reaction: Reaction?
    @State private var taps = 0
    @State private var waving = false
    @State private var lift: CGFloat = 0
    @State private var turn = 0.0
    @State private var tilt = 0.0
    @State private var arrived = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let size: CGFloat = 112

    var body: some View {
        GeometryReader { geo in
            let reach = max(0, geo.size.width / 2 - size * 0.6)

            VStack(spacing: 4) {
                Text(bubble ?? " ")
                    .font(.footnote.weight(.medium))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .glass(Capsule())
                    .opacity(bubble == nil ? 0 : 1)

                BlobMascot(mood: mood, size: size, eyesClosed: reaction == .giggle,
                           leftArm: arms.left, rightArm: arms.right, step: step,
                           pointingSide: pointingSide)
                    .rotation3DEffect(.degrees(turn), axis: (0, 1, 0))
                    .rotationEffect(.degrees(tilt))
                    .offset(x: x, y: lift)
                    .onTapGesture { react() }
                    .onLongPressGesture { react(.giggle) }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint("Tap to play")
                    .accessibilityAction { react() }
            }
            .frame(maxWidth: .infinity)
            // Restarts when the thing to point at changes.
            .task(id: attention) { await roam(reach: reach, column: geo.size.width / 3) }
        }
        .frame(height: size * 1.15 + 44)
        .task(id: taps) {
            guard reaction != nil else { return }
            try? await Task.sleep(for: .seconds(1.8))
            guard !Task.isCancelled else { return }
            withAnimation(.spring) { reaction = nil }
        }
    }

    private var pointing: Bool { arrived && attention != nil && reaction == nil && step == 0 }

    private var bubble: String? {
        reaction?.line ?? (pointing ? attention?.message : nil)
    }

    private var arms: (left: Double, right: Double) {
        if reaction == .wave { return (18, waving ? 150 : 115) }
        if reaction == .jump { return (130, 130) }
        guard pointing else { return (18, 18) }
        // Point down and out, towards the ring beside the blob.
        switch pointingSide {
        case -1: return (58, 18)
        case 1: return (18, 58)
        // The mood card is straight below, so both hands present it.
        default: return (45, 45)
        }
    }

    private var pointingSide: Double {
        guard pointing else { return 0 }
        switch attention {
        case .heart: return -1
        case .steps, .calories: return 1
        default: return 0
        }
    }

    /// Where to stand so the stretched arm ends above the matching ring.
    private func home(_ column: CGFloat) -> CGFloat {
        switch attention {
        case .heart: return -column + size * 0.65
        case .steps: return -size * 0.65
        case .calories: return column - size * 0.65
        default: return 0
        }
    }

    private func react(_ chosen: Reaction? = nil) {
        SolaceHaptics.light()
        let next = chosen ?? Reaction.allCases[taps % Reaction.allCases.count]
        taps += 1
        withAnimation(.spring) { reaction = next }
        guard !reduceMotion else { return }
        switch next {
        case .wave:
            withAnimation(.easeInOut(duration: 0.22).repeatCount(7, autoreverses: true)) { waving.toggle() }
        case .jump:
            withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) { lift = -34 }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.45).delay(0.28)) { lift = 0 }
        case .spin:
            withAnimation(.easeInOut(duration: 0.8)) { turn += 360 }
        case .giggle:
            tilt = 9
            withAnimation(.spring(response: 0.2, dampingFraction: 0.15)) { tilt = 0 }
        }
    }

    private func roam(reach: CGFloat, column: CGFloat) async {
        arrived = false
        guard !reduceMotion else {
            x = home(column)
            arrived = true
            return
        }
        // Stroll to one side, then settle where it has something to show.
        await walk(to: -reach * 0.8)
        await walk(to: reach * 0.8)
        await walk(to: home(column))
        withAnimation(.spring) { arrived = true }
        // Keeps strolling, and comes back to whatever it was pointing at.
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(7))
            await walk(to: CGFloat.random(in: -reach...reach))
            if attention != nil {
                try? await Task.sleep(for: .seconds(0.6))
                await walk(to: home(column))
            }
        }
    }

    private func walk(to target: CGFloat) async {
        let steps = Int(abs(target - x) / 14)
        guard steps > 0 else { return }
        let stride = (target - x) / CGFloat(steps)
        var foot = 1.0
        for _ in 0..<steps {
            if Task.isCancelled { break }
            foot = -foot
            withAnimation(.linear(duration: 0.16)) {
                x += stride
                step = foot
            }
            try? await Task.sleep(for: .seconds(0.16))
        }
        step = 0
    }
}
