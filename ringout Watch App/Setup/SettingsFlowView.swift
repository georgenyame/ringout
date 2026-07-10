import SwiftUI

/// The three swipeable settings pages (Key → Progression → BPM) with page dots.
struct SettingsFlowView: View {
    @ObservedObject var settings: SessionSettings
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0

    var body: some View {
        TabView(selection: $page) {
            KeyWheelView(settings: settings) { dismiss() }
                .tag(0)

            ChordProgressionView(settings: settings) { dismiss() }
                .tag(1)

            BPMView(settings: settings) { dismiss() }
                .tag(2)
        }
        .tabViewStyle(.page)
        .indexViewStyle(.page)
    }
}

enum SettingsTheme {
    static let accent = Color(red: 0.98, green: 0.45, blue: 0.36)
    static let panel = Color(white: 0.94)
    static let panelStroke = Color(white: 0.80)
}

/// A small "Done" button placed at the top-right of a settings page.
struct DoneBar: View {
    let title: String?
    let onDone: () -> Void

    var body: some View {
        HStack {
            if let title {
                Text(title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: onDone) {
                Text("Done")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(SettingsTheme.accent)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 6)
    }
}
