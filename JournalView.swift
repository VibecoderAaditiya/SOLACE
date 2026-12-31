import SwiftUI

/// What the editor sheet opens with.
struct Draft: Identifiable {
    let id = UUID()
    let opened = Date()
    var entry: JournalEntry? = nil
    var prompt = "What's on your mind?"
    var mood: Mood? = nil
}

struct JournalTabView: View {
    @EnvironmentObject private var store: JournalStore
    @State private var search = ""
    @State private var editing: Draft?

    private var shown: [JournalEntry] {
        guard !search.isEmpty else { return store.entries }
        return store.entries.filter {
            $0.text.localizedCaseInsensitiveContains(search)
                || $0.tags.contains { $0.localizedCaseInsensitiveContains(search) }
                || ($0.mood?.title.localizedCaseInsensitiveContains(search) ?? false)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if !store.entries.isEmpty && search.isEmpty {
                    Buddy(line: "What happened today? Tap and tell me.", mood: store.todaysMood) { editing = Draft() }
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }
                ForEach(shown) { entry in
                    Button {
                        editing = Draft(entry: entry, mood: entry.mood)
                    } label: {
                        EntryRow(entry: entry)
                    }
                    .buttonStyle(.plain)
                    .swipeActions {
                        Button("Delete", systemImage: "trash", role: .destructive) { store.delete(entry) }
                    }
                }
            }
            .overlay {
                if store.entries.isEmpty {
                    VStack(spacing: 16) {
                        BlobMascot(size: 120)
                        Text("Nothing here yet").font(.headline)
                        Button("Write your first entry") { editing = Draft() }
                            .buttonStyle(.borderedProminent)
                    }
                } else if shown.isEmpty {
                    ContentUnavailableView.search(text: search)
                }
            }
            .navigationTitle("Journal")
            .searchable(text: $search)
            .toolbar {
                Button("New entry", systemImage: "square.and.pencil") { editing = Draft() }
            }
            .sheet(item: $editing) { EntryEditor(draft: $0) }
        }
    }
}

private struct EntryRow: View {
    let entry: JournalEntry

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: entry.mood?.icon ?? "book")
                .foregroundStyle(entry.mood?.color ?? .sage)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.text.isEmpty ? "Felt \(entry.mood?.title.lowercased() ?? "something")" : entry.text)
                    .lineLimit(3)
                Text(entry.date.formatted(date: .abbreviated, time: .shortened)
                     + entry.tags.map { "  #\($0)" }.joined())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

struct EntryEditor: View {
    let draft: Draft
    @EnvironmentObject private var store: JournalStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var text: String
    @State private var mood: Mood?
    @State private var tags: Set<String>
    @FocusState private var focused: Bool

    private let allTags = ["gratitude", "peace", "nature", "focus", "sleep", "healing"]

    init(draft: Draft) {
        self.draft = draft
        _text = State(initialValue: draft.entry?.text ?? "")
        _mood = State(initialValue: draft.mood)
        _tags = State(initialValue: Set(draft.entry?.tags ?? []))
    }

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var changed: Bool {
        text != (draft.entry?.text ?? "") || mood != draft.mood || tags != Set(draft.entry?.tags ?? [])
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField(draft.prompt, text: $text, axis: .vertical)
                    .lineLimit(8...)
                    .focused($focused)
                Picker("Mood", selection: $mood) {
                    Text("None").tag(Mood?.none)
                    ForEach(Mood.allCases, id: \.self) { Text($0.title).tag(Mood?.some($0)) }
                }
                Section("Tags") {
                    ForEach(allTags, id: \.self) { tag in
                        Button {
                            tags.formSymmetricDifference([tag])
                        } label: {
                            HStack {
                                Text(tag).foregroundStyle(.primary)
                                Spacer()
                                if tags.contains(tag) { Image(systemName: "checkmark") }
                            }
                        }
                    }
                }
            }
            .navigationTitle(draft.entry == nil ? "New Entry" : "Edit Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                        SolaceHaptics.success()
                        dismiss()
                    }
                    .disabled(trimmed.isEmpty)
                }
            }
            // A swipe must not throw away writing.
            .interactiveDismissDisabled(changed)
            .onAppear { focused = draft.entry == nil }
            // Saved on leaving the app, so a lock or a killed app cannot lose it.
            .onChange(of: scenePhase) { _, phase in
                if phase == .background && changed && !trimmed.isEmpty { save() }
            }
            .privacyCover()
        }
    }

    private func save() {
        // draft.id is stable, so saving twice replaces instead of duplicating.
        store.save(JournalEntry(id: draft.entry?.id ?? draft.id,
                                date: draft.entry?.date ?? draft.opened,
                                mood: mood, text: trimmed, tags: tags.sorted()))
    }
}

#Preview {
    JournalTabView().environmentObject(JournalStore())
}
