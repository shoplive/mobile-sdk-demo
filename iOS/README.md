# ShopLive SDK v3 — iOS onboarding demo app

A UIKit demo app for integrating the ShopLive SDK: **follow the missions, then copy the code in `ShopliveIntegration/` straight into
your own app**.

- Integration guide: <https://sdk.shoplive.cloud> (mission numbers 1–8 match the card numbers in this app)

---

## 1. Running it

```bash
open ShopliveOnboardingDemo.xcodeproj
```

**Xcode is the only thing you need.** The SDK arrives through Xcode's built-in Swift Package Manager on the first build, so
network access is needed once.

It runs on both the simulator and a device. To run missions 1–7, enter the access key and campaign key of your ShopLive
account on the start screen ("Use my own account").
Mission 8 (broadcasting) needs a stream token, and the demo ships without one. Tapping it shows a notice: going live is
available **after your ShopLive account is issued**. Enter that account's keys and stream token on the start screen (the token
is stored in the Keychain only).

To change the SDK version, edit it in Xcode → Package Dependencies.

---

## 2. Code structure — what to copy

| Directory | What it is |
|---|---|
| **`ShopliveIntegration/`** | ★ **Copy this.** SDK calls only, with **no** dependency on the rest of the demo — copy the whole folder and it compiles. |
| `ShopliveOnboardingDemo/Screens/` · `Support/` · `App/` | The demo app around it (mission list, log sheet, options, theme, localization). You do not need these. |

To use it in your own app:

