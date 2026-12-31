# Development status

Pre-alpha. Public repository and remote build pending owner confirmation. Settings links assume FireMonster445/ATHOS.

## Implemented locally

- Native activation, diagnostic export, five navigation stacks, search, source pinning and filtering, preset details, confirmed batch changes, centralized settings and restoration selection.
- Three experimental ATHOS presets and a separate Paper example. All 19 JINSB entries excluded. See the compatibility matrix for licensing and host requirements.
- Xcode project, simulator smoke test and automated unsigned prerelease workflow.

## Evidence

Swift 6.1.2 on Linux passed 9 XCTest cases. Swift frontend syntax parsing, project plist lint, scheme XML parsing, workflow YAML and shell syntax checks passed. CryptoKit digest test is Apple-only. No Apple SDK type check, simulator run, device test, GitHub build, archive or release yet.

## Remaining

- Confirm GitHub owner, publish and review Actions results. Validate signing separately. Test on iPhone 17 / iOS 27.0.1, including glass transition timing, haptics, accessibility, recovery, offline errors and tab state.
- Finish full upstream source and license audit. No verified sandbox-compatible JINSB ports. The target is limited to ATHOS-local presets.
- Improve discovery with sourced popularity data and real release history. Current recommendations use catalog order and release grouping uses a version heuristic. No usage telemetry.
- Add broader Sileo metadata support, version constraints and dependency suggestions, richer configuration schemas, configurable restoration prompts that always require consent, cache controls for persisted indexes, signed export and more UI coverage.
- Validate large catalogs and recovery from corrupt storage. Current initialization reports decode errors and offers retry, with no automatic destructive reset.
