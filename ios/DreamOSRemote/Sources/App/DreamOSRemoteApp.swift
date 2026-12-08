import SwiftUI

@main
struct DreamOSRemoteApp: App {
    @StateObject private var activity = RemoteActivityManager()

    var body: some Scene {
        WindowGroup {
            ContentView(activity: activity)
                .background(Color.black.ignoresSafeArea())
                .ignoresSafeArea(.container)
                .preferredColorScheme(.dark)
        }
    }
}
