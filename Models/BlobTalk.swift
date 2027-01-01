import Foundation

/// What the blob says and does for each mood. Lines stay short: the bubble holds two.
struct BlobTalk {
    /// Said once, right when the mood is picked.
    let hello: String
    /// Said in turn when tapped.
    let taps: [String]
    /// Said on its own while strolling.
    let idle: [String]
    let tricks: [Trick]

    static func of(_ mood: Mood?) -> BlobTalk {
        switch mood {
        case .happy:
            return BlobTalk(hello: "Yay! Happy looks good on you!",
                            taps: ["Hehe, again!", "Best day buddy!", "Dance with me!", "You're glowing!"],
                            idle: ["La la la...", "What made you smile?", "Save this one in your journal?"],
                            tricks: [.dance, .jump, .spin, .giggle])
        case .sad:
            return BlobTalk(hello: "Oh... come sit with me.",
                            taps: ["I'm right here.", "Soft pat. Thank you.", "No need to smile for me.", "Want to write it out?"],
                            idle: ["We can be quiet together.", "Some days are heavy.", "A sip of water, maybe?"],
                            tricks: [.sigh, .peek, .wave])
        case .angry:
            return BlobTalk(hello: "Grr! I'm angry with you!",
                            taps: ["Hey! Do not touch!", "Hmph. Not now.", "Poke me again. I dare you.", "Okay... that helped a bit."],
                            idle: ["Who upset us?", "Stomp stomp stomp.", "Breathe it out with me?"],
                            tricks: [.shake, .jump, .shake, .sigh])
        case .anxious:
            return BlobTalk(hello: "Wobbly day? I've got you.",
                            taps: ["Eep! Gently, please.", "Breathe in... and out.", "One small thing at a time.", "You're safe with me."],
                            idle: ["Feel your feet on the floor.", "Slow breaths. No rush.", "Try the Breathe tab?"],
                            tricks: [.shake, .stretch, .peek])
        case .excited:
            return BlobTalk(hello: "Ooh! Tell me everything!",
                            taps: ["Wheee!", "Higher! Higher!", "I can't sit still!", "Boing boing!"],
                            idle: ["What's the big news?", "Eeee!", "Write it before it fades!"],
                            tricks: [.jump, .spin, .dance])
        case .neutral:
            return BlobTalk(hello: "Okay is okay.",
                            taps: ["Boop.", "That tickles!", "Just chilling.", "Hi again."],
                            idle: ["Nice quiet day.", "Anything small to note?", "Stretch with me?"],
                            tricks: [.wave, .stretch, .giggle])
        case nil:
            return BlobTalk(hello: "How are you today?",
                            taps: ["Boing!", "That tickles!", "Wheee!", "Hi there!"],
                            idle: ["How are you feeling?", "Pick a face below!", "I was waiting for you.", "Hmm hm hmm..."],
                            tricks: [.wave, .jump, .spin, .giggle, .dance, .stretch])
        }
    }
}
