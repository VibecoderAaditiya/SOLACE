import SwiftUI

/// The blob's corner beside the rings. It walks, reacts to taps and points at what needs attention.
struct BlobStage: View {
    var mood: Mood?
    var attention: Attention?

    @StateObject private var actor = BlobActor()
    @State private var said: String?
    @State private var saidCount = 0
    @State private var taps = 0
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
                    .animation(.easeInOut(duration: 0.3), value: bubble)
                    // Stays readable when the blob jumps up behind it.
                    .zIndex(1)

                LivelyBlob(actor: actor, mood: mood, size: size, leftArm: arms.left, rightArm: arms.right,
                           pointingSide: pointingSide)
                    .onTapGesture { react() }
                    .onLongPressGesture { react() }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint("Tap to play")
                    .accessibilityAction { react() }
            }
            .frame(maxWidth: .infinity)
            // Restarts when the thing to point at changes.
            .task(id: attention) { await roam(reach: reach) }
        }
        .frame(height: 176)
        // The bubble clears itself a little after the last thing said.
        .task(id: saidCount) {
            try? await Task.sleep(for: .seconds(2.4))
            guard !Task.isCancelled else { return }
            said = nil
        }
        .onChange(of: mood) {
            guard mood != nil else { return }
            say(BlobTalk.of(mood).hello, BlobTalk.of(mood).tricks[0])
        }
        // Chats and moves on its own now and then.
        .task(id: "\(String(describing: mood)) \(String(describing: attention))") {
            var i = 0
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(6))
                guard !Task.isCancelled, said == nil, !pointing else { continue }
                let talk = BlobTalk.of(mood)
                say(talk.idle[i % talk.idle.count], talk.tricks[(i + 1) % talk.tricks.count])
                i += 1
            }
        }
    }

    private var pointing: Bool { arrived && attention != nil && said == nil && actor.walk == nil }

    private var bubble: String? {
        said ?? (pointing ? attention?.message : nil)
    }

    private var arms: (left: Double, right: Double) {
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

    private func react() {
        SolaceHaptics.light()
        let talk = BlobTalk.of(mood)
        say(talk.taps[taps % talk.taps.count], talk.tricks[taps % talk.tricks.count])
        taps += 1
    }

    private func say(_ line: String, _ trick: Trick) {
        said = line
        saidCount += 1
        if !reduceMotion { actor.perform(trick) }
    }

    private func roam(reach: CGFloat) async {
        arrived = false
        guard !reduceMotion else {
            actor.place(at: 0)
            arrived = true
            return
        }
        await actor.stroll(to: -reach)
        while !Task.isCancelled {
            await actor.stroll(to: reach)
            await actor.stroll(to: 0)
            guard !Task.isCancelled else { return }
            arrived = true
            // Looks at what it is pointing at, then back at you.
            for _ in 0..<2 {
                actor.look = attention == .mood || attention == .sleep ? CGSize(width: 0, height: 1) : CGSize(width: -1, height: 0.3)
                try? await Task.sleep(for: .seconds(1.4))
                actor.look = .zero
                try? await Task.sleep(for: .seconds(1.8))
            }
            arrived = false
            await actor.stroll(to: -reach)
        }
    }
}
