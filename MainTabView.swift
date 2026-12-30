import SwiftUI

struct MainTabView: View {
    @State private var tab = 0

    var body: some View {
        // The system tab bar: it gets the current iOS look for free.
        TabView(selection: $tab) {
            HomeView()
                .tabItem { Label("Today", systemImage: "leaf") }
                .tag(0)
            JournalTabView()
                .tabItem { Label("Journal", systemImage: "book") }
                .tag(1)
            BreatheTabView()
                .tabItem { Label("Breathe", systemImage: "wind") }
                .tag(2)
            InsightsTabView()
                .tabItem { Label("Insights", systemImage: "chart.bar") }
                .tag(3)
        }
        .onChange(of: tab) { SolaceHaptics.pulse() }
    }
}

#Preview {
    MainTabView().environmentObject(JournalStore())
}
