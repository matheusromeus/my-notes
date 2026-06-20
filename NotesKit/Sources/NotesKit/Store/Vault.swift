import Foundation

/// Remembers which folder ("vault") the user chose as their notes root.
///
/// When you pick a folder with the system file picker, the OS grants your app
/// access to it. To keep that access across app launches we save a
/// **security-scoped bookmark** (a durable, permission-carrying reference) in
/// `UserDefaults`, and re-resolve it on the next launch.
public enum Vault {
    private static let key = "vaultBookmark"

    /// Persist the chosen folder so it's remembered next launch.
    public static func save(_ url: URL) {
        #if os(macOS)
        let options: URL.BookmarkCreationOptions = [.withSecurityScope]
        #else
        let options: URL.BookmarkCreationOptions = []
        #endif
        if let data = try? url.bookmarkData(options: options,
                                            includingResourceValuesForKeys: nil,
                                            relativeTo: nil) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    /// Resolve the previously chosen folder, or `nil` if none / unavailable.
    public static func resolve() -> URL? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        var isStale = false
        #if os(macOS)
        let options: URL.BookmarkResolutionOptions = [.withSecurityScope]
        #else
        let options: URL.BookmarkResolutionOptions = []
        #endif
        guard let url = try? URL(resolvingBookmarkData: data,
                                 options: options,
                                 relativeTo: nil,
                                 bookmarkDataIsStale: &isStale) else { return nil }
        // Begin access for the lifetime of the app run. (We don't pair a stop:
        // the vault stays open while the app is in use, which is what we want.)
        _ = url.startAccessingSecurityScopedResource()
        return url
    }

    /// Forget the saved vault (falls back to the default location next launch).
    public static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
