import SwiftUI
import UserNotifications

struct SettingsView: View {
    @AppStorage("selectedAppearance") private var selectedAppearance = 0
    @AppStorage("showMoodPrompt") private var showMoodPrompt = true
    @AppStorage("hapticsEnabled") private var hapticsEnabled = true
    @AppStorage("appLock") private var appLock = false
    @AppStorage("dailyReminder") private var dailyReminder = false
    // Seconds after midnight; 20:00 by default.
    @AppStorage("reminderTime") private var reminderTime = 72_000.0
    @EnvironmentObject private var store: JournalStore
    @State private var confirmDelete = false
    @State private var notificationsBlocked = false
    @Environment(\.dismiss) private var dismiss
    @AppStorage("blobName") private var blobName = "Blob"
    @EnvironmentObject private var chat: ChatStore
    @AppStorage("tourDone") private var tourDone = false

    private var reminderDate: Binding<Date> {
        Binding {
            Calendar.current.startOfDay(for: Date()).addingTimeInterval(reminderTime)
        } set: {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: $0)
            reminderTime = Double(parts.hour! * 3600 + parts.minute! * 60)
        }
    }

    var body: some View {
        List {
            Section("Your friend") {
                LabeledContent("Name") {
                    TextField("Blob", text: $blobName.max(16))
                        .multilineTextAlignment(.trailing)
                }
            }

            Section("Appearance") {
                Picker("Theme", selection: $selectedAppearance) {
                    Text("System").tag(0)
                    Text("Light").tag(1)
                    Text("Dark").tag(2)
                }
            }

            Section("Wellness") {
                Toggle("Daily reminder", isOn: $dailyReminder)
                if dailyReminder {
                    DatePicker("Time", selection: reminderDate, displayedComponents: .hourAndMinute)
                }
                Toggle("Mood prompts", isOn: $showMoodPrompt)
                Toggle("Haptics", isOn: $hapticsEnabled)
            }

            Section {
                // Leave Settings first: the tour points at the Today screen.
                Button("Show the tour again") {
                    dismiss()
                    tourDone = false
                }
            }

            Section {
                Toggle("Lock with Face ID or passcode", isOn: $appLock)
                ShareLink("Export journal", item: store.exportText)
                    .disabled(store.entries.isEmpty)
                Button("Delete journal and chat", role: .destructive) { confirmDelete = true }
                    .disabled(store.entries.isEmpty && chat.messages.isEmpty)
                NavigationLink("Privacy policy") { PrivacyView() }
            } header: {
                Text("Privacy")
            } footer: {
                Text("Your journal and chat are saved only on this device and are left out of backups, so export before changing phones. Solace reads Apple Health only to show it to you. Nothing is sent to us.")
            }

            Section {
                Link("Call Tele-MANAS (14416)", destination: URL(string: "tel:14416")!)
            } header: {
                Text("Need to talk to someone?")
            } footer: {
                Text("Free 24/7 mental health helpline in India. Solace is a journal, not medical care.")
            }
        }
        .navigationTitle("Settings")
        .confirmationDialog("Delete your journal and chat? This can't be undone.",
                            isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete all", role: .destructive) {
                store.deleteAll()
                chat.clear()
            }
        }
        .alert("Notifications are off", isPresented: $notificationsBlocked) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Allow them for Solace in the iPhone Settings app, then turn the reminder on again.")
        }
        .onChange(of: dailyReminder) { schedule() }
        .onChange(of: reminderTime) { schedule() }
        .onChange(of: blobName) { chat.forgetSession() }
        // An empty name would send the app back to the naming screen.
        .onDisappear {
            if blobName.trimmingCharacters(in: .whitespaces).isEmpty { blobName = "Blob" }
        }
    }

    private func schedule() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["daily"])
        guard dailyReminder else { return }
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else {
                DispatchQueue.main.async {
                    dailyReminder = false
                    notificationsBlocked = true
                }
                return
            }
            let content = UNMutableNotificationContent()
            content.title = "Solace"
            content.body = "A quiet minute to check in?"
            content.sound = .default
            var time = DateComponents()
            time.hour = Int(reminderTime) / 3600
            time.minute = Int(reminderTime) % 3600 / 60
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
            center.add(UNNotificationRequest(identifier: "daily", content: content, trigger: trigger))
        }
    }
}

#Preview {
    NavigationStack { SettingsView() }.environmentObject(JournalStore()).environmentObject(ChatStore())
}

private extension Binding where Value == String {
    func max(_ length: Int) -> Binding<String> {
        Binding(get: { wrappedValue }, set: { wrappedValue = String($0.prefix(length)) })
    }
}
