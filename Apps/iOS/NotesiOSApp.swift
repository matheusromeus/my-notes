import SwiftUI
import NotesKit

/// The iOS app's entry point. Same `ContentView` as macOS — the three-column
/// layout automatically collapses to a navigation stack on iPhone.
@main
struct NotesiOSApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
