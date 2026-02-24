import SwiftUI

/// Main entry point for the Letra app.
///
/// Configures two scenes:
/// - The main iOS window (SwiftUI)
/// - The CarPlay template scene (handled by `CarPlaySceneDelegate`)
@main
struct LetraApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
