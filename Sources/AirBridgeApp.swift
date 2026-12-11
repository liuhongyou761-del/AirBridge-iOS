import SwiftUI

@main
@MainActor
struct AirBridgeApp: App {
    @StateObject private var engine = SyncEngine()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(engine)
        }
    }
}
