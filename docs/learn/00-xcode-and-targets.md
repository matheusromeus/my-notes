# 00 — Xcode, projects, targets, schemes, packages

New to Apple development? This explains the words you'll keep seeing.

## Xcode
Apple's all-in-one app for building Apple software: code editor, compiler, debugger,
Simulator, and the tool that signs and installs apps. We mostly drive it from the
command line (`xcodebuild`), but it's the same machinery.

- **Command Line Tools vs full Xcode:** macOS can have a small "Command Line Tools"
  bundle (compilers only) *or* the full **Xcode.app**. Building real apps needs full
  Xcode. We pointed the tools at it with
  `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`.

## SDK and platform
- An **SDK** (Software Development Kit) is the set of Apple frameworks + headers you
  build against, e.g. "macOS 26.5 SDK", "iOS 26.5 SDK".
- A **platform** is the support files needed to build/run for a system. The iOS
  platform (including the **Simulator runtime** — a whole iOS that boots on your Mac)
  is a large separate download. macOS support comes with Xcode; iOS we downloaded.

## Project, target, scheme
- **Project** (`Notes.xcodeproj`): the container. It lists targets and settings.
- **Target**: one thing that gets built. We have three:
  - `NotesMac` → the macOS app
  - `NotesiOS` → the iOS app
  - `NotesKit` → the shared library both apps use
- **Scheme**: a saved "what to build and how to run it" recipe. Building
  `-scheme NotesMac` builds the Mac app (and `NotesKit`, since it depends on it).
- **Bundle identifier** (e.g. `com.kevz.notes.mac`): the app's unique ID on Apple
  systems.

## Swift Package (SwiftPM)
A **package** is a reusable chunk of Swift code with its own `Package.swift` manifest.
Ours is `NotesKit/`. Both apps depend on it, so shared code is written once
(see ADR 0005). You can build/test a package alone with `swift build` / `swift test` —
much faster than building a whole app.

## Why we generate the project with XcodeGen
The raw project file (`project.pbxproj`) is huge and unfriendly to edit. We instead
write a small `project.yml` and run `xcodegen generate` to produce `Notes.xcodeproj`.
So: **edit `project.yml`, then re-run `xcodegen generate`** — don't hand-edit the
`.xcodeproj`. (ADR 0006.)

## The typical loop
```bash
xcodegen generate                     # only after changing project.yml
xcodebuild -scheme NotesMac build     # compile
open .../Notes.app                    # run (macOS)
```

## Where to look next
`learn/01-swift-swiftui-basics.md` — the language and UI framework.
