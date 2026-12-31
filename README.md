# ATHOS

An experimental iPhone package manager for supported iOS integrations and app-only appearance presets. SwiftUI, iOS 26 deployment target, MIT. **Pre-alpha.** See [progress](PROGRESS.md) before relying on a build.

Inject prepares local storage and checks the bundled catalog and installed packages. Monogram changes the ATHOS Home Screen icon through UIKit. Reading Room, Air and Contour only affect the manager. The app has no facility to load executable tweaks or change other apps. See [the JINSB review](docs/Compatibility.md).

## Test on your iPhone

From Featured, install Monogram and confirm the queue. Open Installed → Monogram, choose Chalk or Orbit and check the icon on the Home Screen. Return and restore the default. If iOS does not advertise alternate icons, ATHOS disables the controls.

In Shortcuts add Open ATHOS Tab and select a tab. Optionally assign that shortcut under Settings → Action Button. Remove the assignment there to undo it. This action opens ATHOS and does not intercept button presses.

## Try a preset

Open ATHOS.xcodeproj with Xcode 26, choose ATHOS and an iPhone 17 simulator. Tap Inject on first launch. Choose Reading Room in Featured, tap Install, review the queue and confirm. In Installed, open Reading Room and enable it. Adjust the title scale, then restore the previous value. Swipe on a source to refresh or remove it. Pull down to refresh all.

## Builds

Run `swift test` at the repository root for the portable engine. The GitHub Actions ATHOS workflow runs on branch pushes and manual dispatch. The repository must allow Actions and release creation. The macOS job selects Xcode 26, runs Swift tests and a simulator smoke test, then builds an unsigned archive. Download diagnostics for logs and distribution for the IPA and digest. Verify with `shasum -a 256 -c SHA256SUMS`. Only the dependent release job can publish. Stable releases are separate.

**Unsigned IPAs cannot be installed directly.** To deploy on hardware, configure a unique bundle ID, Apple development team, signing identity and matching provisioning profile in Xcode. The current workflow has no signed export path. Keep future CI signing material in GitHub Secrets.

[Architecture](docs/Architecture.md) · [Package format](docs/Packages.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md)
