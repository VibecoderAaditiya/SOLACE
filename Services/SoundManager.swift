import AVFoundation
import Combine

struct AmbientTrack: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
}

/// Ambient sounds generated in code, so there are no audio files to ship.
final class AmbientSoundManager: ObservableObject {
    static let shared = AmbientSoundManager()

    static let availableTracks = [
        AmbientTrack(id: "rain", title: "Soft Rain", subtitle: "Gentle hiss", icon: "cloud.rain"),
        AmbientTrack(id: "ocean", title: "Ocean Waves", subtitle: "Slow swells", icon: "water.waves"),
        AmbientTrack(id: "bowl", title: "Singing Bowl", subtitle: "Soft 432 Hz tone", icon: "bell")
    ]

    @Published private(set) var currentTrack: AmbientTrack?
    private var engine: AVAudioEngine?
    private var interruption: NSObjectProtocol?

    private init() {
        // A call or alarm stops the engine; the stop button must not stay lit.
        interruption = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.stop() }
    }

    func toggle(_ track: AmbientTrack) {
        let wasPlaying = currentTrack == track
        stop()
        if !wasPlaying { play(track) }
    }

    func stop() {
        engine?.stop()
        engine = nil
        currentTrack = nil
    }

    private func play(_ track: AmbientTrack) {
        let sampleRate = 44_100.0
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }

        var time = 0.0
        var low: Float = 0
        let id = track.id
        let source = AVAudioSourceNode(format: format) { _, _, frames, buffers in
            let output = UnsafeMutableAudioBufferListPointer(buffers)
            for frame in 0..<Int(frames) {
                time += 1 / sampleRate
                let noise = Float.random(in: -1...1)
                let value: Float
                switch id {
                case "rain":
                    low += 0.25 * (noise - low)
                    value = low * 0.25
                case "ocean":
                    low += 0.02 * (noise - low)
                    let swell = Float(0.55 + 0.45 * sin(2 * .pi * time / 9))
                    value = low * swell * 1.6
                default:
                    let tone = sin(2 * .pi * 432 * time) + 0.3 * sin(2 * .pi * 1188 * time)
                    let strike = exp(-time.truncatingRemainder(dividingBy: 8) / 3)
                    // Short ramp so each new strike does not click.
                    let attack = min(1, time.truncatingRemainder(dividingBy: 8) * 50)
                    value = Float(tone * strike * attack) * 0.18
                }
                for buffer in output {
                    buffer.mData?.assumingMemoryBound(to: Float.self)[frame] = value
                }
            }
            return noErr
        }

        let engine = AVAudioEngine()
        engine.attach(source)
        engine.connect(source, to: engine.mainMixerNode, format: format)
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
            try AVAudioSession.sharedInstance().setActive(true)
            try engine.start()
            self.engine = engine
            currentTrack = track
        } catch {
            print("Could not start sound: \(error)")
        }
    }
}
