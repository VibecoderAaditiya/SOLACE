import SwiftUI

struct MainTabView: View {
    @AppStorage("tourDone") private var tourDone = false
    @State private var tab = 0
    @State private var typing = false

    private let items = [("Today", "leaf.fill"), ("Journal", "book.fill"), ("Friend", "bubble.left.and.bubble.right.fill"),
                         ("Breathe", "wind"), ("Insights", "chart.bar.fill")]

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $tab) {
                Group {
                    HomeView().tag(0)
                    JournalTabView().tag(1)
                    FriendView().tag(2)
                    BreatheTabView().tag(3)
                    InsightsTabView().tag(4)
                }
                .toolbar(.hidden, for: .tabBar)
            }
            if !typing { bar }
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .overlay {
            if !tourDone { TourView(tab: $tab) }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in typing = true }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in typing = false }
    }

    // Our own bar, so the tour knows where each button is.
    private var bar: some View {
        HStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { index in
                Button {
                    SolaceHaptics.pulse()
                    tab = index
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: items[index].1).font(.title3).frame(height: 24)
                        Text(items[index].0).font(.caption2)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .foregroundStyle(tab == index ? Color.accentColor : .secondary)
                }
                .tourTarget("tab\(index)")
                .accessibilityAddTraits(tab == index ? .isSelected : [])
            }
        }
        .padding(.horizontal, 8)
        .glass(Capsule())
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }
}

#Preview {
    MainTabView().environmentObject(JournalStore()).environmentObject(ChatStore())
}
