import Foundation

/// Decides WHERE the notes folder lives on disk.
///
/// We deliberately use a plain on-disk folder instead of a special "iCloud
/// document container". Why? A container needs app signing + an iCloud
/// entitlement, which needs an Apple Developer account set up. A plain folder
/// needs none of that, so the app runs immediately on this machine.
///
/// On macOS we point at the *real* iCloud Drive folder when it exists, so the
/// files still sync across devices through iCloud — sync is just iCloud copying
/// files, which it does for any folder inside iCloud Drive.
///
/// See docs/adr/0002-icloud-files-no-custom-sync.md for the full reasoning.
public enum NotesLocation {
    /// Name of the sub-folder that holds all notes.
    public static let folderName = "Notes"

    public static func rootURL() -> URL {
        let fm = FileManager.default
        let base: URL

        #if os(macOS)
        // This path is the on-disk location of iCloud Drive on a Mac.
        let iCloudDrive = fm.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Mobile Documents/com~apple~CloudDocs", isDirectory: true)
        if fm.fileExists(atPath: iCloudDrive.path) {
            base = iCloudDrive
        } else {
            base = fm.homeDirectoryForCurrentUser
                .appendingPathComponent("Documents", isDirectory: true)
        }
        #else
        // On iOS apps can't reach arbitrary iCloud paths without entitlements,
        // so we use the app's own Documents directory (made visible in the
        // Files app via Info.plist keys set in the Xcode project).
        base = fm.urls(for: .documentDirectory, in: .userDomainMask).first!
        #endif

        let root = base.appendingPathComponent(folderName, isDirectory: true)
        try? fm.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }
}
