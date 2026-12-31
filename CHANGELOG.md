# 0.3.0 · SpringBoard tweaks
- Bundles the JINSB engine (34306/jinsb 7da18b5) and the same SpringBoard tweaks: 2nd, NetHUD, MilkyWay, Atria, Dock5, DuoMirror, Cylinder, RealActionButton, ClipLog, Themes, Fonts, KeyboardStyle, plus ClearDock, LabelFade, NoPageDots and the four app tweaks from the built-in source.
- Installed → SpringBoard tweaks opens the JINSB Log (Inject, Respring, Clean up), Tweaks (switches and settings), Apps and Sources screens.
- Device build uses arm64e; SpringBoard injection targets iOS 27.0–27.2.1. Bundled GPL-3.0/AGPL-3.0/MIT component licences and texts are recorded in the docs and under App/Jinsb.

# 0.2.0 · System integration
- Monogram offers Chalk and Orbit for the ATHOS Home Screen icon through UIKit. Restore the default before removal.
- Open ATHOS Tab exposes navigation to Shortcuts. Action Button assignment is manual.
- Setup inspects icon support. Catalog labels distinguish app-only presets from unsupported JINSB references.
- No physical-device verification, SpringBoard injection or third-party app icon changes.

# 0.1.0 development
- Introduced an app-local preset catalog and setup console.
- Added dependency checks, configuration history and restoration consent.
- Added HTTPS JSON indexes and read-only plain Debian metadata.
