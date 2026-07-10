import CoreGraphics
import Foundation

/// A tap-through arpeggio order. `order` is a permutation of tone indices into
/// the current chord's [root, 3rd, 5th, 7th] (values 0...3).
struct ArpeggioPreset: Identifiable {
    let id: Int
    let name: String
    let order: [Int]

    static let all: [ArpeggioPreset] = [
        ArpeggioPreset(id: 0, name: "Up", order: [0, 1, 2, 3]),
        ArpeggioPreset(id: 1, name: "Down", order: [3, 2, 1, 0]),
        ArpeggioPreset(id: 2, name: "1-7-3-5", order: [0, 3, 1, 2]),
        ArpeggioPreset(id: 3, name: "1-5-3-7", order: [0, 2, 1, 3]),
        ArpeggioPreset(id: 4, name: "3-1-7-5", order: [1, 0, 3, 2]),
    ]
}

enum GameConfig {
    static let segmentCount = 8
    static let chordCount = 4
    static let segmentsPerChord = 2
    static let maxBricks = 3

    static let minBPM = 40
    static let maxBPM = 140
    static let defaultBPM = 120

    static let maxSwingPercent = 50
    static let swingStep = 5

    // Audio
    static let kickMIDINote = 36
    static let arpOctave = 5

    // Ball motion
    static let minTargetSeparation: CGFloat = .pi / 5 // ~36°

    static func beatDuration(bpm: Int) -> TimeInterval { 60.0 / Double(bpm) }
    static func eighthDuration(bpm: Int) -> TimeInterval { 60.0 / Double(bpm) / 2.0 }
}
