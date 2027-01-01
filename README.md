# ATHOS

SwiftUI app that injects tweaks into SpringBoard with the same process as [34306's JINSB](https://github.com/34306/jinsb/tree/388ee8c595b944d7ebfc4193faa67a1845eb02a7). The Inject button runs the JINSB engine that is vendored under `App/Engine/jinsb`:

1. `kernel_run` (`Kernel.m`, `terminus/`) opens a kernel read/write session from the Neural Engine hardware-breakpoint primitive. It resolves the KASLR slide and kernel layout, downloads the exact kernelcache of this iOS build (about 25 MB, cached after the first time) and opens read-write sandbox extensions for `/private/var` and `/`.
2. With that session open, `inject_bootstrap` (`Inject.m`) signs pointers with SpringBoard's own key selector, swaps an exception port onto a SpringBoard thread, and uses ~40 replies that each call one function to build two call pumps on SpringBoard's main queue and background queue (`Pump.m`). A second swap installs ATHOS's exception port for `EXC_BAD_ACCESS` on SpringBoard's main thread, the entry point of hooks (`Hook.m`). The kernel session then closes.
3. `rl_start` (`Bridge.m`) starts the hook thread and the compiled tweaks (`TweakRT.m`, `Tweaks/*.s`). Messages, objects and method hooks go through `Bridge.m` and `Hook.m`; settings live in `pref.<tweak>.<key>` of this app's defaults (`Prefs.m`).
4. Script tweaks (`Script.m`) and the built-in tweaks that can stay in SpringBoard run in JavaScriptCore inside SpringBoard through `Resident.m` and `resident.js` (from `stay.json`). `respring.html` resprings.

The SwiftUI layer is ATHOS's own: the start screen, Tweaks, Sources, Store and Settings tabs, the ATHOS icon backend, and the per-tweak switch and preference editors. `App/Engine/AthosEngine.m` is the glue between the two.

## Requirements

- iOS 27.0 to 27.2.1 and the 27.0 beta 3 to 27.2 betas, as upstream JINSB. The kernel structure offsets and KASLR discovery are for that kernel family.
- Install the IPA directly, with a signing tool that keeps the `arm64e` slice. It does not work in LiveContainer. The build is `arm64e` only.
- The first Inject downloads the exact kernelcache of the running iOS build from Apple's servers; later injections use the cached copy.

## Tweaks

The bundled tweaks are the compiled ones from JINSB: 2nd, NetHUD, MilkyWay, Atria, Cylinder, Dock5, DuoMirror, ClipLog, RealActionButton, Themes, Fonts and KeyboardStyle. `2nd`, `NetHUD` and `MilkyWay` are switched on at first; turn the others on in a tweak's settings after getting its group from Store. Settings are stored under the same `pref.<group>.<key>` keys JINSB uses. The Tweaks tab shows the saved groups, Store adds them, Sources toggles the catalog, and Settings holds the ATHOS icon backend and the "Scripts stay without ATHOS" switch (`scriptsResident`).

## Not included from JINSB

- Apps tab: injecting into ordinary apps (`AppInject.m` is left out; the shims in `AthosEngine.m` keep `KeyboardStyle.m` and `Sources.m` linking).
- Keep-running: swiping ATHOS away or respringing ends the tweaks; background restart and app protection are not wired up.
- Sources UI: the default source catalog (`default_source.json`) is bundled and source tweaks can run in SpringBoard, but there is no screen to add sources or install packages; scripts from sources are not started from the UI.

## Source and licence

The engine under `App/Engine/jinsb` is taken unchanged from JINSB at commit `388ee8c595b944d7ebfc4193faa67a1845eb02a7`: upstream identifies GPL-3.0 for terminus, AGPL-3.0 for ios-cylinder, and separate licences for third-party parts (Lua MIT, libgrabkernel2 MIT, partial MIT). The licence texts are kept beside the sources (`terminus/LICENSE-terminus.txt`, `licenses/`, `terminus/third_party/`). ATHOS's own SwiftUI code remains MIT under the repository's `LICENSE`, which does not cover the upstream works.

## Build

Run `brew install xcodegen` and `xcodegen generate`, then open ATHOS.xcodeproj in Xcode 26.5 or newer. Select your development team for device testing. Actions builds an unsigned arm64e IPA on each push and publishes it as a prerelease. Device signing is required; sign with a tool that keeps arm64e.