1. Add the Swift package and link `ShoplivePlayerSDK` and `ShopliveStreamerSDK` ([Frameworks](#3-frameworks)).
2. Copy `ShopliveIntegration/` into your project.
3. Call `ShopliveBootstrap.initialize(accessKey:)` once at app startup.
4. If you broadcast, add the camera and microphone usage descriptions to your Info.plist ([Requirements](#11-requirements)).
5. If you open the player from links, register your URL scheme and call `DeepLinkRouter` from your `SceneDelegate`, as
   `App/SceneDelegate.swift` does.

### Checking that the folder stays independent

If you adapt `ShopliveIntegration/` inside this project first, these two checks tell you that it can still be copied out.

**① Boundary scanner** — fails if a symbol from the demo app (`EventLog`, `DemoTheme`, `L("…")`, …) shows up in the folder.
```bash
python3 scripts/integration_boundary_scanner.py
```

**② The `IntegrationCopyPasteProof` target** — a framework target whose **only** sources are `ShopliveIntegration/**`, the same
condition as dropping the folder into an empty project.
```bash
xcodebuild -project ShopliveOnboardingDemo.xcodeproj -scheme IntegrationCopyPasteProof \
  -destination 'generic/platform=iOS' build
```

### `ShopliveIntegration/` has three hooks

These are the places to connect after copying it.

| Hook | Default | Purpose |
|---|---|---|
| `shopliveLog(_:_:)` | no-op | Logging. Plug in your own logger, or delete the call sites. |
| `DeepLinkRouter.configurationProvider` | `.init()` | Which configuration deep-link playback should use |
| `DeepLinkRouter.delegateProvider` | `nil` | Which delegate receives deep-link playback events |

The demo connects all three in one place, `App/DemoBootstrap.swift` — use it as a worked example.

### Mission ↔ file map

Each card in the app shows the 📄 path of its file.

| Mission | What it covers | File |
|---|---|---|
| — | Initialization (once per app) | `ShopliveIntegration/ShopliveBootstrap.swift` |
| 1 | Present the player | `ShopliveIntegration/PlayerLauncher.swift` |
| 2 | Open from a deep link | `ShopliveIntegration/DeepLinkRouter.swift` + `App/SceneDelegate.swift` |
| 3 | Connect member info | `ShopliveIntegration/UserSetup.swift` |
| 4 | Embed in a screen | `ShopliveIntegration/EmbeddedPlayerView.swift` |
| 5 | Apply PIP | `ShopliveIntegration/PipOptions.swift` |
| 6 | Events · products · coupons | `ShopliveIntegration/DemoPlayerDelegate.swift` |
| 7 | UI customization | `ShopliveIntegration/PlayerConfigurationFactory.swift` |
| 8 | Broadcasting | `ShopliveIntegration/StudioLauncher.swift` |
| Shared | Log hook / enum labels | `ShopliveIntegration/ShopliveLog.swift` · `ShopliveLabels.swift` |

---

## 3. Frameworks

The SDK comes in through Xcode's built-in Swift Package Manager. Add this package to your app and link two libraries:

```
https://github.com/shoplive/shoplive-sdk-ios     Exact 3.0.6

  ShoplivePlayerSDK
  ShopliveStreamerSDK
```

**You declare only two** — the other three come with them.

| xcframework | What it is | Declared directly |
|---|---|---|
| `ShoplivePlayerSDK` | Watching — HLS/WebRTC engines built in · automatic failover · PIP · overlay | ✅ |
| `ShopliveStreamerSDK` | Broadcasting — the entire studio UI (WebRTC · RTMP) | ✅ |
| `ShopliveCore` | Shared — auth · configuration · user · errors | automatic |
| `ShopLiveWebRTCHelperSDK` | Used by Player/Streamer | automatic |
| `WebRTC` | `rtc-ios` 1.0.26 binary (~34MB dynamic framework) | automatic |

Slices in each: `ios-arm64` (device) + `ios-arm64_x86_64-simulator`. Built with `BUILD_LIBRARY_FOR_DISTRIBUTION=YES`,
so they carry `.swiftinterface`.

You do not need to `import ShopliveCore` either. The Player and Streamer modules re-export it via
`@_exported import ShopliveCore`, so `import ShoplivePlayerSDK` alone puts `Shoplive.*` in scope.

Xcode embeds the five xcframeworks into the app bundle automatically — there is no separate Embed step.

---

## 4. Credentials

`DemoDefaults` in `Support/DemoCredentials.swift` is empty. Fill it in to use "take a tour", or enter your keys on the start screen.

```swift
enum DemoDefaults {
    static let accessKey = "<your accessKey>"
    static let campaignKey = "<your campaignKey>"
}
```

- To use your own account, enter it on the start screen, or replace these two values. If they are empty, the app asks for input on the start screen.
- **There is no stream token here.** A stream token grants **permission to start a broadcast** to anyone who can read it. Enter
  the one issued with your ShopLive account on the start screen, and keep it out of source in your own app too.
- What the user types stays on the device (accessKey/campaignKey → `UserDefaults`, stream token and User JWT → Keychain). Nothing is sent to a server.
- **QR input**: "Use my own account" → "Scan a QR code" fills the form from a credentials QR (`ak`·`ck`·`title`·`userjwt`·`st`). Format and rules: [Demo App Tour § QR code input](../docs/02-demo-app-tour.md#qr-code-input). Code: `Support/QrCredentials.swift`, `Screens/QRScanViewController.swift`.
- **Mission 3 token method** uses the **User JWT** field.
- Logs and on-screen display keep only the first 8 characters and mask the rest (`DemoCredentials.masked(_:)`).

---

## 5. Localization (en default / ko / ja)

- Strings: `ShopliveOnboardingDemo/Resources/{en,ko,ja}.lproj/Localizable.strings`
- Lookup: `L("key")` / `L("key", args...)` in `Support/DemoStrings.swift`
- **The language is an app setting, English by default — it does not follow the device** (same as Android and Flutter).
  Switch it with the `English / 한국어 / 日本語` control at the top of the start screen; the choice is stored in
  `UserDefaults` (`demo.language`), and `L()` reads the matching `<lang>.lproj` bundle. The start screen rebuilds at once,
  keeping what was typed; other screens pick it up when they are next built.
- **EventLog messages are not localized** — they are a record of SDK calls and events for developers, so they show the API names verbatim.

`en.lproj` is the base language, and the other two are its translations — when you add a new string, add it to all three files.

---

## 6. SDK behavior worth knowing

For symptoms and fixes, see [Troubleshooting](../docs/troubleshooting.md).

### Presets by usage — full screen = `.default`, embedded = `.preview`

`ShoplivePlayerConfiguration` provides two named presets. The demo wraps them as `PlayerConfigurationFactory.fullScreenLive()` /
`.embeddedPreview()`.

| | `.default` (full screen) | `.preview` (embedded) |
|---|---|---|
| Values | Same as `.init()` — everything on | Only the ones below differ |
| `pip.isInAppPipEnabled` / `isOSPipEnabled` | default (on) | **false / false** |
| `overlay.ui` | `.builtIn` (default) | **`.hidden`** |
| `sound.muteOnStart` | false | **true** |

### Detecting that playback has begun

Use **`playback(started / rendering)`** to detect that playback has begun. See `DemoPlayerDelegate` for an example.

### When a campaign has no stream

`error(code: .unexpectedError, isRecoverable: false)` repeats while the SDK keeps retrying, so show the reason once per session
rather than on every event. The demo keeps the player open and lets the user leave with `‹ List`.

### Always give the user a way out
The SDK's close button is part of the overlay, so it is only available once the overlay has loaded. When there is no stream to
play, a control of your own lets the user leave at any time.
The demo uses a **host that holds the SDK player as a child VC** (`PlayerHostViewController` in
`Screens/PlayerHostOverlay.swift`) and puts `‹ List` / `⌗ Developer` on top of it as sibling views.
The host view's subviews are ordered `[player.view, controls]`, so the controls always hit-test first; whatever the SDK
puts up internally lives inside `player.view`.

### In-app PIP — the host has to step aside

On promotion to PIP the render surface moves to a **floating container above the app window**, and nothing is left in the original
full-screen view. Left alone, the whole screen goes black with just the small PIP window on top.

- Present the host as `.overFullScreen` (`.fullScreen` detaches the presenter's view, so hiding the host leaves nothing behind it).
- On `stateChanged(.inAppPIP)`, hide the host → the mission list shows behind the floating PIP.
- `stateChanged(.closed)` means the session ended, **not** that PIP was left. Handle the two separately, or the host flashes black
  when the viewer closes the PIP window.
- As a safety net the demo also polls `isInPictureInPicture` every 0.5s, and stops when the session closes.

`pip.padding = 0` (the default) puts the PIP window flush against the edges, where the home indicator clips it. The demo uses `12`.

### Keep the embedded view video-only

Set `overlayUI = .hidden` right after `play()`. With `.builtIn`, the full-screen overlay is drawn scaled down inside the embed box.

### Resilient enums — `@unknown default` is mandatory
The SDK ships with `BUILD_LIBRARY_FOR_DISTRIBUTION=YES`, so its public enums are **resilient**. When you `switch` over
`ShoplivePlayerEvent`, `ShoplivePlayerRequest`, `ShopliveStreamerEvent`, `ShoplivePlayerState` and others, listing every case is not enough: **without
`@unknown default` you get a warning**, and in Swift 6 language mode an **error**.
Every switch in `ShopliveIntegration/` has one. `ShoplivePlayerRequest` matters most, because it demands a response (`respond`) —
silently ignoring an unknown case can leave the overlay waiting forever.

### From embedded to full screen
On iOS, end the embedded session and present a full-screen VC for the same campaign, as mission 4 does
(`EmbeddedPlayerView.expandToFullScreen(from:)`). The stream is resolved again, so expect one more short load.

---

## 7. Public type names

The SDK's main public types carry the `Shoplive` prefix.

| Area | Types |
|---|---|
| Player | `ShoplivePlayerConfiguration` · `ShoplivePlayOptions` · `ShoplivePlayerState` · `ShoplivePlayerEvent` · `ShoplivePlayerRequest` |
| Player options | `ShopliveResizeMode` · `ShoplivePipPosition` · `ShopliveOverlayUIMode` · `ShopliveNavigationAction` |
| Campaign and connection | `ShopliveCampaignInfo` · `ShopliveCampaignStatus` · `ShopliveConnectionState` |
| Core | `ShopliveAttribution` · `ShopliveGender` · `ShopliveErrorCode` |
| Broadcasting | `ShopliveBroadcastState` · `ShopliveStreamerEvent` |

The option types nested in `ShoplivePlayerConfiguration` have no prefix: `PipOptions`, `SoundOptions`, `AppearanceOptions`,
`NavigationOptions`, `OverlayOptions`.

The studio screen uses the SDK's own fonts and colors.

---

## 8. API usage notes

| To do this | Write |
|---|---|
| Log out | `Shoplive.logout()` (`setUser` takes a non-optional value) |
| Pass a member tier with `.profile(...)` | `rank: Int?` |
| Create the embedded view | `ShoplivePlayerView(configuration:)`, in code |
| Answer a coupon request | `respond(ShopliveCouponResult(couponId:success:message:status:alertType:))` |
| Read the playback state from `playback(let pb)` | `pb.event` (`PlaybackEventType`) — `PlaybackEvent` is a class |
| Read analytics and campaign data | `ShopliveAnalyticsInfo` / `ShopliveCampaign` |

---

## 9. App composition

| Screen | File |
|---|---|
| **S1** start | `Screens/StartViewController.swift` |
| **S2** mission list | `Screens/MissionListViewController.swift` |
| **S3** playback screen | drawn by the SDK + `Screens/PlayerHostOverlay.swift` (demo controls) · `Screens/FeedDemoViewController.swift` (feed variant) |
| **V1** developer sheet | `Screens/DevSheetViewController.swift` (log / options tabs) |
| **V2** product detail | `Screens/ProductDetailViewController.swift` |

The options tab has a control for every public field of `ShoplivePlayerConfiguration`.

---

## 10. Code signing

Signing settings live in the app target's build settings (Xcode → ShopliveOnboardingDemo target → Build Settings).

```
CODE_SIGN_STYLE    = Automatic
DEVELOPMENT_TEAM   = <team ID>          // needed for device builds only
CODE_SIGN_IDENTITY = Apple Development
// The simulator needs no signing — simulator builds work with no team configured
CODE_SIGNING_ALLOWED[sdk=iphonesimulator*] = NO
```

If `DEVELOPMENT_TEAM` is empty, device-target builds fail with the following (the simulator is unaffected).

```
error: Signing for "ShopliveOnboardingDemo" requires a development team.
```

To run on a device, pick **your own team** in Signing & Capabilities, and replace the bundle ID
(`cloud.shoplive.onboarding.demo`) with one that matches your provisioning.

---

## 11. Requirements

- Xcode 26 or later
- iOS 15.0 or later — WebRTC OS PIP uses iOS 15+ only APIs
- Mission 8 (broadcasting) needs `NSCameraUsageDescription` and `NSMicrophoneUsageDescription` in your Info.plist. The demo's QR scanner
  uses the camera too
- Deep link scheme: `shopliveDemo://live?campaign=<KEY>&ref=<REFERRER>`
