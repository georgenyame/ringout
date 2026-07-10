import SwiftUI

/// Settings 2 — the four-chord progression builder. Tap a slot to select it,
/// then tap a diatonic 7th chord to fill it. Duplicates are allowed.
struct ChordProgressionView: View {
    @ObservedObject var settings: SessionSettings
    let onDone: () -> Void

    @State private var selectedSlot = 0

    private let columns = [GridItem(.adaptive(minimum: 42), spacing: 4)]

    var body: some View {
        VStack(spacing: 8) {
            DoneBar(title: "PROGRESSION", onDone: onDone)

            HStack(spacing: 5) {
                ForEach(0..<SessionSettings.slotCount, id: \.self) { slot in
                    slotBox(slot)
                }
            }

            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(MusicTheory.diatonicDegrees(), id: \.self) { degree in
                    chordChip(degree)
                }
            }
        }
        .padding(.horizontal, 6)
    }

    private func slotBox(_ slot: Int) -> some View {
        let label = settings.chordLabel(slot: slot)
        let selected = selectedSlot == slot

        return Button {
            if selected {
                settings.clearSlot(slot)
            } else {
                selectedSlot = slot
            }
        } label: {
            Text(label ?? "–")
                .font(.system(size: 11, weight: .semibold))
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: 34)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(SettingsTheme.panel)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(selected ? SettingsTheme.accent : SettingsTheme.panelStroke, lineWidth: selected ? 2 : 1)
                )
                .foregroundStyle(label == nil ? Color.secondary : Color.primary)
        }
        .buttonStyle(.plain)
    }

    private func chordChip(_ degree: Int) -> some View {
        Button {
            settings.setSlot(selectedSlot, degree: degree)
            selectedSlot = (selectedSlot + 1) % SessionSettings.slotCount
        } label: {
            Text(MusicTheory.seventhLabel(for: degree))
                .font(.system(size: 9, weight: .medium))
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(SettingsTheme.panel)
                )
        }
        .buttonStyle(.plain)
    }
}
