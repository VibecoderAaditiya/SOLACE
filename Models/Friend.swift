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
        // Phone keyboards type a curly apostrophe.
        let lower = text.lowercased().replacingOccurrences(of: "\u{2019}", with: "'")
        return ["suicid", "kill myself", "killing myself", "end my life", "end it all", "want to die",
                "wanna die", "self harm", "self-harm", "hurt myself", "cutting myself",
                "no reason to live", "better off without me", "don't want to live", "dont want to live",
                "don't want to be alive", "dont want to be alive",
                "khudkushi", "aatmahatya", "marna chahta", "marna chahti"].contains { lower.contains($0) }
    }

    /// Used when the phone has no on-device model.
    static func simpleReply(to text: String) -> String {
        let words = text.lowercased().replacingOccurrences(of: "\u{2019}", with: "'")
            .split { !$0.isLetter && $0 != "'" }.map(String.init)
        // Whole words only, so "whatever" is not "hate". A trailing * matches any ending.
        func has(_ keys: [String]) -> Bool {
            keys.contains { key in
                key.hasSuffix("*") ? words.contains { $0.hasPrefix(key.dropLast()) } : words.contains(key)
            }
        }
        let replies: [([String], String)] = [
            (["anxious", "anxiety", "stress*", "worried", "worry", "exam*", "deadline*"], "That sounds like a lot to carry. Which part is loudest right now?"),
            (["sad", "lonely", "alone", "cry", "crying", "cried", "hurt*"], "I'm sorry it feels heavy. I'm listening. What happened?"),
            (["angry", "annoyed", "hate", "hated", "frustrat*"], "That would bother me too. What felt most unfair about it?"),
            (["tired", "sleep*", "exhausted"], "Sounds like you're running low. What would feel restful tonight?")
        ]
        if let match = replies.first(where: { has($0.0) }) { return match.1 }
        // "not good" must not be cheered.
        if has(["happy", "great", "good", "excited", "won"]),
           !has(["not", "no", "never", "don't", "dont", "isn't", "wasn't", "can't"]) {
            return "That makes my leaves wiggle! What was the best bit?"
        }
        return "I'm listening. Tell me a little more?"
    }
}
