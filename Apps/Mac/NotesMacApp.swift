import SwiftUI
import NotesKit

/// The macOS app's entry point. Everything real lives in NotesKit's `ContentView`
/// so the iOS app can reuse it. This file is just the macOS-specific shell.
@main
struct NotesMacApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 800, minHeight: 500)
        }
        .commands {
            // Replace the default "New" with nothing special yet; toolbar covers it.
            CommandGroup(replacing: .newItem) {}
        }
    }
}
