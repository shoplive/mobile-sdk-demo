# ShopLive onboarding demo app (Flutter)

The Flutter version of the onboarding demo: **the 9 missions of the integration guide's mission map, in the guide's
order and under its titles**, built on the ShopLive Flutter SDK **3.0.5** (`shoplive_player` / `shoplive_streamer` from pub.dev,
built on Android SDK 3.0.8 and iOS SDK 3.0.6). Native versions: [Android](../Android/README.md), [iOS](../iOS/README.md).

Tap a card and the real SDK feature runs. The card names the file under `lib/shoplive_integration/` that did it — copy
that code into your app.

- Integration guide: https://sdk.shoplive.cloud
- Flutter SDK release: https://github.com/shoplive/shoplive-sdk-flutter/releases/tag/3.0.5
- Card number = the **Mission number** in the guide

---

## 1. Run it

| | Minimum (SDK 3.0.5) | This demo |
|---|---|---|
| Flutter / Dart | 3.22 / 3.4 | 3.29.3 to 3.47 / 3.7.2+ |
| Android | minSdk 23 · compileSdk 36 · AGP 8.7 · Gradle 8.9 · JDK 17 | minSdk 24 · AGP 8.11.1 · Gradle 8.14.3 · Kotlin 2.2.20 · JDK 17 or 21 |
| iOS | 15.0 | 15.0 |

The demo's own `pubspec.yaml` asks for Dart ^3.7.2 (Flutter 3.29); the SDK itself works from Flutter 3.22.
AGP 8.11.1 and Gradle 8.14.3 are the minimum for Flutter 3.47, and Kotlin 2.2.20 is for `mobile_scanner` 7.4.2
(QR input), not for the Shoplive SDK.

The Android build needs JDK 17 or 21. If your Android Studio bundles a newer one, point Flutter at yours first:
`flutter config --jdk-dir=<path to JDK 17>`.

```bash
cd Flutter
flutter pub get
flutter run
```

Then enter the access key and campaign key of your ShopLive account on the start screen ("Use my own account"). To use
tour mode, pass them when you run the app, or fill in
[`lib/demo/data/demo_defaults.dart`](lib/demo/data/demo_defaults.dart):

```bash
flutter run --dart-define=SHOPLIVE_DEMO_ACCESS_KEY=... --dart-define=SHOPLIVE_DEMO_CAMPAIGN_KEY=...
```

Going live (Mission 9) is available after your ShopLive account is issued. The card shows a notice until you enter that
account's keys and stream token on the start screen.

What the SDK needs from your Android and iOS projects (already set in this demo):

| Where | What | Why |
|---|---|---|
| `android/app/build.gradle.kts` | `compileSdk = 36`, `minSdk = 24`, Java 17 | Media3 1.10 needs 36; WebRTC needs ≥ 23 |
| `android/app/src/main/AndroidManifest.xml` | `supportsPictureInPicture="true"` on `MainActivity` | without it OS PIP reports `PIP_ACTIVITY_NOT_DECLARED` |
| `MainActivity.kt` | `FlutterFragmentActivity` | the SDK registers its OS-PIP listener only on a `ComponentActivity` |
| `AndroidManifest.xml` | `CAMERA`, `RECORD_AUDIO` | Mission 9 studio |
| `ios/Podfile` | `platform :ios, '15.0'` | `pod install` fails below 15 |
| `ios/Runner/Info.plist` | `NSCameraUsageDescription`, `NSMicrophoneUsageDescription` | iOS kills the app when the studio asks for the camera without them |
| both | URL scheme `shoplivedemoflutter://live` | Mission 4 deep link |

The Android Maven repository (`https://sdk.shoplive.cloud/maven-repo`, `exclusiveContent` for `cloud.shoplive`) is
added **by the Shoplive plugins themselves** — you do not declare it in your project. On iOS, `pod install` downloads and
checksum-verifies the SDK XCFrameworks; run it with a UTF-8 locale (`LANG=en_US.UTF-8`) if you run it by hand.

### QR code input

"Use my own account" → **Scan a QR code** fills the form from a credentials QR code.
The QR holds a URL; only its query is read:

```
https://<any host>/<any path>?ak=<accessKey>&ck=<campaignKey>&title=<label>&st=<streamToken>&userjwt=<JWT>
```

| Key | Fills |
|---|---|
| `ak` + `ck` | accessKey + campaignKey (only as a pair) |
| `title` | the confirmation message only |
| `userjwt` | User JWT (Mission 5) |
| `st` | Stream token (Mission 9) |

Nothing is saved or initialized until you tap "Validate and start". Parser:
[`lib/demo/data/qr_credentials.dart`](lib/demo/data/qr_credentials.dart), tests: `test/qr_credentials_test.dart`.
QR input is a convenience of this demo, not part of the SDK integration, so it lives in `lib/demo/`.

---

## 2. What to copy

```
lib/
├── shoplive_integration/   ★ COPY THIS — SDK calls only. Imports: dart, flutter, shoplive_*, crypto
├── demo/                     the demo app around it: screens, developer sheet, options state, strings, progress
└── main.dart                 initialize before runApp, install the log sink
test/integration_boundary_test.dart   fails if shoplive_integration/ imports anything else
```

A test checks that the folder stays self-contained, so it compiles in your project as it is:

```bash
flutter test
```

