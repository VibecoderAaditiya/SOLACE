import Foundation

struct ChatMessage: Identifiable, Codable, Equatable {
    var id = UUID()
    var date = Date()
    let mine: Bool
    let text: String
}

enum Friend {
    static let crisisReply = """
    I'm really glad you told me. You deserve help from a real person right now. \
    Please call Tele-MANAS on 14416 (free, any time), or 112 if you are in danger. \
    Is there someone you trust who can be with you?
    """

    /// A plain phrase check that runs before any model, so this answer never depends on one.
    static func soundsLikeCrisis(_ text: String) -> Bool {
        let lower = text.lowercased()
        return ["suicid", "kill myself", "killing myself", "end my life", "end it all", "want to die",
                "wanna die", "self harm", "self-harm", "hurt myself", "cutting myself",
                "no reason to live", "better off without me"].contains { lower.contains($0) }
    }

    /// Used when the phone has no on-device model.
    static func simpleReply(to text: String) -> String {
        let lower = text.lowercased()
        let replies: [([String], String)] = [
            (["anxious", "stress", "worried", "exam", "deadline"], "That sounds like a lot to carry. Which part is loudest right now?"),
            (["sad", "lonely", "alone", "cry", "hurt"], "I'm sorry it feels heavy. I'm listening. What happened?"),
            (["angry", "annoyed", "hate", "frustrat"], "That would bother me too. What felt most unfair about it?"),
            (["happy", "great", "good", "excited", "won"], "That makes my leaves wiggle! What was the best bit?"),
            (["tired", "sleep", "exhausted"], "Sounds like you're running low. What would feel restful tonight?")
        ]
        return replies.first { $0.0.contains { lower.contains($0) } }?.1
            ?? "I'm listening. Tell me a little more?"
    }
}
