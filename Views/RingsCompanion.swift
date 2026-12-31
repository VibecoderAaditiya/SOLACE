import SwiftUI

/// The big rings with a small blob under them: it strolls, looks, knocks on the red ring and peeks at the details.
struct RingsCompanion: View {
    let vitals: Vitals
    @StateObject private var actor = BlobActor()
    @State private var knocked = false
    @State private var line = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .top) {
            ConcentricRings(vitals: vitals, width: 22, knocked: knocked)
                .frame(height: 210)

            LivelyBlob(actor: actor, size: 56)
                .offset(y: 196)
                .onTapGesture {
                    SolaceHaptics.light()
                    actor.perform(.giggle)
                }

            Text(line)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .offset(y: 270)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 290, alignment: .top)
        .task { await play() }
    }

    private func play() async {
        guard !reduceMotion else { return }
        let up = CGSize(width: 0, height: -1)
        func pause(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }

        while !Task.isCancelled {
            line = ""
            await actor.stroll(to: -84)
            actor.look = CGSize(width: 0.8, height: -1)
            await pause(1.3)
            actor.look = .zero
            line = "Look at those!"
            await pause(1.2)
            await actor.stroll(to: 0)
            guard !Task.isCancelled else { return }

            actor.look = up
            line = "Knock knock!"
            actor.perform(.knock)
            for _ in 0..<3 {
                await pause(0.2)
                knocked = true
                SolaceHaptics.light()
                await pause(0.2)
                knocked = false
            }

            line = ""
            actor.look = CGSize(width: 0, height: 1)
            actor.perform(.peek)
            line = "Ooh, details down there."
            await pause(2.2)
            actor.look = .zero
            await actor.stroll(to: 84)
            actor.look = CGSize(width: -0.8, height: -1)
            await pause(1.2)
            actor.look = .zero
            line = "You're doing fine."
            actor.perform(.wave)
            await pause(2.0)
        }
    }
}
