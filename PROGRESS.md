# Development status

Pre-alpha. Published to FireMonster445/ATHOS. See GitHub Actions for current build and simulator results.

## Implemented locally

- Native activation, diagnostic export, five navigation stacks, search, source pinning and filtering, preset details, confirmed batch changes, centralized settings and restoration selection.
- Monogram (UIKit), Open ATHOS Tab (App Intents), three app-only presets and a separate Paper example. All 19 JINSB entries restricted to reference metadata. See the compatibility matrix for licensing and host requirements.
- 0.3.0: JINSB SpringBoard injection engine and tweaks bundled under App/Jinsb, presented from Installed → SpringBoard tweaks (Log, Tweaks, Apps, Sources).
- Xcode project, simulator smoke test and automated unsigned prerelease workflow.

## Evidence

Swift 6.1.2 on Linux passed 11 XCTest cases. Swift frontend syntax parsing, project plist lint, scheme XML parsing, workflow YAML and shell syntax checks passed. CryptoKit digest test is Apple-only. 0.1 passed macOS tests. See the 0.2 workflow for archive icon checks and simulator results. No physical device testing yet.

## Remaining

- Review Actions results. Validate signing separately. Test on iPhone 17 / iOS 27.0.1, including glass transition timing, haptics, accessibility, recovery, offline errors and tab state.
- Finish full upstream source and license audit. No verified sandbox-compatible JINSB ports. The target is limited to ATHOS-local presets.
- Improve discovery with sourced popularity data and real release history. Current recommendations use catalog order and release grouping uses a version heuristic. No usage telemetry.
- Add broader Sileo metadata support, version constraints and dependency suggestions, richer configuration schemas, configurable restoration prompts that always require consent, cache controls for persisted indexes, signed export and more UI coverage.
- Validate large catalogs and recovery from corrupt storage. Current initialization reports decode errors and offers retry, with no automatic destructive reset.
