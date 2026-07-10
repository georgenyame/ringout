import SwiftUI

/// Settings 1 — key selection. Twelve notes on a clock wheel (C at top),
/// crown to rotate the selection, tap a note to pick it. Major keys only.
struct KeyWheelView: View {
    @ObservedObject var settings: SessionSettings
    let onDone: () -> Void

    @FocusState private var crownFocused: Bool
    @State private var crownScroll = 0.0

    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height)
            let radius = size * 0.40

            ZStack {
                ForEach(0..<12, id: \.self) { pitch in
                    noteLabel(pitch: pitch, radius: radius)
                }

                VStack(spacing: 0) {
                    Text(settings.keyLabel)
                        .font(.system(size: 46, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text("MAJOR")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(SettingsTheme.accent)
                }

                VStack {
                    DoneBar(title: nil, onDone: onDone)
                    Spacer()
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .focusable(true)
        .focused($crownFocused)
        .digitalCrownRotation(
            $crownScroll,
            from: 0,
            through: 11,
            by: 1,
            sensitivity: .low,
            isContinuous: true,
            isHapticFeedbackEnabled: true
        )
        .onChange(of: crownScroll) { _, newValue in
            let pitch = ((Int(newValue.rounded()) % 12) + 12) % 12
            if pitch != settings.rootPitchClass {
                settings.rootPitchClass = pitch
            }
        }
        .onAppear {
            crownFocused = true
            crownScroll = Double(settings.rootPitchClass)
        }
    }

    private func noteLabel(pitch: Int, radius: CGFloat) -> some View {
        let angle = Double(pitch) / 12.0 * 2 * .pi // clockwise from top
        let x = radius * sin(angle)
        let y = -radius * cos(angle)
        let selected = pitch == settings.rootPitchClass

        return Text(MusicTheory.pitchNames[pitch])
            .font(.system(size: selected ? 15 : 12, weight: selected ? .bold : .regular))
            .foregroundStyle(selected ? SettingsTheme.accent : Color.secondary)
            .offset(x: x, y: y)
            .onTapGesture {
                settings.rootPitchClass = pitch
                crownScroll = Double(pitch)
            }
    }
}
