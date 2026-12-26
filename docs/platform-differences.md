# Platform Differences (iOS ↔ Android)

[◀ API Reference](api-reference.md) · [Docs home](../README.md) · Next: [Troubleshooting ▶](troubleshooting.md)

> **Guide cross-reference:** [Types & states](https://sdk.shoplive.cloud/#types) · [PlayerConfiguration](https://sdk.shoplive.cloud/#f-playerconfig) · [Troubleshooting & FAQ](https://sdk.shoplive.cloud/#faq)

If you're integrating both platforms, read this page before you design for both — some fields and one player transition are available on one platform only.

For the changes in each version, see the [iOS](https://github.com/shoplive/shoplive-sdk-ios/releases) and
[Android](https://github.com/shoplive/shoplive-sdk-android/releases) release notes.

---

## 1. From embedded to full screen

| | Android | iOS |
|---|---|---|
| Embedded → full screen | `expandToFullScreen()` hands the live session over | Stop the embedded player and present a full-screen one |
| Loading | Continues without a reload | One short reload |

On iOS the demo stops the embedded session and presents a new full-screen player:

```swift
public func expandToFullScreen(from presenter: UIViewController, …) -> ShoplivePlayerViewController? {
    guard let campaignKey else { return nil }
    stop()
    return PlayerLauncher.present(campaignKey: campaignKey, from: presenter, …)
}
```

**Design impact:** if your product treats "tap the inline preview to go full screen" as a core flow, plan for a short loading state on iOS.

Details: [Mission 4](mission-04-embed-in-your-screen.md).

---

## 2. Studio customization

| | Android | iOS |
|---|---|---|
| Appearance options | `ShopliveAppearanceOptions()` — countdown progress, text, cancel button | — |
| Constructor | `start(campaignKey =, appearance =)` | `init(campaignKey:)` only |

Studio appearance options are available on Android only.

Details: [Mission 8](mission-08-go-live.md).

---

## 3. User profile: `custom`

| | Android | iOS |
|---|---|---|
| Your own key-values | `custom: Map<String, String>` | — |
| Tier score | `rank: Int?` | `rank: Int?` |

On iOS, use `rank` for a tier score. If you need other attributes on iOS, put them into a server-signed JWT (the token approach).

Details: [Mission 3](mission-03-user-identity.md).

---

## 4. Field-by-field configuration matrix

Legend: ✅ available · ✗ not available

### `pip`

| Field | iOS | Android |
|---|---|---|
| `isInAppPipEnabled` | ✅ | ✅ |
| `isOSPipEnabled` | ✅ | ✅ (full screen only) |
| `defaultPosition` | ✅ | ✅ |
| `scale` | ✅ | ✅ |
| `padding` | ✅ `UIEdgeInsets` | ✅ `ShopliveInsets` |
| `floatingOffset` | ✅ | ✗ |
| `fixedWidth` | ✅ | ✗ |
| `backPressEntersPip` | ✗ | ✅ (needs `isInAppPipEnabled`; off by default) |
| `aspectRatio` | ✗ | ✅ (default `ShoplivePipRatio.AUTO`, 3.0.7+) |

### `sound`

| Field | iOS | Android |
|---|---|---|
| `muteOnStart` | ✅ | ✅ |
| `mixWithOthers` | ✅ | ✅ |
| `autoResumeOnCallEnded` | ✅ | ✗ |
| `autoResumeOnFocusGained` | ✗ | ✅ |
| `isVolumeKeyEnabled` | ✗ | ✅ |

The last three follow each platform's own audio model: call interruption on iOS, audio focus and volume keys on Android.

### `appearance`

| Field | iOS | Android |
|---|---|---|
| `indicatorColor` | ✅ `UIColor` | ✅ ARGB `Int` |
| `allowScreenCapture` | ✅ | ✅ (`FLAG_SECURE`) |
| `chatInputFont` / `chatInputTypeface` | ✅ | ✅ |
| `chatSendButtonFont` | ✅ | ✗ |
| `resizeMode` | ✅ under `appearance` | ✅ as a runtime property |
| `loadingAnimation` | ✗ | ✅ `@DrawableRes` |
| `isStatusBarVisible` | ✗ | ✅ |

### `navigation`

| Field | iOS | Android |
|---|---|---|
| `actionOnNavigation` | ✅ | ✅ |
| `shareScheme` | ✅ | ✅ |
| `closeWhenAppDestroyed` | ✗ | ✅ |

### Presets / type

| | iOS | Android |
|---|---|---|
| Named presets | `ShoplivePlayerConfiguration.default` / `.preview` | ✗ |
| Type field | ✗ | `type = ShoplivePlayerType.LIVE / PREVIEW` |

On iOS the preset bundles five display-policy values; on Android `type` drives volume-key policy and received stream resolution. **They are not exact equivalents** — if you want identical behavior on both, set the individual fields explicitly rather than assuming the preset and the type match.

### Changing the configuration during playback

| | iOS | Android 3.0.6+ |
|---|---|---|
| `pip`, `sound.mixWithOthers`, `appearance`, `navigation` | From the next playback, with a new configuration | At once |
| `sound.muteOnStart`, `overlay.ui`, `customParameters` | From the next playback, with a new configuration | From the next playback |

---

## 5. Runtime property support

| Property | iOS | Android |
|---|---|---|
| `isMuted` | ✅ | ✅ |
| `resizeMode` | ✅ | ✅ |
| `overlayUI` | ✅ configuration and runtime | Use `overlay.ui` in the configuration; always `HIDDEN` on the embedded view |
| `reload()` · `stop()` · `send()` | ✅ | ✅ |
| `enterPictureInPicture()` / `exit` | ✅ | ✅ |
| `isInPictureInPicture` | ✅ | ✅ |

**On Android, set the overlay mode with `overlay.ui` in the configuration;** it applies from the next playback.

---

## 6. Language & enum exhaustiveness

| | iOS | Android |
|---|---|---|
| Public enums | **Resilient** (library evolution). Add `@unknown default`: without it you get a warning, and an **error** under the Swift 6 language mode | Kotlin `sealed` — `when` is exhaustive at compile time |
| Playback event shape | `PlaybackEvent` is a **class**; state is in `.event` (`PlaybackEventType`), detail in `.datas` | `ShoplivePlaybackEvent` is a sealed hierarchy you destructure directly |
| Delegate methods | `player(_:didReceive:)` / `player(_:didRequest:)` | `onEvent(player, event)` / `onRequest(player, request)` |

For **requests**, log in `@unknown default`, so that you notice a new request type after an SDK upgrade.

---

## 7. Structural / hosting differences

These come from the platforms themselves, but they change how much app code you write.

| | iOS | Android |
|---|---|---|
| Player hosting | A **ViewController** you present — so you can wrap it as a child VC and add sibling controls on top | An **SDK-owned Activity** — it sits in front of your own Compose UI |
| Showing something over the player | Add sibling views to your host VC ([`PlayerHostOverlay.swift`](../iOS/ShopliveOnboardingDemo/Screens/PlayerHostOverlay.swift)) | Use a **`Toast`**. A Compose Snackbar would sit behind the SDK Activity |
| Product detail destination | A modal presented from the host VC | **A separate Activity** — it has to be launched over the SDK Activity |
| Deep-link entry | `SceneDelegate` — **two** methods (`willConnectTo` + `openURLContexts`) | A dedicated `SchemeActivity` that parses and forwards |
| Getting a presenter | Walk the window/VC hierarchy yourself | Track the foreground Activity (`ActivityLifecycleCallbacks`) |
| Embedded in a list | Keep it out of recycling `UICollectionView` cells | `LazyColumn` disposes off-screen items — **use `Column + verticalScroll`** |
| Credential storage in the demo | Keychain (stream token), `UserDefaults` (keys) | `EncryptedSharedPreferences` where available |

Take this into account when you design error messages on Android: the demo shows a short `Toast` for repeated playback failures and writes the details to the log.

---

## 8. Playback and failure signals

| | iOS | Android |
|---|---|---|
| Playback has begun | `playback(started / rendering)` | `playback(started / rendering)` |
| PIP and session-end transitions | `stateChanged` (`.inAppPIP`, `.closed`) | `stateChanged` (`IN_APP_PIP`, `CLOSED`) |
| Stream unavailable | `error` — may repeat while the SDK retries, so show your message once per session | Repeated `playback(failed)` — count them and show your message once per session |
| Switching between HLS and WebRTC | Handled inside the SDK, without an event | Handled inside the SDK, without an event |

The same rule works on both: judge "playback has begun" from `playback(started / rendering)`, and count failures in your
app. Details in [Troubleshooting](troubleshooting.md).

---

## 9. Localization in the demo apps

| | iOS | Android |
|---|---|---|
| Language selection | In-app selector, persisted (English default) | In-app selector, persisted (English default) |
| Mechanism | `L()` looks up the chosen `<lang>.lproj` bundle (`DemoLanguage` in `DemoStrings.swift`); the start screen rebuilds on change | Custom `LocaleSetting` + `attachBaseContext` |
| SDK-drawn screens | Not affected by your app's setting | Not affected by your app's setting |
| Developer log | English only | English only |

---

## 10. Checklist for cross-platform integrations

Decide these once, before you start coding on either platform:

- [ ] **Embedded → full screen**: does your design allow a short loading state on iOS?
- [ ] **Studio branding**: available on Android only.
- [ ] **Extra profile attributes**: use the token approach if you need the same attributes on both; `custom` is Android only.
- [ ] **Playback-started signal**: use `playback(started/rendering)` for both.
- [ ] **Failure detection**: count repeated failures in your app on both, in addition to handling `error`.
- [ ] **Over-player UI**: on Android, use a `Toast` for messages during full-screen playback.
- [ ] **List embedding**: no lazy containers on either platform.
- [ ] **`resizeMode` in embeds**: size the embedded box to the video's shape, rather than relying on `.fill` to crop it.
- [ ] **Preset vs. explicit fields**: set fields explicitly if you need iOS and Android to behave identically.

---

[◀ API Reference](api-reference.md) · [Docs home](../README.md) · Next: [Troubleshooting ▶](troubleshooting.md)
