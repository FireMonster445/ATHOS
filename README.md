# ATHOS

Preview of the JINSB tweak set in ATHOS: **0.3.0** bundles the JINSB engine that injects tweaks into SpringBoard at run time (the same kernel read/write bootstrap, call pumps, runtime and tweaks as [34306/jinsb](https://github.com/34306/jinsb) at 7da18b5). See [progress](PROGRESS.md) before relying on a build.

ATHOS keeps its own package manager and app presets. Inject prepares local storage and checks the bundled catalog and installed packages. Open Installed → SpringBoard tweaks to reach the JINSB Log (Inject, Respring), Tweaks (the same compiled tweaks and settings as JINSB), Apps and Sources screens. SpringBoard injection targets iOS 27.0–27.2.1 and must be installed with a signing tool that keeps arm64e. Bundled engine licences: terminus GPL-3.0, ios-cylinder AGPL-3.0, Cylinder scripts MIT, Lua MIT, and the tweak sources as listed in [the JINSB review](docs/Compatibility.md); their licence texts are under `App/Jinsb`.

## Test on your iPhone

From Featured, install Monogram and confirm the queue. Open Installed → Monogram, choose Chalk or Orbit and check the icon on the Home Screen. Return and restore the default. If iOS does not advertise alternate icons, ATHOS disables the controls.

In Shortcuts add Open ATHOS Tab and select a tab. Optionally assign that shortcut under Settings → Action Button. Remove the assignment there to undo it. This action opens ATHOS and does not intercept button presses.

## Try a preset

Open ATHOS.xcodeproj with Xcode 26, choose ATHOS and an iPhone 17 simulator. Tap Inject on first launch. Choose Reading Room in Featured, tap Install, review the queue and confirm. In Installed, open Reading Room and enable it. Adjust the title scale, then restore the previous value. Swipe on a source to refresh or remove it. Pull down to refresh all.

## Builds

Run `swift test` at the repository root for the portable engine. The GitHub Actions ATHOS workflow runs on branch pushes and manual dispatch. The repository must allow Actions and release creation. The macOS job selects Xcode 26, runs Swift tests and a simulator smoke test, then builds an unsigned archive. Download diagnostics for logs and distribution for the IPA and digest. Verify with `shasum -a 256 -c SHA256SUMS`. Only the dependent release job can publish. Stable releases are separate.

**Unsigned IPAs cannot be installed directly.** To deploy on hardware, configure a unique bundle ID, Apple development team, signing identity and matching provisioning profile in Xcode. The current workflow has no signed export path. Keep future CI signing material in GitHub Secrets.

[Architecture](docs/Architecture.md) · [Package format](docs/Packages.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md)
