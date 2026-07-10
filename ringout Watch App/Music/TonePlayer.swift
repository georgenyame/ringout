import AVFoundation
import Foundation

final class TonePlayer {
    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var nextPlayerIndex = 0
    private let sampleRate: Double = 44_100
    private var isReady = false

    init() {
        prepareEngine()
    }

    /// A pitched, harmonically-warm tone (used for the arpeggio).
    func play(midiNote: Int, duration: TimeInterval = 0.2, volume: Float = 0.45) {
        guard isReady, !players.isEmpty else { return }

        let frequency = 440.0 * pow(2.0, Double(midiNote - 69) / 12.0)
        guard let buffer = makeSineBuffer(frequency: frequency, duration: duration, volume: volume) else { return }
        schedule(buffer)
    }

    /// A synthesized percussive kick: a fast pitch-swept, saturated body plus a
    /// short noise click. Deliberately not a pure sine — it carries harmonics.
    func playKick(volume: Float = 0.6) {
        guard isReady, !players.isEmpty else { return }
        guard let buffer = makeKickBuffer(duration: 0.28, volume: volume) else { return }
        schedule(buffer)
    }

    // MARK: - Playback

    private func schedule(_ buffer: AVAudioPCMBuffer) {
        let player = players[nextPlayerIndex]
        nextPlayerIndex = (nextPlayerIndex + 1) % players.count
        player.scheduleBuffer(buffer, at: nil, options: [])
        if !player.isPlaying {
            player.play()
        }
    }

    private func prepareEngine() {
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)
        guard let format else { return }

        for _ in 0..<4 {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            players.append(player)
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            // Levels are baked into each buffer, so keep the master at unity.
            engine.mainMixerNode.outputVolume = 1.0
            try engine.start()
            isReady = true
        } catch {
            players.removeAll()
            isReady = false
        }
    }

    // MARK: - Buffers

    private func makeSineBuffer(frequency: Double, duration: TimeInterval, volume: Float) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)
        guard let format,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channel = buffer.floatChannelData?[0] else {
            return nil
        }

        buffer.frameLength = frameCount
        let attack = Int(sampleRate * 0.014)
        let release = Int(sampleRate * 0.09)
        let total = Int(frameCount)

        for frame in 0..<total {
            let time = Double(frame) / sampleRate
            let fundamental = sin(2.0 * Double.pi * frequency * time)
            let octaveDown = sin(2.0 * Double.pi * (frequency * 0.5) * time)
            let second = sin(2.0 * Double.pi * (frequency * 2.0) * time)
            let third = sin(2.0 * Double.pi * (frequency * 3.0) * time)
            var sample = Float(
                (fundamental * 0.76) +
                (octaveDown * 0.16) +
                (second * 0.06) +
                (third * 0.02)
            )

            if frame < attack {
                sample *= Float(frame) / Float(max(attack, 1))
            } else if frame > total - release {
                sample *= Float(total - frame) / Float(max(release, 1))
            }

            channel[frame] = sample * 0.33 * volume
        }

        return buffer
    }

    private func makeKickBuffer(duration: TimeInterval, volume: Float) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)
        guard let format,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channel = buffer.floatChannelData?[0] else {
            return nil
        }

        buffer.frameLength = frameCount
        let total = Int(frameCount)

        let startFreq = 190.0
        let endFreq = 48.0
        let pitchTau = 0.030 // pitch drops quickly for the "thump"
        let ampTau = 0.115 // body decay
        let clickFrames = Int(sampleRate * 0.006)
        let attackFrames = max(1, Int(sampleRate * 0.002))
        let releaseFrames = max(1, Int(sampleRate * 0.02))

        var phase = 0.0
        for frame in 0..<total {
            let time = Double(frame) / sampleRate
            let freq = endFreq + (startFreq - endFreq) * exp(-time / pitchTau)
            phase += 2.0 * Double.pi * freq / sampleRate

            // Saturated body: harmonics from tanh clipping (no longer a pure sine).
            var sample = tanh(sin(phase) * 2.6)
            sample *= exp(-time / ampTau)

            // Beater click: a brief noise burst at the very start.
            if frame < clickFrames {
                let clickEnv = 1.0 - Double(frame) / Double(clickFrames)
                sample += Double.random(in: -1...1) * clickEnv * 0.6
            }

            if frame < attackFrames {
                sample *= Double(frame) / Double(attackFrames)
            } else if frame > total - releaseFrames {
                sample *= Double(total - frame) / Double(releaseFrames)
            }

            channel[frame] = Float(sample) * 0.9 * volume
        }

        return buffer
    }
}
