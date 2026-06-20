// swift-tools-version: 6.0
// NotesKit — the shared "brain" of the app. Both the macOS and iOS apps depend
// on this one package, so logic (storage, markdown styling, UI) is written once.
import PackageDescription

let package = Package(
    name: "NotesKit",
    platforms: [
        .macOS(.v15),
        .iOS(.v18),
    ],
    products: [
        .library(name: "NotesKit", targets: ["NotesKit"]),
    ],
    targets: [
        .target(
            name: "NotesKit",
            // Use the Swift 5 language mode: friendlier concurrency rules for a
            // first version. We can tighten to Swift 6 mode later.
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "NotesKitTests",
            dependencies: ["NotesKit"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
