import SwiftUI

@main
struct AshiPlayerApp: App {
    @StateObject private var client = ServerClient()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(client)
                .preferredColorScheme(.dark)
        }
    }
}
