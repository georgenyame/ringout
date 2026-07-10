import Foundation

enum MusicTheory {
    static let pitchNames = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]

    /// Major scale intervals (semitones from the root).
    static let majorScale = [0, 2, 4, 5, 7, 9, 11]

    /// Diatonic seventh-chord roman-numeral labels for a major key.
    static let seventhRoman = ["Imaj7", "ii m7", "iii m7", "IVmaj7", "V7", "vi m7", "vii ø7"]

    static func normalizedPitch(_ value: Int) -> Int {
        ((value % 12) + 12) % 12
    }

    static func normalizedDegree(_ value: Int) -> Int {
        ((value % 7) + 7) % 7
    }

    static func keyName(root: Int) -> String {
        pitchNames[normalizedPitch(root)]
    }

    static func seventhLabel(for degree: Int) -> String {
        seventhRoman[normalizedDegree(degree)]
    }

    /// The bass pitch-class name for a diatonic seventh chord in the key.
    static func chordRootName(root: Int, degree: Int) -> String {
        let semitone = majorScale[normalizedDegree(degree)]
        return pitchNames[normalizedPitch(root + semitone)]
    }

    /// Four stacked-third MIDI notes (root, 3rd, 5th, 7th) for a diatonic seventh chord.
    static func seventhChordMIDINotes(root: Int, degree: Int, octave: Int) -> [Int] {
        let base = (octave + 1) * 12 + normalizedPitch(root)
        let d = normalizedDegree(degree)

        func semitone(atScaleIndex index: Int) -> Int {
            let wrapped = index % 7
            let extraOctave = index / 7
            return majorScale[wrapped] + extraOctave * 12
        }

        return [
            base + semitone(atScaleIndex: d),
            base + semitone(atScaleIndex: d + 2),
            base + semitone(atScaleIndex: d + 4),
            base + semitone(atScaleIndex: d + 6),
        ]
    }

    static func diatonicDegrees() -> [Int] {
        Array(0..<7)
    }
}
