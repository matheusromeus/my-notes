# ADR 0007 — Local/personal run: ad-hoc signing, no sandbox (for now)

**Status:** Accepted · 2026-06-21

## Context
Apple apps are normally **code-signed** with a certificate tied to an Apple Developer
account, and macOS apps usually run in a **sandbox** (a locked box that limits which
files they can touch). At build time this machine had **no signing identity** (no Apple
ID added to Xcode). The user wants the app running on their own machine, not on the App
Store.

## Decision
For this personal build:
- **macOS:** ad-hoc sign (`CODE_SIGN_IDENTITY = "-"`), signing not required, and
  **App Sandbox disabled** so the app can read the iCloud Drive / Documents folder
  directly without entitlements.
- **iOS simulator:** needs no signing at all.
- **Physical iPhone:** deferred — needs an Apple ID added in Xcode (a free personal
  team), which is a one-time GUI step.

## Why
- It runs *now*, with zero developer-account setup — exactly what "personal/local only"
  needs.
- Disabling the sandbox is the simplest way to let a personal app reach a normal folder
  in your home directory. (A sandboxed app would need a security-scoped bookmark or an
  iCloud container + entitlement.)

## Consequences
- ➕ Immediate local run; no accounts, no provisioning profiles.
- ➖ Not App-Store-shippable as-is. For the App Store we'd re-enable the sandbox, add
  the iCloud entitlement, and sign with a real team. None of that is needed for personal
  use.
- ➖ Running on a real iPhone still requires the one-time Apple ID step
  (see `learn/05-signing-and-running.md`).
- 🔒 Security note: an unsandboxed app has normal user file access. Fine for an app you
  built yourself for yourself; reconsider before distributing it.
