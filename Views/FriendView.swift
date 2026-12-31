import SwiftUI

struct FriendView: View {
    @EnvironmentObject private var store: JournalStore
    @EnvironmentObject private var chat: ChatStore
    @State private var draft = ""
    @AppStorage("blobName") private var blobName = "Blob"

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 10) {
                            Buddy(line: draft.isEmpty ? "Tell me one thing about today?" : "I'm reading…",
                                  mood: store.todaysMood, watching: !draft.isEmpty) {
                                if draft.isEmpty { draft = "Today I " }
                            }
                            Text("Say anything. It stays on this iPhone.\n\(chat.smart ? "I'm an AI, not a person." : "On this iPhone I can only give simple replies.")")
                                .font(.caption)
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.secondary)
                            ForEach(chat.messages) { bubble($0) }
                            if chat.thinking { ProgressView().id("thinking") }
                            Color.clear.frame(height: 1).id("end")
                        }
                        .padding(16)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: chat.messages.count) { withAnimation { proxy.scrollTo("end") } }
                    .onAppear { proxy.scrollTo("end") }
                }

                HStack(spacing: 10) {
                    TextField("Tell \(blobName)…", text: $draft, axis: .vertical)
                        .lineLimit(1...4)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .glass(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    Button("Send", systemImage: "arrow.up.circle.fill", action: send)
                        .labelStyle(.iconOnly)
                        .font(.largeTitle)
                        .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || chat.thinking)
                }
                .padding(12)
            }
            .background(GlassBackground())
            .navigationTitle(blobName)
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func bubble(_ message: ChatMessage) -> some View {
        Text(message.text)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .foregroundStyle(message.mine ? .white : .primary)
            .background(message.mine ? Color.sage : Color(uiColor: .secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .contextMenu {
                Button("Save to journal", systemImage: "book") {
                    store.save(JournalEntry(mood: store.todaysMood, text: message.text))
                }
            }
            .frame(maxWidth: .infinity, alignment: message.mine ? .trailing : .leading)
            .padding(message.mine ? .leading : .trailing, 40)
    }

    private func send() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        draft = ""
        let notes = store.entries.prefix(5).map {
            "\($0.date.formatted(date: .abbreviated, time: .omitted)): \($0.mood?.title ?? "") \($0.text.prefix(150))"
        }.joined(separator: "\n")
        Task { await chat.send(text, notes: notes) }
    }
}
