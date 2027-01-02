import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// The conversation with the blob. It is saved on the device and answered on the device.
@MainActor
final class ChatStore: ObservableObject {
    @Published private(set) var messages: [ChatMessage] = []
    @Published private(set) var thinking = false
    private let url = URL.documentsDirectory.appending(path: "chat.json")
    // Holds a LanguageModelSession; typed loosely because it only exists on iOS 26.
    private var session: Any?
    // Bumped by clear(), so a reply still on its way does not come back into an erased chat.
    private var erased = 0

    init() {
        if let data = try? Data(contentsOf: url) {
            url.excludeFromBackup()
            do {
                messages = try JSONDecoder().decode([ChatMessage].self, from: data)
            } catch {
                // Keep the unreadable file so the next save cannot overwrite it.
                let backup = url.appendingPathExtension("corrupt-\(Int(Date().timeIntervalSince1970))")
                try? FileManager.default.moveItem(at: url, to: backup)
            }
        }
    }

    var smart: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26, *) { return SystemLanguageModel.default.isAvailable }
        #endif
        return false
    }

    /// `notes` is a short summary of recent journal entries, so the blob knows how things have been.
    func send(_ text: String, notes: String) async {
        add(ChatMessage(mine: true, text: text))
        if Friend.soundsLikeCrisis(text) {
            add(ChatMessage(mine: false, text: Friend.crisisReply))
            return
        }
        thinking = true
        let before = erased
        let reply = await answer(text, notes: notes)
        thinking = false
        guard before == erased else { return }
        add(ChatMessage(mine: false, text: reply))
    }

    /// Drops the model's memory, for example after a rename.
    func forgetSession() {
        session = nil
    }

    func clear() {
        messages = []
        session = nil
        erased += 1
        save()
    }

    private func answer(_ text: String, notes: String) async -> String {
        #if canImport(FoundationModels)
        if #available(iOS 26, *), smart {
            let current = session as? LanguageModelSession ?? LanguageModelSession(instructions: """
            You are \(UserDefaults.standard.string(forKey: "blobName") ?? "Blob"), a small, warm, leafy blob who is the user's friend inside their private journal app. \
            Reply in under 60 words, in simple kind language. Listen first, reflect what they feel, \
            and ask at most one gentle question. Never judge. You are an AI, not a person or a therapist, \
            and you say so if asked. Do not diagnose or give medical advice. When things sound heavy, \
            gently encourage them to also talk to someone they trust.
            Recent journal notes, for context only:
            \(notes)
            """)
            session = current
            do {
                return try await current.respond(to: text).content
            } catch {
                // Long chats overflow the model's context; start fresh next time.
                session = nil
            }
        }
        #endif
        return Friend.simpleReply(to: text)
    }

    private func add(_ message: ChatMessage) {
        messages.append(message)
        save()
    }

    private func save() {
        do {
            try JSONEncoder().encode(messages).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            url.excludeFromBackup()
        } catch {
            print("Could not save chat: \(error)")
        }
    }
}
