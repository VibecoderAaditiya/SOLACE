import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: JournalStore
    @AppStorage("showMoodPrompt") private var showMoodPrompt = true
    // "yyyy-MM-dd|water,light": ticks reset when the day changes.
    @AppStorage("habitsDone") private var habitsDone = ""
    @State private var writing: Draft?
    @State private var showingVitals = false
    @StateObject private var health = HealthStore()
    @AppStorage("healthConnected") private var healthConnected = false
    @AppStorage("tourDone") private var tourDone = false
    @AppStorage("manualSleep") private var manualSleep = ""
    @Environment(\.scenePhase) private var scenePhase

    private let habits = [
        (id: "light", title: "Get morning light", icon: "sun.max"),
        (id: "breathe", title: "Take three slow breaths", icon: "wind"),
        (id: "win", title: "Notice one small win", icon: "star"),
        (id: "water", title: "Drink some water", icon: "drop"),
        (id: "move", title: "Move for ten minutes", icon: "figure.walk")
    ]

    var body: some View {
        NavigationStack {
            ScrollViewReader { scroll in
            ScrollView {
                VStack(spacing: 24) {
                    Text(greeting)
                        .id("top")
                        .font(.largeTitle.bold())
                        .frame(maxWidth: .infinity)

                    HStack(spacing: 16) {
                        Button {
                            showingVitals = true
                        } label: {
                            ConcentricRings(vitals: health.vitals)
                                .padding(16)
                                .frame(height: 176)
                                .frame(maxWidth: .infinity)
                                .glass(RoundedRectangle(cornerRadius: 32, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .tourTarget("rings")

                        BlobStage(mood: store.todaysMood,
                                  attention: Attention.first(vitalsWithTypedSleep, hasMood: store.todaysMood != nil,
                                                             hour: Calendar.current.component(.hour, from: Date())))
                            .frame(maxWidth: .infinity)
                            .tourTarget("blob")
                    }

                    if health.available && !healthConnected {
                        Button("Connect Apple Health", systemImage: "heart.text.square") {
                            Task { healthConnected = await health.connect() }
                        }
                        .buttonStyle(.bordered)
                    }
                    SleepCard(sleep: health.vitals.sleep)
                    moodCard
                    promptCard
                    habitCard
                    Text(Prompt.quoteOfTheDay())
                        .font(.system(.subheadline, design: .serif))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding()
                }
                .padding(20)
            }
            // The tour lights up things near the top.
            .onChange(of: tourDone) { if !tourDone { scroll.scrollTo("top", anchor: .bottom) } }
            .refreshable { await health.refresh() }
            .task(id: scenePhase) {
                if healthConnected && scenePhase == .active { await health.connect() }
            }
            // Ask by itself once the tour is over, so the sheet does not cover it.
            .task(id: tourDone) {
                if tourDone && !healthConnected && health.available { healthConnected = await health.connect() }
            }
            .background(GlassBackground())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                NavigationLink {
                    SettingsView()
                } label: {
                    Image(systemName: "gearshape").accessibilityLabel("Settings")
                }
            }
            .sheet(isPresented: $showingVitals) { VitalsDetail(vitals: health.vitals) }
            .sheet(item: $writing) { EntryEditor(draft: $0) }
            }
        }
    }

    // A night typed by hand counts too, when Health has none.
    private var vitalsWithTypedSleep: Vitals {
        var vitals = health.vitals
        vitals.sleep = vitals.sleep ?? SleepSummary.typed(manualSleep).map { SleepSummary(hours: $0) }
        return vitals
    }

    private var moodCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("How are you feeling?").font(.headline)
            HStack(spacing: 0) {
                ForEach(Mood.allCases, id: \.self) { mood in
                    let selected = store.todaysMood == mood
                    Button {
                        SolaceHaptics.pulse()
                        withAnimation(.spring) { store.checkIn(mood) }
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: mood.icon)
                                .font(.title3)
                                .foregroundStyle(selected ? .white : mood.color)
                                .frame(width: 44, height: 44)
                                .background(selected ? mood.color : mood.color.opacity(0.12), in: Circle())
                            Text(mood.title)
                                .font(.caption2)
                                .foregroundStyle(selected ? .primary : .secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            if showMoodPrompt, let mood = store.todaysMood {
                Button(Prompt.forMood(mood)) {
                    writing = Draft(prompt: Prompt.forMood(mood), mood: mood)
                }
                .font(.subheadline)
            }
        }
        .card()
    }

    private var promptCard: some View {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        let prompt = Prompt.seedPrompts[day % Prompt.seedPrompts.count]
        return VStack(alignment: .leading, spacing: 12) {
            Text("Today's prompt").font(.footnote).foregroundStyle(.secondary)
            Text(prompt).font(.system(.title3, design: .serif))
            Button("Write", systemImage: "square.and.pencil") {
                writing = Draft(prompt: prompt, mood: store.todaysMood)
            }
            .buttonStyle(.borderedProminent)
        }
        .card()
    }

    private var habitCard: some View {
        let today = Date().formatted(.iso8601.year().month().day())
        let parts = habitsDone.split(separator: "|")
        let done = parts.count == 2 && parts[0] == today
            ? Set(parts[1].split(separator: ",").map(String.init)) : []

        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Small rituals").font(.headline)
                Spacer()
                Text("\(done.count) of \(habits.count)").font(.footnote).foregroundStyle(.secondary)
            }
            ForEach(habits, id: \.id) { habit in
                let isDone = done.contains(habit.id)
                Button {
                    SolaceHaptics.light()
                    let new = done.symmetricDifference([habit.id])
                    habitsDone = "\(today)|\(new.joined(separator: ","))"
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: habit.icon).frame(width: 24).foregroundStyle(.tint)
                        Text(habit.title).foregroundStyle(isDone ? .secondary : .primary)
                        Spacer()
                        Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(isDone ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isDone ? .isSelected : [])
            }
        }
        .card()
    }

    private var greeting: String {
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<21: return "Good evening"
        default: return "Good night"
        }
    }
}

#Preview {
    HomeView().environmentObject(JournalStore())
}
