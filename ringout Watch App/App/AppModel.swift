import Combine
import CoreGraphics
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    let settings: SessionSettings
    let scene: RingoutScene
    let musicEngine: MusicEngine

    init() {
        let settings = SessionSettings()
        self.settings = settings
        scene = RingoutScene(size: CGSize(width: 184, height: 224))
        musicEngine = MusicEngine(settings: settings)
        bind()
    }

    private func bind() {
        scene.musicEngine = musicEngine
        scene.settings = settings
        musicEngine.onBeat = { [weak scene] _, _, segment in
            scene?.handleBeat(segment: segment)
        }
    }
}
