import SwiftUI

struct WelcomeView: View {
    @Binding var hasLaunched: Bool

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            BlobMascot(size: 180)
            Text("SOLACE")
                .font(.system(.largeTitle, design: .serif, weight: .semibold))
                .tracking(6)
            Text("A quiet place to check in.\nYour journal is saved on this iPhone.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Spacer()
            Button {
                withAnimation { hasLaunched = true }
            } label: {
                Text("Begin").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(32)
    }
}

#Preview {
    WelcomeView(hasLaunched: .constant(false))
}
