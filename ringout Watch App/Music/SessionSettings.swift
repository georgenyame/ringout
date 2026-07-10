import Combine
import Foundation

/// The user's musical session: key, 4-chord progression (diatonic 7ths),
/// tempo, and per-chord arpeggio order + swing.
final class SessionSettings: ObservableObject {
    static let slotCount = 4
    static let emptySlot = -1

    @Published var rootPitchClass: Int {
        didSet { persist() }
    }

    /// Four ordered progression slots. Each value is a diatonic degree (0...6)
    /// or `emptySlot` for a blank slot. Duplicates are allowed.
    @Published var progression: [Int] {
        didSet { persist() }
    }

    @Published var bpm: Int {
        didSet {
            let clamped = min(GameConfig.maxBPM, max(GameConfig.minBPM, bpm))
            if clamped != bpm {
                bpm = clamped
                return
            }
            persist()
        }
    }

    /// Per-slot index into `ArpeggioPreset.all`.
    @Published var arpOrderIndex: [Int] {
        didSet { persist() }
    }

    /// Per-slot swing percentage (0...maxSwingPercent).
    @Published var swingPercent: [Int] {
        didSet { persist() }
    }

    init() {
        let defaults = UserDefaults.standard
        rootPitchClass = defaults.object(forKey: Keys.root) as? Int ?? 0
        progression = SessionSettings.normalizedProgression(
            defaults.array(forKey: Keys.progression) as? [Int] ?? [0, 4, 5, 3]
        )
        let savedBPM = defaults.object(forKey: Keys.bpm) as? Int ?? GameConfig.defaultBPM
        bpm = min(GameConfig.maxBPM, max(GameConfig.minBPM, savedBPM))
        arpOrderIndex = SessionSettings.normalizedFour(
            defaults.array(forKey: Keys.arp) as? [Int],
            fallback: 0,
            upper: ArpeggioPreset.all.count - 1
        )
        swingPercent = SessionSettings.normalizedFour(
            defaults.array(forKey: Keys.swing) as? [Int],
            fallback: 0,
            upper: GameConfig.maxSwingPercent
        )
    }

    // MARK: - Derived

    var keyLabel: String {
        MusicTheory.keyName(root: rootPitchClass)
    }

    func degree(slot: Int) -> Int? {
        guard progression.indices.contains(slot) else { return nil }
        let value = progression[slot]
        return value == Self.emptySlot ? nil : value
    }

    func chordLabel(slot: Int) -> String? {
        guard let degree = degree(slot: slot) else { return nil }
        return MusicTheory.seventhLabel(for: degree)
    }

    // MARK: - Mutations

    func setSlot(_ slot: Int, degree: Int?) {
        guard progression.indices.contains(slot) else { return }
        progression[slot] = degree ?? Self.emptySlot
    }

    func clearSlot(_ slot: Int) {
        setSlot(slot, degree: nil)
    }

    func cycleArpOrder(slot: Int, by steps: Int) {
        guard arpOrderIndex.indices.contains(slot), steps != 0 else { return }
        let count = ArpeggioPreset.all.count
        var index = (arpOrderIndex[slot] + steps) % count
        if index < 0 { index += count }
        arpOrderIndex[slot] = index
    }

    /// Advance to the next arpeggio preset (tap behavior).
    func cycleArpOrder(slot: Int) {
        cycleArpOrder(slot: slot, by: 1)
    }

    /// Bump swing by one step, wrapping back to 0 past the max (tap behavior).
    func bumpSwing(slot: Int) {
        guard swingPercent.indices.contains(slot) else { return }
        var next = swingPercent[slot] + GameConfig.swingStep
        if next > GameConfig.maxSwingPercent { next = 0 }
        swingPercent[slot] = next
    }

    func adjustSwing(slot: Int, bySteps steps: Int) {
        guard swingPercent.indices.contains(slot), steps != 0 else { return }
        let next = swingPercent[slot] + steps * GameConfig.swingStep
        swingPercent[slot] = min(GameConfig.maxSwingPercent, max(0, next))
    }

    // MARK: - Normalization

    private static func normalizedProgression(_ raw: [Int]) -> [Int] {
        var array = raw
        if array.count < slotCount {
            array += Array(repeating: emptySlot, count: slotCount - array.count)
        } else if array.count > slotCount {
            array = Array(array.prefix(slotCount))
        }
        return array.map { ($0 == emptySlot || (0...6).contains($0)) ? $0 : emptySlot }
    }

    private static func normalizedFour(_ raw: [Int]?, fallback: Int, upper: Int) -> [Int] {
        var array = raw ?? []
        if array.count < slotCount {
            array += Array(repeating: fallback, count: slotCount - array.count)
        } else if array.count > slotCount {
            array = Array(array.prefix(slotCount))
        }
        return array.map { min(upper, max(0, $0)) }
    }

    // MARK: - Persistence

    private enum Keys {
        static let root = "ringout.key.root"
        static let progression = "ringout.progression.slots"
        static let bpm = "ringout.bpm"
        static let arp = "ringout.arp.order"
        static let swing = "ringout.swing.percent"
    }

    private func persist() {
        let defaults = UserDefaults.standard
        defaults.set(rootPitchClass, forKey: Keys.root)
        defaults.set(progression, forKey: Keys.progression)
        defaults.set(bpm, forKey: Keys.bpm)
        defaults.set(arpOrderIndex, forKey: Keys.arp)
        defaults.set(swingPercent, forKey: Keys.swing)
    }
}
