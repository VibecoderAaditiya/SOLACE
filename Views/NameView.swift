import SwiftUI

/// The blob asks for a name the first time.
struct NameView: View {
    @AppStorage("blobName") private var blobName = ""
    @State private var draft = ""

    private let ideas = ["Mochi", "Bubu", "Pip", "Sprout"]
    private var name: String { String(draft.trimmingCharacters(in: .whitespacesAndNewlines).prefix(16)) }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                BlobMascot(mood: name.isEmpty ? nil : .excited, size: 170, rightArm: name.isEmpty ? 140 : 120)
                    .padding(.top, 40)
                Text(name.isEmpty ? "I don't have a name yet…\nWhat would you like to call me?" : "\(name)? I love it!")
                    .font(.system(.title2, design: .serif, weight: .semibold))
                    .multilineTextAlignment(.center)
                    .padding(20)
                    .glass(RoundedRectangle(cornerRadius: 28, style: .continuous))

                TextField("Give me a name", text: $draft)
                    .multilineTextAlignment(.center)
                    .font(.title3)
                    .padding(14)
                    .glass(Capsule())
                    .submitLabel(.done)

                HStack(spacing: 10) {
                    ForEach(ideas, id: \.self) { idea in
                        Button(idea) {
                            SolaceHaptics.pulse()
                            draft = idea
                        }
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                    }
                }

                Button {
                    SolaceHaptics.success()
                    blobName = name
                } label: {
                    Text(name.isEmpty ? "Pick a name" : "Call you \(name)").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(name.isEmpty)

                Button("Maybe later") { blobName = "Blob" }
                    .font(.footnote)
            }
            .padding(28)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(GlassBackground())
    }
}

#Preview {
    NameView()
}
