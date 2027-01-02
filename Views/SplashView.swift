import SwiftUI

/// The launch show, under three seconds: the blob drops in, jumps, throws ring-coloured bubbles
/// and the name pops up letter by letter. A tap skips it.
struct SplashView: View {
    let done: () -> Void

    @StateObject private var actor = BlobActor()
    @State private var landed = false
    @State private var burst = false
    @State private var titled = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // The app's three ring colours plus its green.
    private let bubbles: [Color] = [.red, .blue, .yellow, .sage]
    private let letters = Array("SOLACE")

    var body: some View {
        ZStack {
            GlassBackground()
            VStack(spacing: 28) {
                ZStack {
                    ForEach(0..<12, id: \.self) { i in
                        let angle = Double(i) / 12 * 2 * .pi
                        let reach: Double = i % 2 == 0 ? 150 : 115
                        Circle()
                            .fill(bubbles[i % bubbles.count])
                            .frame(width: i % 2 == 0 ? 20 : 13)
                            // Stays solid for most of the flight, then fades.
                            .opacity(burst ? 0 : 1)
                            .animation(.easeIn(duration: 0.9), value: burst)
                            .offset(x: burst ? cos(angle) * reach : 0, y: burst ? sin(angle) * reach : 0)
                            .scaleEffect(burst ? 1 : 0.2)
                            .opacity(titled ? 1 : 0)
                    }
                    LivelyBlob(actor: actor, size: 150)
                        .offset(y: landed || reduceMotion ? 0 : -600)
                }
                HStack(spacing: 6) {
                    ForEach(letters.indices, id: \.self) { i in
                        Text(String(letters[i]))
                            .font(.system(.largeTitle, design: .serif, weight: .semibold))
                            .opacity(titled ? 1 : 0)
                            .offset(y: titled || reduceMotion ? 0 : 30)
                            .scaleEffect(titled || reduceMotion ? 1 : 0.3)
                            .animation(.spring(response: 0.4, dampingFraction: 0.5).delay(Double(i) * 0.07), value: titled)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Solace")
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: done)
        .task { await play() }
    }

    private func play() async {
        func pause(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }
        guard !reduceMotion else {
            titled = true
            await pause(0.8)
            if !Task.isCancelled { done() }
            return
        }
        // Looks down while falling.
        actor.look = CGSize(width: 0, height: 1)
        withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { landed = true }
        await pause(0.4)
        guard !Task.isCancelled else { return }
        SolaceHaptics.light()
        actor.look = .zero
        actor.perform(.jump)
        await pause(0.45)
        titled = true
        withAnimation(.easeOut(duration: 0.8)) { burst = true }
        await pause(0.7)
        guard !Task.isCancelled else { return }
        actor.perform(.wave)
        await pause(1.1)
        if !Task.isCancelled { done() }
    }
}
