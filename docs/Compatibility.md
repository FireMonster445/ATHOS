# Port review

> 0.3.0 update: ATHOS now bundles the JINSB engine (terminus, runtime, AppEngine, host hooks and the precompiled tweaks) and the same tweaks as 34306/jinsb at 7da18b5. The table below records the original source review and why the earlier sandbox-only ATHOS could not port them; the rows marked "unavailable" are now available through Installed → SpringBoard tweaks. Notification and SpringBoard behaviour still needs physical-device verification on iOS 27.0–27.2.1. The engine carries its own licences (terminus GPL-3.0, ios-cylinder AGPL-3.0, scripts and Lua MIT, tweak sources as noted) and its licence texts are under `App/Jinsb`.

[34306/jinsb at 7da18b5](https://github.com/34306/jinsb/tree/7da18b57674285bae8eab8b77dc8bf51237888ea). Source inventory and targeted review, not a line-by-line audit or a device test. Upstream claims iOS 27.0–27.2.1 with particular betas and arm64e signing. None of that establishes ATHOS compatibility.

Every row is **incompatible with public sandbox APIs**, untested on hardware including iPhone 17 / 27.0.1. Device scope follows upstream where specified, otherwise unspecified. U means permission for reuse unconfirmed. No code, scripts, artwork or packages imported. SB means SpringBoard. Each row describes the required host and why porting would need a public system extension point. App-local substitutes would change scope.

|Original component|Effect|Host / dependency|License|Missing capability|
|---|---|---|---|---|
| Tweaks/NetHUD | upload and download speed in the status bar | SB | U | status bar overlay |
| Tweaks/2nd | date under the status bar clock | SB | U | system clock layout |
| Tweaks/MilkyWay | apps in floating windows, opened by a long press in the app switcher | SB | U | switcher window management |
| Tweaks/Atria | home screen layout; off by default | SB | GPL-3.0 source | icon grid layout |
| Tweaks/Dock5 | five icons in the dock; iPhone Duo only | SB | U | dock capacity |
| Tweaks/DuoMirror | for the left hand: dock on the left edge, and Reachability; iPhone Duo only | SB | U | system reachability layout |
| Tweaks/Cylinder | page effects on the home screen | SB | AGPL-3.0 + MIT | home page transforms |
| Tweaks/RealActionButton | one press and two presses of the Action button do what you choose; holding it stays as set in iOS | SB | U | system press handling |
| Tweaks/ClipLog | history of copied text and images, opened with a swipe up on the keyboard | System keyboard | U | global clipboard history |
| Tweaks/Themes | icon themes in the SnowBoard / Anemone format, from the Files app: jinsb/Themes | SB | U | system icon replacement |
| Tweaks/Fonts | another font for SpringBoard: one that iOS has, or your own from the Files app: jinsb/Fonts | SB | U | system font replacement |
| Tweaks/KeyboardStyle | black keyboard, or a picture or colour behind the keys, in all apps; pictures from the Files app: jinsb/Keyboard | System keyboard | U | cross-app key styling |
| default_source.json / ClearDock | removes the glass behind the floating dock (iPhone Duo, iPad) | SB | U | dock background control |
| default_source.json / LabelFade | fades or hides the names under the icons | SB | U | icon label opacity |
| default_source.json / NoPageDots | hides the page dots | SB | U | page indicator control |
| default_source.json / Facebook Plus Lite | no ads in posts and Reels, stories seen anonymously, tabs hidden | Facebook | U | third-party app behavior changes |
| default_source.json / YouTube Lite | no ads, playback in the background | YouTube | U | third-party app behavior changes |
| default_source.json / X Lite | no promoted posts | X | U | third-party app behavior changes |
| default_source.json / TikTok Lite | no ads in For You | TikTok | U | third-party app behavior changes |

## Architecture decisions

* ViewController.m coordinates a busy guard, persistent unsettled-run marker, logs, launch recovery and respring. Shortcuts.swift wraps background initialization. The privileged terminus (GPL-3.0 with separately licensed components), runtime, AppEngine and host-specific hooks cannot be part of ATHOS. No background activation.
* Prefs.m defines per-tweak schemas, defaults, notifications and a backup that fills missing preferences. Adopt the schema concept with a single atomic app-local snapshot and explicit recovery consent.
* Sources.m manages index caching, URL fetching, identifiers, hashing and installed files. Its script-bearing format is unsuitable. Retain the distinction between cached metadata and installed state. Use data-only packages.
* [ios-cylinder](https://github.com/vishalvinjapuri/ios-cylinder) includes Lua and MIT scripts. [Cylinder Reborn](https://github.com/ryannair05/Cylinder-Reborn) is MIT. Neither supplies public access to Home Screen scrolling. Atria's bundled upstream README describes iOS 13–16. Its layout editor requires system icon controls. No candidate qualifies for direct reuse.

## ATHOS 0.2 integration review

The upstream delta since 31eaece affected the project and Inject.m. The customization inventory is unchanged. The table above refers to the originals. All 19 are available as read-only references via Show incompatible. The internal 0.0.0 sentinel carries no upstream version claim. The UI shows the reviewed revision.

- Themes/Tweak.x overlays icons in SpringBoard. UIKit alternate icons only change the calling app’s bundled artwork. Monogram is an independent ATHOS package. It does not import themes. Home Screen visibility needs physical verification.
- RealActionButton/Tweak.x changes single and double presses. Shortcuts.swift exposes an intent coupled to privileged initialization. Open ATHOS Tab uses App Intents independently. The user controls assignment and can revoke it in iOS. Neither upstream implementation has been imported.
- Cylinder/Tweak.x delegates to the host-specific driver. Reusable script licenses do not supply a supported Home Screen rendering host. No Cylinder preview or port is installed.
- No independently licensed, directly usable system customization was identified. Unsupported packages cannot be queued or enabled. The scope labels also apply to remote presets regardless of their publisher’s description.
