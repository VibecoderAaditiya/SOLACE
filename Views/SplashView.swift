import SwiftUI

/// About two seconds on launch: the blob drops in, waves, and the name appears. A tap skips it.
struct SplashView: View {
    let done: () -> Void

    @StateObject private var actor = BlobActor()
    @State private var landed = false
    @State private var titled = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            GlassBackground()
            VStack(spacing: 20) {
                LivelyBlob(actor: actor, size: 150)
                    .offset(y: landed || reduceMotion ? 0 : -600)
                Text("SOLACE")
                    .font(.system(.largeTitle, design: .serif, weight: .semibold))
                    .tracking(6)
                    .opacity(titled ? 1 : 0)
                    .offset(y: titled || reduceMotion ? 0 : 12)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: done)
        .task {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.62)) { landed = true }
            try? await Task.sleep(for: .seconds(0.45))
            if !reduceMotion { actor.perform(.wave) }
            withAnimation(.easeOut(duration: 0.4)) { titled = true }
            try? await Task.sleep(for: .seconds(reduceMotion ? 0.6 : 1.4))
            if !Task.isCancelled { done() }
        }
    }
}
