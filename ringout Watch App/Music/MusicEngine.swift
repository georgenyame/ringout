import Combine
import Foundation

/// The musical transport. Driven from the scene's render loop so that the audible
/// kick + arpeggio stay locked to the visible ball. 4/4, four-on-the-floor kick,
/// continuous 8th-note arpeggio (per-chord order + swing), chord per bar, 4-bar loop.
final class MusicEngine: ObservableObject {
    private let settings: SessionSettings
    private let tonePlayer = TonePlayer()

    private var started = false
    private var startTime: TimeInterval = 0
    private var lastBeatIndex = -1
    private var firedOnbeatForBeat = -1
    private var firedOffbeatForBeat = -1
    private var arpStepCounter = 0

    @Published private(set) var currentSlot = 0
    @Published private(set) var currentSegment = 0

    /// Fractional position (0...1) within the current beat, for ball interpolation.
    private(set) var beatPhase: Double = 0

    /// Fired on every beat crossing (main thread): (beatInBar, slot, segment).
    var onBeat: ((Int, Int, Int) -> Void)?

    init(settings: SessionSettings) {
        self.settings = settings
    }

    func reset() {
        started = false
        lastBeatIndex = -1
        firedOnbeatForBeat = -1
        firedOffbeatForBeat = -1
        arpStepCounter = 0
        beatPhase = 0
    }

    /// Advance the transport. Call once per render frame with the scene time.
    func tick(_ now: TimeInterval) {
        if !started {
            started = true
            startTime = now
        }

        let beats = (now - startTime) * Double(settings.bpm) / 60.0
        let beatIndex = Int(floor(beats))
        beatPhase = beats - Double(beatIndex)

        if beatIndex != lastBeatIndex {
            lastBeatIndex = beatIndex
            handleBeat(beatIndex)
        }

        fireArpeggioIfNeeded(beatIndex: beatIndex)
    }

    /// An extra kick fired when the ball strikes a user brick (syncopation).
    func kickAccent() {
        playKick(volume: 0.5)
    }

    // MARK: - Beat handling

    private func handleBeat(_ beatIndex: Int) {
        let segment = segmentIndex(forBeat: beatIndex)
        let slot = segment / GameConfig.segmentsPerChord
        let beatInBar = mod(beatIndex, 4)

        if beatInBar == 0 {
            arpStepCounter = 0
        }

        currentSegment = segment
        currentSlot = slot

        playKick(volume: 0.6)
        onBeat?(beatInBar, slot, segment)
    }

    private func fireArpeggioIfNeeded(beatIndex: Int) {
        let slot = segmentIndex(forBeat: beatIndex) / GameConfig.segmentsPerChord

        if firedOnbeatForBeat != beatIndex {
            firedOnbeatForBeat = beatIndex
            playArpStep(slot: slot)
        }

        let swingFraction = Double(swing(slot: slot)) / 100.0 // 0...0.5
        let offbeatPhase = 0.5 + swingFraction * 0.5 // 0.5...0.75
        if beatPhase >= offbeatPhase, firedOffbeatForBeat != beatIndex {
            firedOffbeatForBeat = beatIndex
            playArpStep(slot: slot)
        }
    }

    private func playArpStep(slot: Int) {
        guard let degree = settings.degree(slot: slot) else {
            arpStepCounter += 1 // keep the phrase position moving through rests
            return
        }

        let presetIndex = clamp(settings.arpOrderIndex[safe: slot] ?? 0, 0, ArpeggioPreset.all.count - 1)
        let order = ArpeggioPreset.all[presetIndex].order
        let toneIndex = order[arpStepCounter % order.count]
        arpStepCounter += 1

        let notes = MusicTheory.seventhChordMIDINotes(
            root: settings.rootPitchClass,
            degree: degree,
            octave: GameConfig.arpOctave
        )
        guard notes.indices.contains(toneIndex) else { return }
        tonePlayer.play(
            midiNote: notes[toneIndex],
            duration: GameConfig.eighthDuration(bpm: settings.bpm) * 0.9,
            volume: 0.3
        )
    }

    private func playKick(volume: Float) {
        tonePlayer.playKick(volume: volume)
    }

    // MARK: - Helpers

    /// Each segment spans 2 beats; 8 segments loop every 16 beats.
    private func segmentIndex(forBeat beatIndex: Int) -> Int {
        mod(Int(floor(Double(beatIndex) / 2.0)), GameConfig.segmentCount)
    }

    private func swing(slot: Int) -> Int {
        settings.swingPercent[safe: slot] ?? 0
    }

    private func mod(_ a: Int, _ n: Int) -> Int { ((a % n) + n) % n }

    private func clamp(_ value: Int, _ lower: Int, _ upper: Int) -> Int {
        min(upper, max(lower, value))
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
