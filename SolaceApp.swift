import SwiftUI
import LocalAuthentication

@main
struct SolaceApp: App {
    @AppStorage("selectedAppearance") private var selectedAppearance = 0
    @AppStorage("hasLaunched") private var hasLaunched = false
    @AppStorage("appLock") private var appLock = false
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = JournalStore()
    @StateObject private var chat = ChatStore()
    @State private var unlocked = false
    @State private var splash = true
    @AppStorage("blobName") private var blobName = ""
    @State private var named = UserDefaults.standard.string(forKey: "blobName")?.isEmpty == false

    var body: some Scene {
        WindowGroup {
            Group {
                if !hasLaunched {
                    WelcomeView(hasLaunched: $hasLaunched)
                } else if appLock && !unlocked {
                    LockView(unlock: unlock)
                } else if !named && blobName.isEmpty {
                    NameView().onDisappear { named = true }
                } else {
                    MainTabView().privacyCover()
                }
            }
            .overlay {
                if splash {
                    SplashView { withAnimation(.easeOut(duration: 0.35)) { splash = false } }
                        .transition(.opacity)
                }
            }
            .environmentObject(store)
            .environmentObject(chat)
            .tint(.accentColor)
            .preferredColorScheme(selectedAppearance == 1 ? .light : selectedAppearance == 2 ? .dark : nil)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { unlocked = false }
        }
        // Turning the lock on should not lock you out of the screen you are on.
        .onChange(of: appLock) { _, on in
            if on { unlocked = true }
        }
    }

    private func unlock() {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            // No passcode on the device: nothing to check against, so don't trap the user.
            unlocked = true
            return
        }
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Open your journal") { ok, _ in
            DispatchQueue.main.async { unlocked = ok }
        }
    }
}

/// Hides the journal in the app switcher when the lock is on.
private struct PrivacyCover: ViewModifier {
    @AppStorage("appLock") private var appLock = false
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content.overlay {
            if appLock && scenePhase != .active {
                Color(uiColor: .systemBackground).ignoresSafeArea()
            }
        }
    }
}

extension View {
    func privacyCover() -> some View { modifier(PrivacyCover()) }
}

struct LockView: View {
    let unlock: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            BlobMascot(eyesClosed: true)
            Text("Your journal is locked").font(.title3.weight(.semibold))
            Button("Unlock", action: unlock).buttonStyle(.borderedProminent).controlSize(.large)
        }
    }
}
