import SpriteKit
import SwiftUI

struct PlayView: View {
    @ObservedObject var appModel: AppModel
    @Environment(\.scenePhase) private var scenePhase
    @FocusState private var crownFocused: Bool
    @State private var crown = 0.0
    @State private var lastCrownStep = 0
    @State private var showSettings = false
    @State private var isPlaying = true
    @State private var focus: ControlFocus?

    private enum ControlFocus: Equatable {
        case arp(Int)
        case swing(Int)
    }

    private let accent = Color(red: 0.98, green: 0.45, blue: 0.36)

    private var scene: RingoutScene { appModel.scene }

    var body: some View {
        ZStack {
            SpriteView(scene: scene)
                .ignoresSafeArea()

            GeometryReader { geo in
                Color.clear
                    .contentShape(Rectangle())
                    .focusable(true)
                    .focused($crownFocused)
                    .digitalCrownRotation(
                        $crown,
                        from: -100_000,
                        through: 100_000,
                        by: 1,
                        sensitivity: .low,
                        isContinuous: true,
                        isHapticFeedbackEnabled: true
                    )
                    .onChange(of: crown) { _, newValue in
                        let step = Int(newValue.rounded())
                        let delta = step - lastCrownStep
                        guard delta != 0 else { return }
                        lastCrownStep = step
                        applyCrown(delta)
                    }
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onEnded { value in
                                handleTap(at: value.location, size: geo.size)
                            }
                    )
                    .onAppear {
                        crownFocused = true
                        updateSceneSize(to: geo.size)
                    }
                    .onChange(of: geo.size) { _, newSize in
                        updateSceneSize(to: newSize)
                    }
            }
            .ignoresSafeArea()
        }
        .overlay(alignment: .top) {
            HStack {
                cornerIconButton(systemName: "gearshape.fill", color: .gray) {
                    showSettings = true
                }

                Spacer(minLength: 0)

                cornerIconButton(
                    systemName: isPlaying ? "stop.fill" : "play.fill",
                    color: accent
                ) {
                    togglePlay()
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .frame(maxWidth: .infinity, alignment: .top)
            .ignoresSafeArea(edges: .top)
        }
        .fullScreenCover(isPresented: $showSettings, onDismiss: {
            crownFocused = true
            applyRunState()
        }) {
            SettingsFlowView(settings: appModel.settings)
        }
        .onChange(of: scenePhase) { _, _ in
            applyRunState()
        }
    }

    private func handleTap(at location: CGPoint, size: CGSize) {
        switch scene.hitTest(viewPoint: location, viewSize: size) {
        case .brick(let index):
            scene.removeBrick(index)
            setFocus(nil)
        case .innerArea(let point):
            scene.addBrick(at: point)
            setFocus(nil)
        case .arpControl(let slot):
            appModel.settings.cycleArpOrder(slot: slot)
            setFocus(.arp(slot))
        case .swingControl(let slot):
            appModel.settings.bumpSwing(slot: slot)
            setFocus(.swing(slot))
        case .none:
            setFocus(nil)
        }
    }

    private func setFocus(_ newFocus: ControlFocus?) {
        focus = newFocus
        switch newFocus {
        case .arp(let slot):
            scene.setFocus(slot: slot, kind: .arp)
        case .swing(let slot):
            scene.setFocus(slot: slot, kind: .swing)
        case .none:
            scene.setFocus(slot: nil, kind: nil)
        }
    }

    private func applyCrown(_ delta: Int) {
        switch focus {
        case .arp(let slot):
            appModel.settings.cycleArpOrder(slot: slot, by: delta)
        case .swing(let slot):
            appModel.settings.adjustSwing(slot: slot, bySteps: delta)
        case .none:
            break
        }
    }

    private func togglePlay() {
        isPlaying.toggle()
        applyRunState()
    }

    private func applyRunState() {
        let active = scenePhase == .active
        let shouldRun = isPlaying && active
        scene.isPaused = !shouldRun
        if shouldRun {
            appModel.musicEngine.reset()
        }
    }

    private func updateSceneSize(to newSize: CGSize) {
        guard newSize != .zero, scene.size != newSize else { return }
        scene.size = newSize
    }

    private func cornerIconButton(
        systemName: String,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 15))
                .foregroundStyle(color)
                .frame(width: 40, height: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview("Play") {
    PlayView(appModel: AppModel())
}
