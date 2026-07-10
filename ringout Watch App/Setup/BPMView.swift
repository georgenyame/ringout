import SwiftUI

/// Settings 3 — BPM setter. Crown to adjust, capped at 40...140. Time is always 4/4.
struct BPMView: View {
    @ObservedObject var settings: SessionSettings
    let onDone: () -> Void

    @FocusState private var crownFocused: Bool
    @State private var crownScroll = 0.0

    var body: some View {
        VStack(spacing: 6) {
            DoneBar(title: nil, onDone: onDone)

            Spacer()

            Text("\(settings.bpm)")
                .font(.system(size: 52, weight: .bold, design: .rounded))
                .monospacedDigit()

            Text("BPM")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)

            ProgressView(
                value: Double(settings.bpm - GameConfig.minBPM),
                total: Double(GameConfig.maxBPM - GameConfig.minBPM)
            )
            .tint(SettingsTheme.accent)
            .padding(.horizontal, 4)

            HStack {
                Text("\(GameConfig.minBPM)")
                Spacer()
                Text("\(GameConfig.maxBPM)")
            }
            .font(.system(size: 9))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 4)

            Text("4/4")
                .font(.caption2)
                .foregroundStyle(.secondary)

            Spacer()
        }
        .padding(.horizontal, 8)
        .focusable(true)
        .focused($crownFocused)
        .digitalCrownRotation(
            $crownScroll,
            from: Double(GameConfig.minBPM),
            through: Double(GameConfig.maxBPM),
            by: 1,
            sensitivity: .medium,
            isContinuous: false,
            isHapticFeedbackEnabled: true
        )
        .onChange(of: crownScroll) { _, newValue in
            let value = Int(newValue.rounded())
            if value != settings.bpm {
                settings.bpm = value
            }
        }
        .onAppear {
            crownFocused = true
            crownScroll = Double(settings.bpm)
        }
    }
}