| # | Mission | File (`lib/shoplive_integration/`) | The card is marked confirmed on |
|---|---|---|---|
| 1 | Launch the Player Directly | `shoplive_player_launcher.dart` | `playback(started)` |
| 2 | Preview | `shoplive_preview.dart` | `playback(started)` of the preview |
| 3 | Keep Watching in PIP | `shoplive_pip_presets.dart` | `stateChanged(inAppPip)` — not the preview's own small window |
| 4 | Launch via Deep Link | `shoplive_deep_link_router.dart` | `playback(started)` after a link |
| 5 | Connect User Information | `shoplive_user_setup.dart` | `playback(started)` |
| 6 | Events · Products · Coupons | `shoplive_player_event_logger.dart` | a navigation / coupon / custom request |
| 7 | Add Inline Previews to a List Screen | `shoplive_feed_preview.dart` | `playback(started)` |
| 8 | UI Customization & Placement | `shoplive_player_presets.dart` | `playback(started)` |
| 9 | Broadcasting | `shoplive_studio_launcher.dart` | `StreamerEvent.stateChanged(live)` |

Missions 1, 2, 4, 5, 7 and 8 need a campaign with a playable stream to reach `playback(started)`.

Shared helpers: `shoplive_log.dart` (the one log sink), `shoplive_event_labels.dart` (error grouping),
`shoplive_player_session.dart` (runtime commands), `shoplive_initializer.dart`.

### Mission 2 — Preview

A muted small window over the app's own product page ([`preview_product_screen.dart`](lib/demo/screens/preview_product_screen.dart))
that invites a viewer who has not started watching. It is one plugin call, `ShoplivePlayer.instance.startPreview(key)`
(3.0.4+, SDK preview presets only); tapping the window grows it to full screen with sound, which the SDK does. Your page
decides when to call it. The rules this demo uses ([`shoplive_preview.dart`](lib/shoplive_integration/shoplive_preview.dart)):

| Situation | What the page does |
|---|---|
| The page becomes visible (first frame, back from another route, app resumed) | start a preview — unless this page's preview is still up |
| Another session is up (a PIP the viewer is watching) | first visit (the card tap): close it, then start — `startPreview` alone does nothing while a viewing session shows. Later visits: leave it alone, log only |
| The viewer closed the preview on this page (`closeReason: userAction`) | do not show it again on this page; opening the card again makes a new page |
| It closed for another reason (`appRequest`, `accessKeyChanged`, none) | show it again |
| The viewer leaves the page, window still small | `close()` it (reported as `appRequest`) |
| The viewer leaves after expanding it | leave it — it is a viewing session now |
| The campaign is not live | the guide recommends closing it; the options tab makes that a switch, `closePreviewWhenNotLive`, **off by default** so upcoming and VOD campaigns can still be tried. An expanded preview is never closed |

Its small window does not mark Mission 3 as confirmed.

---

## 3. Where Flutter differs from the native SDKs

Read these if you also use the native SDKs, or are moving native code to Flutter.

| Topic | Native SDK | Flutter SDK 3.0.5 | What the demo does |
|---|---|---|---|
| **Embedding (Mission 7)** | `ShoplivePlayerView` inside your layout | the player is always a native screen over Flutter, not a widget in your layout | Starts the player directly in in-app PIP (`presentationStyle: pip`, `type: preview`, muted) floating over the feed; full screen is `exitPictureInPicture()` |
| **Preview (Mission 2)** | two presets passed as a pair (`ShoplivePlayerConfiguration.preview` + `ShoplivePlayOptions.preview`) | one call, `startPreview(key)`, which uses the SDK presets only; does nothing while a viewing session shows | closes the other session first on the card tap, then calls `startPreview` |
| **Configuration** | a new immutable object per `start` | **merged** onto the current settings; null fields keep the last value | the options tab sends every field on every start |
| **Delegate** | one delegate object | four streams on `ShoplivePlayer.instance`: `events`, `navigationRequests`, `couponRequests`, `customWebActionRequests` | one logger subscribes once in `main()` and is never cancelled |
| **Coupon with no listener** | popup waits | answered at once with `success: false` | the listener is always attached |
| **Unanswered request** | popup stays | fallback `success: false` after the timeout (10 s, `setRequestTimeout` 1–120 s) | `respond` result is logged; `false` means "too late" |
| **Errors** | callbacks / logs | every call is a `Future` that throws `PlatformException(INVALID_ARGUMENT / NO_HOST_SCREEN / NOT_RUNNING / SDK_ERROR)` | wrapped and logged in `shoplive_player_session.dart` |
| **Context** | Android needs an `Activity` | nothing to pass; fails with `NO_HOST_SCREEN` before the first frame | deep-link playback waits for a post-frame callback |
| **Android-only options** | top-level fields | under `configuration.android` (ignored on iOS) | grouped as "android" in the options tab |
| **PIP padding** | dp / pt | **pixels** | labelled `(px)` |
| **Native-only options** | loading animation, chat fonts, iOS `allowScreenCapture` | the SDK defaults apply | no control in the options tab |

Full list: the [shoplive_player README](https://pub.dev/packages/shoplive_player), "iOS differences".

---

## 4. Good to know

- **Campaign with no live stream.** The SDK retries about every 5 seconds and reports each attempt: `playback(failed)` on
  both platforms, and on iOS also `error(recoverable: false)` while the session stays open. On iOS the `code` of
  `playback(failed)` can be `null`. Tell the viewer once per session, as `shoplive_player_event_logger.dart` does.
- **Android: Back out of your app while the player is in PIP.** The player runs in its own task and outlives your
  Activity. Call `ShoplivePlayer.instance.close()` before your app finishes its Activity if it should end with the app.
- **`MaterialApp(initialRoute: '/start')`** also stacks `'/'` under the start screen, so Back lands there. To build
  exactly one initial route, use `onGenerateInitialRoutes`, as [`lib/demo/app.dart`](lib/demo/app.dart) does.
- Something not working? See [Troubleshooting](../docs/troubleshooting.md).
