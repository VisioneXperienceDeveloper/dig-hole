import SwiftUI

@main
struct DigHoleApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var engine = GameEngine()

    var body: some Scene {
        WindowGroup {
            MainGameView(engine: engine)
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .background, .inactive:
                engine.saveNow()
            case .active:
                engine.processOfflineProgressIfNeeded()
            @unknown default:
                break
            }
        }
    }
}
