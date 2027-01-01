# ATHOS

SwiftUI interface preview for iOS 26+. The Inject control initializes local preferences and queries iOS icon support. Only the ATHOS app icon can be changed and restored on supported devices. This build cannot apply or undo SpringBoard or third-party changes.

## Source and compatibility

Based on [34306’s JINSB](https://github.com/34306/jinsb/tree/388ee8c595b944d7ebfc4193faa67a1845eb02a7). The settings catalog records Prefs.m keys, defaults, ranges and choices. Cylinder names reference Cylinder and Cylinder Reborn contributors. File-backed selections use text names in this preview. Values use pref.<group>.<key> in ATHOS defaults. Separate app containers prevent automatic migration from JINSB. Reset removes only the selected group's saved preferences.

All 11 built-in groups require unsupported access for activation. Status and Home Screen modifications target SpringBoard. Fonts, themes, keyboard changes, clipboard hooks and button interception also extend beyond the app sandbox. Source scripts, third-party app hooks, persistence, reinjection and respring restoration are excluded. No privileged runtime or simulated system changes are included.

Upstream identifies GPLv3 for terminus, AGPLv3 for ios-cylinder and separate licenses for third-party components. No project-wide license grant was found. This preview uses independently written SwiftUI and the existing MIT ATHOS icon backend and assets. The ATHOS license does not cover upstream works.

## Build

Run `brew install xcodegen` and `xcodegen generate`, then open ATHOS.xcodeproj in Xcode 26 or newer. Select your development team for device testing. Actions builds an unsigned IPA on each push and publishes it as a prerelease. Device signing is required.

## Store

Sources controls visibility of the bundled JINSB catalog. Search Store by name, category or description. Get saves a local settings definition and Open edits its values. Previously edited groups appear automatically in Tweaks. Swipe to remove a group while retaining its values for later. Dock5 has no local options. Get does not install executable tweaks or change iOS.
