import SwiftUI

/// Where on screen each thing the tour talks about is.
final class TourFrames: ObservableObject {
    static let shared = TourFrames()
    @Published var frames: [String: CGRect] = [:]
}

extension View {
    func tourTarget(_ id: String) -> some View {
        background(GeometryReader { geo in
            Color.clear
                .onAppear { TourFrames.shared.frames[id] = geo.frame(in: .global) }
                .onChange(of: geo.frame(in: .global)) { _, frame in TourFrames.shared.frames[id] = frame }
        })
    }
}

/// First-launch walkthrough: the screen dims, one thing lights up and the blob explains it.
struct TourView: View {
    @Binding var tab: Int
    @AppStorage("tourDone") private var tourDone = false
    @ObservedObject private var targets = TourFrames.shared
    @State private var index = 0
    @AppStorage("blobName") private var blobName = "Blob"

    private let stops: [(target: String, tab: Int, title: String, text: String)] = [
        ("blob", 0, "Hello!", "I live here. Tap me to play. I'll point out anything that needs care."),
        ("rings", 0, "Your rings", "Heart, steps and calories in one place. Tap them for the details."),
        ("tab1", 1, "Journal", "Your private diary. Write, tag and search your days."),
        ("tab2", 2, "Friend", "Talk to me when you don't feel like telling anyone else."),
        ("tab3", 3, "Breathe", "Slow breathing, grounding and calm sounds."),
        ("tab4", 4, "Insights", "See your streak and how your moods move over time.")
    ]

    var body: some View {
        let stop = stops[index]

        GeometryReader { geo in
            let hole = (targets.frames[stop.target] ?? .zero).insetBy(dx: -6, dy: -6)

            ZStack {
                Path { path in
                    path.addRect(CGRect(origin: .zero, size: geo.size))
                    path.addRoundedRect(in: hole, cornerSize: CGSize(width: 24, height: 24))
                }
                .fill(.black.opacity(0.68), style: FillStyle(eoFill: true))

                RoundedRectangle(cornerRadius: 24)
                    .stroke(.white.opacity(0.9), lineWidth: 2)
                    .shadow(color: .white, radius: 8)
                    .frame(width: hole.width, height: hole.height)
                    .position(x: hole.midX, y: hole.midY)

                card(index == 0 ? "Hi, I'm \(blobName)!" : stop.title, stop.text)
                    // Keep the card away from what is lit.
                    .position(x: geo.size.width / 2,
                              y: hole.midY > geo.size.height / 2 ? geo.size.height * 0.33 : geo.size.height * 0.66)
            }
            .animation(.spring(response: 0.45), value: index)
        }
        .ignoresSafeArea()
        .accessibilityAddTraits(.isModal)
    }

    private func card(_ title: String, _ text: String) -> some View {
        VStack(spacing: 12) {
            BlobMascot(size: 84, rightArm: 140)
            Text(title).font(.title3.bold())
            Text(text).multilineTextAlignment(.center).foregroundStyle(.secondary)
            HStack {
                Button("Skip") { finish() }
                Spacer()
                Text("\(index + 1) of \(stops.count)").font(.footnote).foregroundStyle(.secondary)
                Spacer()
                Button(index == stops.count - 1 ? "Done" : "Next") { next() }
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .padding(.horizontal, 28)
    }

    private func next() {
        SolaceHaptics.pulse()
        guard index < stops.count - 1 else { return finish() }
        index += 1
        tab = stops[index].tab
    }

    private func finish() {
        tab = 0
        tourDone = true
    }
}
