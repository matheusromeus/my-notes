# 05 — Building, running, and putting it on a real iPhone

## Code signing, in one paragraph
Apple requires apps to be **code-signed** — stamped with a cryptographic identity — so
the system trusts them. For the App Store you use a paid Developer account's
certificate. To just run your own app you need much less, and sometimes nothing:

| Where you run | Signing needed? |
|---|---|
| **macOS, your own Mac** | Ad-hoc (`"-"`) — automatic, no account. ✅ |
| **iOS Simulator** | None. ✅ |
| **Real iPhone** | A free "Personal Team" cert from any Apple ID. One-time setup. |

We chose the no-account path for now (ADR 0007).

## Build & run the macOS app
```bash
cd my-notes
xcodegen generate                                   # if project.yml changed
xcodebuild -project Notes.xcodeproj -scheme NotesMac \
  -configuration Debug -derivedDataPath build/dd build
open build/dd/Build/Products/Debug/Notes.app
```
The app reads/writes notes in `~/Library/Mobile Documents/com~apple~CloudDocs/Notes`
(iCloud Drive). Add `.md` files there and they appear in the app.

## Build & run the iOS app (Simulator)
Needs the iOS **Simulator runtime** installed once:
```bash
xcodebuild -downloadPlatform iOS        # large, one-time download
xcrun simctl list runtimes              # confirm an iOS runtime is listed
```
Then:
```bash
xcrun simctl boot "iPhone 16"           # or any installed device name
open -a Simulator
xcodebuild -project Notes.xcodeproj -scheme NotesiOS \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -derivedDataPath build/dd build
xcrun simctl install booted build/dd/Build/Products/Debug-iphonesimulator/Notes.app
xcrun simctl launch booted com.kevz.notes.ios
```

## Putting it on your actual iPhone (later, optional)
This is the one step that needs a GUI and your Apple ID:
1. Open `Notes.xcodeproj` in Xcode.
2. Xcode menu → **Settings → Accounts → +** → sign in with your Apple ID (free).
3. Select the **NotesiOS** target → **Signing & Capabilities** → check **Automatically
   manage signing** → pick your name as the **Team**. Xcode creates a free
   "Personal Team" certificate.
4. Plug in the iPhone, pick it as the run destination, press **Run**.
5. On the phone: **Settings → General → VPN & Device Management** → trust your developer
   certificate.

Notes: free personal-team apps expire after 7 days (just re-run from Xcode to renew),
and you can have a limited number installed at once. A paid Developer account removes
those limits — only needed if you later distribute the app.

## Regenerating after changes
- Changed Swift code → just rebuild.
- Changed `project.yml` (targets/settings) → `xcodegen generate`, then rebuild.
- Don't edit `Notes.xcodeproj` by hand; it's regenerated (ADR 0006).
