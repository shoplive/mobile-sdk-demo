# Troubleshooting

[◀ Platform Differences](platform-differences.md) · [Docs home](../README.md)

> **Guide cross-reference:** [Troubleshooting & FAQ](https://sdk.shoplive.cloud/#faq) · [Error handling](https://sdk.shoplive.cloud/#errors) · [Types & states](https://sdk.shoplive.cloud/#types)

Recommended practices for a stable integration, a table that maps symptoms to causes, and what to include when you contact
Shoplive support. For the changes in each SDK version, see the
[iOS](https://github.com/shoplive/shoplive-sdk-ios/releases) and
[Android](https://github.com/shoplive/shoplive-sdk-android/releases) release notes.

---

## Contents

- [Playback signals and errors](#playback-signals-and-errors)
- [Layout](#layout)
- [PIP](#pip)
- [Troubleshooting by symptom](#troubleshooting-by-symptom)
- [Contacting Shoplive support](#contacting-shoplive-support)

---

## Playback signals and errors

### Detect that playback has begun

Use `playback(started / rendering)`. [`DemoPlayerDelegate.swift`](../iOS/ShopliveIntegration/DemoPlayerDelegate.swift) does it like this:

```swift
case .playback(let playback):
    if playback.event == .started || playback.event == .rendering {
        onPlaybackReached?()
    }
```

Use `stateChanged` for PIP and session-end transitions:

| State (iOS) | When |
|---|---|
| `.inAppPIP` | The player entered in-app PIP |
| `.playing` | The player returned from PIP to full screen |
| `.closed` | The session ended, including when the viewer closes the PIP window |

### Tell the viewer when a stream is unavailable

A campaign that is not on air has no stream to play. Handle this in your app, so that the viewer sees a message instead of a
black player.

**Android** — count `playback(failed)`. The SDK retries on its own, so the event can repeat. See `onRepeatedPlaybackFailure()` in [`ShoplivePlayerEventLogger.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShoplivePlayerEventLogger.kt). Two details matter:

- **Show the message once per session.** Reset the counter on `stateChanged(LOADING)`, when a new session starts.
- **Use a `Toast`.** The SDK's player Activity is in front of your app, so a Compose Snackbar would sit behind it.

**iOS** — handle `error`. It can repeat while the SDK retries, so show the reason once per session and keep your own exit
button available. Log the `message` string together with `code`, because it can hold the original cause.

### Engine switching

The SDK switches between WebRTC and HLS on its own and does not send an event for it. Use the `playback` and
`connectionStateChanged` events to follow what the viewer sees.

### Live-only features

Chat, product banners, coupons and the LIVE badge appear during a live broadcast. A campaign that is not on air can play a
sample video instead, so use one that is on air to try them.

---

## Layout

### Give the viewer an exit button your app owns

In a full-screen player, add your own close or back button in addition to the SDK's. The SDK's close button is part of the
overlay, so your own button is what lets the viewer leave when a campaign cannot be loaded.

**How** ([`PlayerHostOverlay.swift`](../iOS/ShopliveOnboardingDemo/Screens/PlayerHostOverlay.swift)): host the SDK player as a **child view controller** and add your controls as sibling views. With the host's subviews ordered `[player.view, controls]`, your controls always receive touches first.

### Keep the embedded player out of recycling containers

`ShoplivePlayerView` releases its resources when it is detached from the window. `LazyColumn` and recycling collection views
remove off-screen items, so playback would stop on scroll. Use a layout that keeps the view attached, such as
`Column + verticalScroll` in the demo feed. More options in [Mission 4](mission-04-embed-in-your-screen.md).

### Embedded view on iOS

- **Hide the overlay.** Set `player.overlayUI = .hidden` right after `play()`, as [`EmbeddedPlayerView.swift`](../iOS/ShopliveIntegration/EmbeddedPlayerView.swift) does, so that the embedded view shows video only.
- **Size the box to the video.** Give the embedded box the shape of the video, rather than relying on `resizeMode = .fill` to crop it.

---

## PIP

### Let the full-screen host step aside (iOS)

When the player enters in-app PIP, its picture moves to a floating window and the full-screen view behind it is left empty. If you
wrap the player in your own host, hide the host during PIP so that the viewer sees your app behind the floating window:

1. Present the host with `.overFullScreen`, **not** `.fullScreen`. `.fullScreen` detaches the presenting view, so nothing would show behind a hidden host.
2. On `stateChanged(.inAppPIP)`, hide the host. The demo calls `PlayerHostViewController.setPipPresentation(true)`.
3. Show the host again only when the session is still active. `.closed` means that the session has ended, also when the viewer closes the PIP window: the SDK dismisses the host itself, so leave the host's visibility as it is.
4. Poll `isInPictureInPicture` (the demo does it every 0.5 s) as a second way to notice the return to full screen, and stop polling once the session is closed.

[`DemoPlayerDelegate.swift`](../iOS/ShopliveIntegration/DemoPlayerDelegate.swift) keeps steps 2 and 3 apart with two callbacks: `onPipStateChanged` for entering and leaving PIP, and `onSessionClosed` for the end of the session.

### Leave a margin around the PIP window

`pip.padding` is `0` by default, which places the window flush with the screen edge. Set a value such as `12` to keep it clear of
the edge and the home indicator.

### Back button and PIP (Android)

Back closes the player by default. To move to PIP instead, set `pip.backPressEntersPip = true` and keep `pip.isInAppPipEnabled` on.

---

## Troubleshooting by symptom

| Symptom | What to check |
|---|---|
| **Nothing happens on tap (Android)** | Pass an Activity: `ShoplivePlayer(context)` needs a `LifecycleOwner`. With `applicationContext` the player does not start, and a warning is written to logcat |
| **`notInitializedAccessKey` / `NOT_INITIALIZED_ACCESS_KEY` (9000)** | Playback was called before `initialize`. Call `initialize` in `AppDelegate` / `Application.onCreate()` so that a cold start from a deep link is covered ([Mission 2](mission-02-deep-link.md)) |
| **No events arrive** | Keep a strong reference to your delegate ([Mission 1](mission-01-open-the-player.md)) |
| **Black player** | Check that the campaign is on air, and handle the unavailable case in your app ([above](#tell-the-viewer-when-a-stream-is-unavailable)) |
| **Your "playback started" code does not run (iOS)** | Use `playback(started / rendering)` instead of `stateChanged` ([above](#detect-that-playback-has-begun)) |
| **Playback stops on scroll** | The player is in a recycling container ([above](#keep-the-embedded-player-out-of-recycling-containers)) |
| **Screen goes black when PIP starts (iOS)** | Your host is still visible. Present it `.overFullScreen` and hide it on `.inAppPIP` ([above](#let-the-full-screen-host-step-aside-ios)) |
| **Overlay popup stays open** | Call `respond` for every `coupon` / `customWebAction` request ([Mission 6](mission-06-events-products-coupons.md)) |
| **Tapping a product does nothing** | Handle the `navigation` request and open the URL ([Mission 6](mission-06-events-products-coupons.md)) |
| **Coupon works but your message does not show (Android)** | Use a `Toast` instead of a Snackbar; the SDK's Activity is in front |
| **A configuration change has no effect** | Set the configuration before playback starts, or start playback again. On Android 3.0.6+, some fields apply during playback ([API Reference](api-reference.md#shopliveplayerconfiguration)) |
| **Overlay mode does not change (Android)** | Set `overlay.ui` in the configuration; it applies from the next playback |
| **Broadcast has no audio (Android)** | Declare `RECORD_AUDIO` in your manifest; the AAR does not include it ([Mission 8](mission-08-go-live.md)) |
| **Studio does not open** | Set a stream token with `setStreamToken`. `setUser` is for viewers and does not grant broadcast permission |
| **Broadcast permission is gone after logout** | `logout()` also clears the stream token. Call `setStreamToken` again |
| **Swift 6 build error when switching on an SDK enum** | Add `@unknown default` ([Architecture §3.6](03-architecture.md)) |
| **Compile error on an old type name after upgrading** | Public types have a `Shoplive` prefix in v3. See the [rename table](api-reference.md#v3-renames-ios-breaking) |
| **iOS device build: "requires a development team"** | Select your team in Signing & Capabilities and use your own bundle ID |
| **Android: SDK artifacts do not resolve** | Declare the `https://sdk.shoplive.cloud/maven-repo` repository in `settings.gradle.kts` and use the full names with the `shoplive-` prefix ([Getting Started §1.4](01-getting-started.md#14-run-the-android-demo)) |

---

## Contacting Shoplive support

Please include:

1. Platform and SDK version (`Shoplive.sdkVersion`)
2. Device model and OS version
3. The SDK events of the whole session. In the demo app, use the log in the developer sheet
4. The campaign key and whether the campaign was on air
5. For errors: `code`, `rawCode`, `isRecoverable`, and the full `message`

Do not send your stream token or a user JWT.

---

[◀ Platform Differences](platform-differences.md) · [Docs home](../README.md)
