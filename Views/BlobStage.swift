import SwiftUI

/// The blob's corner beside the rings. It walks, reacts to taps and points at what needs attention.
struct BlobStage: View {
    var mood: Mood?
    var attention: Attention?

    private enum Reaction: CaseIterable {
        case wave, jump, spin, giggle

        var line: String {
            switch self {
            case .wave: return "Hi, it's \(UserDefaults.standard.string(forKey: "blobName") ?? "me")!"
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

    private let size: CGFloat = 104

    var body: some View {
        GeometryReader { geo in
            let reach = max(0, geo.size.width / 2 - size * 0.55)

            VStack(spacing: 0) {
                Text(bubble ?? " ")
                    .font(.caption.weight(.medium))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .glass(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .opacity(bubble == nil ? 0 : 1)
                    // Fixed height, so the blob does not jump when the text changes.
                    .frame(height: 46, alignment: .bottom)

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
            .task(id: attention) { await roam(reach: reach) }
        }
        .frame(height: 176)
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
        if reaction == .wave { return (50, waving ? 160 : 120) }
        if reaction == .jump { return (135, 135) }
        guard pointing else { return (50, 50) }
        // The rings are on the left; everything else is below.
        switch attention {
        case .heart, .steps, .calories: return (95, 50)
        default: return (30, 30)
        }
    }

    private var pointingSide: Double {
        guard pointing else { return 0 }
        switch attention {
        case .heart, .steps, .calories: return -1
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

    private func roam(reach: CGFloat) async {
        arrived = false
        guard !reduceMotion else {
            arrived = true
            return
        }
        await walk(to: -reach)
        while !Task.isCancelled {
            await walk(to: reach)
            await walk(to: 0)
            withAnimation(.spring) { arrived = true }
            try? await Task.sleep(for: .seconds(6))
            await walk(to: -reach)
        }
    }

    private func walk(to target: CGFloat) async {
        let steps = Int(abs(target - x) / 8)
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
