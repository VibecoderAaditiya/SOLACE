import Foundation

/// A move the blob can perform. Each is a pure function of time, so it plays at the screen's frame rate.
enum Trick: CaseIterable {
    case wave, jump, spin, giggle, knock, peek, dance, shake, stretch, sigh

    var duration: Double {
        switch self {
        case .wave: return 1.8
        case .jump: return 1.1
        case .spin: return 1.1
        case .giggle: return 1.2
        case .knock: return 1.2
        case .peek: return 2.0
        case .dance: return 2.2
        case .shake: return 1.0
        case .stretch: return 1.8
        case .sigh: return 2.2
        }
    }
}

struct Pose: Equatable {
    /// Points upwards are negative.
    var lift = 0.0
    var stretchX = 1.0
    var stretchY = 1.0
    var turn = 0.0
    var tilt = 0.0
    // Added to the arm angles.
    var leftArm = 0.0
    var rightArm = 0.0

    /// `t` runs from 0 to 1. Every trick starts and ends at rest.
    static func of(_ trick: Trick, _ t: Double) -> Pose {
        var pose = Pose()
        guard t > 0, t < 1 else { return pose }
        // Eases in over the first sixth and out over the last.
        let fade = smooth(min(1, min(t, 1 - t) * 6))

        switch trick {
        case .wave:
            pose.rightArm = fade * (90 + 24 * sin(t * .pi * 7))
            pose.leftArm = fade * -8
            pose.tilt = fade * (-6 + 2 * sin(t * .pi * 7))
            pose.lift = -fade * 4 * abs(sin(t * .pi * 7))
        case .jump:
            if t < 0.2 {                       // crouch
                squash(&pose, sin(t / 0.2 * .pi / 2) * 0.18)
            } else if t < 0.68 {               // fly, stretched tall
                let u = (t - 0.2) / 0.48
                pose.lift = -46 * sin(.pi * u)
                squash(&pose, 0.18 - 0.30 * sin(min(1, u * 2) * .pi / 2) + 0.12 * max(0, u * 2 - 1))
                pose.leftArm = 95 * sin(.pi * u)
                pose.rightArm = pose.leftArm
            } else {                           // land and wobble
                let u = (t - 0.68) / 0.32
                squash(&pose, 0.22 * sin(u * .pi * 2) * (1 - u))
            }
        case .spin:
            pose.turn = 360 * smooth(t)
            pose.lift = -24 * sin(.pi * t)
            pose.leftArm = 55 * sin(.pi * t)
            pose.rightArm = pose.leftArm
            squash(&pose, -0.08 * sin(.pi * t))
        case .giggle:
            pose.tilt = 10 * sin(t * .pi * 10) * (1 - t)
            squash(&pose, 0.07 * sin(t * .pi * 12) * fade)
            pose.leftArm = 25 * fade
            pose.rightArm = 25 * fade
        case .knock:
            let tap = abs(sin(t * .pi * 3))
            pose.rightArm = fade * (105 + 22 * tap)
            pose.lift = -fade * 9 * tap
            pose.tilt = -fade * 5
        case .peek:
            squash(&pose, 0.11 * fade)
            pose.tilt = 7 * fade * sin(t * .pi * 2)
        case .dance:
            let beat = sin(t * .pi * 4)
            pose.tilt = fade * 13 * beat
            pose.lift = -fade * 14 * abs(beat)
            pose.leftArm = fade * (45 + 45 * beat)
            pose.rightArm = fade * (45 - 45 * beat)
        case .shake:
            pose.tilt = fade * 8 * sin(t * .pi * 13)
            pose.leftArm = fade * 35
            pose.rightArm = fade * 35
            squash(&pose, fade * 0.07)
        case .stretch:
            squash(&pose, -0.16 * fade)
            pose.leftArm = fade * 110
            pose.rightArm = fade * 110
        case .sigh:
            squash(&pose, fade * 0.13)
            pose.tilt = fade * -6
            pose.leftArm = fade * -35
            pose.rightArm = fade * -35
        }
        return pose
    }

    private static func squash(_ pose: inout Pose, _ amount: Double) {
        pose.stretchY = 1 - amount
        pose.stretchX = 1 + amount * 0.8
    }

    static func smooth(_ t: Double) -> Double { t * t * (3 - 2 * t) }
}
