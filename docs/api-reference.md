# API Reference

[◀ Mission 8](mission-08-go-live.md) · [Docs home](../README.md) · Next: [Platform Differences ▶](platform-differences.md)

> **Guide cross-reference:** [Data field dictionary](https://sdk.shoplive.cloud/#fields) · [ShopliveConfiguration](https://sdk.shoplive.cloud/#f-config) · [Attribution](https://sdk.shoplive.cloud/#f-attr) · [ShopliveUser](https://sdk.shoplive.cloud/#f-user) · [PlayerConfiguration](https://sdk.shoplive.cloud/#f-playerconfig) · [PlayOptions](https://sdk.shoplive.cloud/#f-playoptions) · [Types & states](https://sdk.shoplive.cloud/#types) · [Error handling](https://sdk.shoplive.cloud/#errors)

A lookup table for the public API, iOS and Android side by side. For the changes in each version, see the
[iOS](https://github.com/shoplive/shoplive-sdk-ios/releases) and
[Android](https://github.com/shoplive/shoplive-sdk-android/releases) release notes.

Where the platforms differ, the difference is noted here and explained in [Platform Differences](platform-differences.md).

---

## Contents

- [Entry points — `Shoplive`](#entry-points--shoplive)
- [`ShopliveConfiguration`](#shopliveconfiguration)
- [`ShopliveUser`](#shopliveuser)
- [Player types](#player-types)
- [`ShoplivePlayerConfiguration`](#shopliveplayerconfiguration)
- [`ShoplivePlayOptions`](#shopliveplayoptions)
- [`ShoplivePlayerControlling` — runtime](#shopliveplayercontrolling--runtime)
- [Delegate: events](#delegate-events)
- [Delegate: requests](#delegate-requests)
- [Enums & states](#enums--states)
- [Error codes](#error-codes)
- [Streamer](#streamer)
- [v3 renames (iOS, breaking)](#v3-renames-ios-breaking)

---

## Entry points — `Shoplive`

| Purpose | iOS | Android |
|---|---|---|
| Initialize (once per app) | `Shoplive.initialize(_ config: ShopliveConfiguration)` | `Shoplive.initialize(context, config)` |
| SDK version | `Shoplive.sdkVersion` | `Shoplive.sdkVersion` |
| Set viewer identity | `Shoplive.setUser(_ user:)` | `Shoplive.setUser(user)` |
| Log out | `Shoplive.logout()` | `Shoplive.logout()` |
| Set broadcast permission | `Shoplive.setStreamToken(_:)` | `Shoplive.setStreamToken(token)` |

`logout()` clears **three slots at once**: `authToken`, `user`, `streamToken`.

Related: [Mission 1](mission-01-open-the-player.md), [Mission 3](mission-03-user-identity.md), [Mission 8](mission-08-go-live.md).

---

## `ShopliveConfiguration`

App-level configuration. Its fields are read-only (`let`/`val`); to change a value, create a new one and call `initialize` again.

| Field | Type | Default | Notes |
|---|---|---|---|
| `accessKey` | `String` | — | **Required.** Issued with your ShopLive account. |
| `allowedWebViewDomains` | `[String]` / `List<String>` | `[]` | Domains the overlay web view may navigate to. **Empty means no domain check.** |
| `attribution` | `ShopliveAttribution?` | `nil` | 4 UTM fields + ad identifier. On Android a new value **replaces the whole object**. |

`ShopliveAttribution(utmSource:utmMedium:…)` — see [Attribution](https://sdk.shoplive.cloud/#f-attr) in the guide for the full field list.

---

## `ShopliveUser`

Three variants. Takes effect **from the next playback onward**.

| Variant | iOS | Android |
|---|---|---|
| Token (recommended) | `.token(jwt: String)` | `ShopliveUser.Token(jwt)` |
| Profile | `.profile(id:name:age:gender:rank:)` | `ShopliveUser.Profile(id, name, age, gender, rank, custom)` |
| Guest | `.guest` | `ShopliveUser.Guest` |

### Profile fields

| Field | Type | Notes |
|---|---|---|
| `id` | `String` | **Hash it.** Never pass a raw member ID. |
| `name` | `String?` | Shown as the chat nickname |
| `age` | `Int?` | |
| `gender` | `ShopliveGender` | **Not optional.** `undefined` = not collected (omitted from the payload); `neutral` = explicitly a third gender (sent) |
| `rank` | `Int?` | Member tier score (`userScore` in v2) |
| `custom` | `Map<String, String>` | **Android only** |

> - **To log a viewer out, call `logout()`.** `setUser(.guest)` does not clear an existing login, and `logout()` replaces `setUser(nil)` from v2.
> - **Token takes priority over Profile** — if a token is set, a profile-derived token is ignored.

Details: [Mission 3](mission-03-user-identity.md).

---

## Player types

| | Full screen | Embedded |
|---|---|---|
| iOS | `ShoplivePlayerViewController(campaignKey:options:configuration:)` | `ShoplivePlayerView(configuration:)` |
| Android | `ShoplivePlayer(activity)` → `.start(campaignKey =, options =, configuration =)` | `ShoplivePlayerView(activity)` → `.configuration =` → `.play(campaignKey)` |
| Playback start | Automatic on present | **You call `play()`** |
| Overlay UI | Yes | No — video only |
| Control contract | `ShoplivePlayerControlling` | The same `ShoplivePlayerControlling` |

**Constraints:**

- **iOS:** `campaignKey` is required when you create the full-screen player. Create the embedded view in code with `ShoplivePlayerView(configuration:)`; pass `.init()` for defaults.
- **Android:** the context must be an **Activity** (`LifecycleOwner`). With `applicationContext` the player does not start, and a warning is written to logcat.
- **Both:** keep a strong reference to your delegate so that events keep arriving.
- **Android extras:** `intent()` returns an Intent instead of starting (you own the transition); `bindLifecycle(owner)` on the embedded view ties resource release to a lifecycle; `expandToFullScreen()` hands the session over from embedded to full screen (Android only).

Details: [Mission 1](mission-01-open-the-player.md), [Mission 4](mission-04-embed-in-your-screen.md).

---

## `ShoplivePlayerConfiguration`

Policy for a playback session. Set it before playback starts. Every field has a working default, so `ShoplivePlayerConfiguration()` alone plays correctly.

Changing it during playback:

| | |
|---|---|
| iOS | Assignments after playback starts are ignored. Start playback again with a new configuration. |
| Android 3.0.6+ — applied at once | `pip`, `sound.mixWithOthers`, `appearance`, `navigation` |
| Android 3.0.6+ — applied from the next playback | `sound.muteOnStart`, `overlay.ui`, `customParameters` |

### Presets

| | iOS | Android |
|---|---|---|
| Full-screen live | `ShoplivePlayerConfiguration.default` | `type = ShoplivePlayerType.LIVE` |
| Embedded preview | `ShoplivePlayerConfiguration.preview` | `type = ShoplivePlayerType.PREVIEW` |

`.preview` differs from `.default` in five values: `pip.isInAppPipEnabled = false`, `pip.isOSPipEnabled = false`, `overlay.ui = .hidden`, `sound.muteOnStart = true`, `appearance.resizeMode = .fill`. It changes **display policy only** — the stream that plays is the same as live.

### `pip`

| Field | iOS | Android | Notes |
|---|---|---|---|
| `isInAppPipEnabled` | ✅ | ✅ | SDK-drawn floating window |
| `isOSPipEnabled` | ✅ | ✅ | System PIP. **Full screen only** — no effect on the embedded view |
| `defaultPosition` | ✅ | ✅ | `ShoplivePipPosition` |
| `scale` | ✅ | ✅ | Fraction of window width, `0...1`. Default 0.4 |
| `padding` | ✅ `UIEdgeInsets` | ✅ `ShopliveInsets` | Default 0, flush with the screen edge; 12 leaves a margin |
| `floatingOffset` | ✅ | ✗ | |
| `fixedWidth` | ✅ | ✗ | |
| `backPressEntersPip` | ✗ | ✅ | Back moves the player to PIP; needs `isInAppPipEnabled` on. Off by default, so back closes the player. Formerly `enterOSPipOnBackPressed` |
| `aspectRatio` | ✗ | ✅ `ShoplivePipRatio` | Default `AUTO` (3.0.7+), the shape of the broadcast video |

To enter PIP when your embedded view leaves the screen, call `enterPictureInPicture()` from your app.

### `sound`

| Field | iOS | Android |
|---|---|---|
| `muteOnStart` | ✅ | ✅ |
| `mixWithOthers` | ✅ | ✅ |
| `autoResumeOnCallEnded` | ✅ | ✗ |
| `autoResumeOnFocusGained` | ✗ | ✅ |
| `isVolumeKeyEnabled` | ✗ | ✅ — `null` follows `type` (LIVE=true, PREVIEW=false) |

### `appearance`

| Field | iOS | Android | Notes |
|---|---|---|---|
| `indicatorColor` | ✅ `UIColor` | ✅ ARGB `Int` | Loading indicator / brand accent |
| `allowScreenCapture` | ✅ | ✅ | Default `true`. `false` blocks screen capture (`FLAG_SECURE` on Android) |
| `chatInputFont` / `chatInputTypeface` | ✅ `UIFont?` | ✅ `Typeface?` | `nil` = SDK default |
| `chatSendButtonFont` | ✅ | ✗ | |
| `resizeMode` | ✅ `ShopliveResizeMode` | (runtime property) | `.default` (default) / `.fill` / `.fit` |
| `loadingAnimation` | ✗ | ✅ `@DrawableRes Int?` | `null` = SDK default |
| `isStatusBarVisible` | ✗ | ✅ | |

### `navigation`

| Field | iOS | Android | Notes |
|---|---|---|---|
| `actionOnNavigation` | ✅ | ✅ | `ShopliveNavigationAction` — with `.pip`, the SDK enters PIP internally on navigation |
| `shareScheme` | ✅ | ✅ | Your app's URL scheme for the overlay share button |
| `closeWhenAppDestroyed` | ✗ | ✅ | |

### `overlay`

| Field | Notes |
|---|---|
| `ui` | `ShopliveOverlayUIMode` — `.builtIn` (default) / `.hidden`. **`hidden` only hides the UI; the overlay web view keeps running as the command channel, so requests keep arriving** until the session ends. |

### `customParameters`

Extra query parameters appended to the overlay URL. Use them to pass app context (store ID, A/B bucket, tier) to overlay web content.

Details: [Mission 7](mission-07-ui-customization.md).

---

## `ShoplivePlayOptions`

Values for a single `play`/`start` call.

| Field | Type | Notes |
|---|---|---|
| `referrer` | `String?` | Traffic source. Up to 1024 characters on Android. Connects a push or link to the viewing that followed |
| `keepWindowStateOnPlayExecuted` | `Bool` | Preserve window state across a `play` call |

Details: [Mission 2](mission-02-deep-link.md).

---

## `ShoplivePlayerControlling` — runtime

Implemented by **both** the full-screen player and the embedded view, so control code is identical on either path.

| Member | Type | Notes |
|---|---|---|
| `isMuted` | `Bool` get/set | |
| `resizeMode` | `ShopliveResizeMode` get/set | |
| `overlayUI` | `ShopliveOverlayUIMode` get/set | Use it on iOS. On Android, set `overlay.ui` in the configuration instead; the embedded view is always `HIDDEN` |
| `state` | `ShoplivePlayerState` get | |
| `isInPictureInPicture` | `Bool` get | Use it to confirm that PIP is active |
| `reload()` | | |
| `stop()` | | Call it when leaving the screen, so the audio stops too |
| `send(command:payload:)` | | Sends a command from your app to the overlay |
| `enterPictureInPicture()` | | Promotes the SDK's internal render surface — you pass no view |
| `exitPictureInPicture()` | | |

**Entering PIP needs all four:** playback is active · `isInAppPipEnabled` is on · the player is attached to a window · no other player is already in in-app PIP. Confirm the result with `isInPictureInPicture` or `stateChanged(.inAppPIP)`.

Details: [Mission 5](mission-05-pip.md).

---

## Delegate: events

Notifications. Handle what you need, ignore the rest.

| iOS `ShoplivePlayerEvent` | Android `ShoplivePlayerEvent` | Payload / use |
|---|---|---|
| `.stateChanged(ShoplivePlayerState)` | `StateChanged(state)` | PIP and session-end transitions. To detect that playback has begun, use `playback` |
| `.campaignStatusChanged(ShopliveCampaignStatus)` | `CampaignStatusChanged(status)` | ready / live / ended → your LIVE badge |
| `.campaignInfoReceived(ShopliveCampaignInfo)` | `CampaignInfoReceived(info)` | `campaignKey`, `title`, `status` |
| `.playback(PlaybackEvent)` | `Playback(event)` | Playback progress. `started` / `rendering` = playback has begun |
| `.connectionStateChanged(ShopliveConnectionState)` | `ConnectionStateChanged(state)` | `.reconnecting` → network banner |
| `.userNameUpdateRequested([String: Any])` | `UserNameUpdateRequested(payload)` | Overlay asks to change the nickname |
| `.analytics(ShopliveAnalyticsInfo)` | `Analytics(info)` | `campaignKey`, `isPlaying`, `isMuted`, `durationMs`, `campaign`, `brand` |
| `.error(ShopliveError)` | `Error(error)` | **Only unrecoverable errors** |

**Threading:** both callbacks are guaranteed on the **main thread**. `respond` may be called from any thread.

**iOS:** `PlaybackEvent` is a **class**, not an enum. Read the state from `playback.event` (`PlaybackEventType`), extra detail from `playback.datas`.

**Android:** `ShoplivePlaybackEvent` is a sealed hierarchy — `Requested`, `AudioLoaded`, `Started`, `Rendering`, `Buffering`, `RebufferingStarted`, `RebufferingEnded`, `Ended`, `Failed(code, message)`.

**Handled inside the SDK, without an event:** switching between HLS and WebRTC, and problems the SDK recovers from on its own.

---

## Delegate: requests

The SDK is asking your app something. **Always respond.**

| Request | iOS | Android | What your app does |
|---|---|---|---|
| Navigation | `.navigation(URL)` | `Navigation(url)` | **Open the URL.** Your app shows the product page |
| Coupon | `.coupon(id, respond)` | `Coupon(id, respond)` | Call `respond`; the overlay popup stays open until you do |
| Custom web action | `.customWebAction(id, type, payload, respond)` | `CustomWebAction(id, type, payload, respond)` | Same |

### Response types

```swift
ShopliveCouponResult(couponId: String, success: Bool, message: String?,
                     status: ShopliveResultStatus, alertType: ShopliveResultAlertType)

ShopliveCustomActionResult(id: String, success: Bool, message: String?,
                           status: ShopliveResultStatus, alertType: ShopliveResultAlertType)
```

| Type | Values |
|---|---|
| `ShopliveResultStatus` | `show` / `hide` / `keep` |
| `ShopliveResultAlertType` | `toast` / `alert` |

`success = false` is a valid answer — "out of stock" is a response, not a failure to respond.

> Pass the full result object to `respond` (v2's `respond(.success)` shorthand is not available in v3).

Details: [Mission 6](mission-06-events-products-coupons.md).

---

## Enums & states

| Type | Values |
|---|---|
| `ShoplivePlayerState` | `idle` · `loading` · `playing` · `inAppPIP` · `closed` … |
| `ShopliveCampaignStatus` | `ready` · `live` · `ended` |
| `ShopliveConnectionState` | `connecting` · `connected` · `reconnecting` … |
| `ShopliveResizeMode` | `default` (default) · `fill` · `fit` |
| `ShoplivePipRatio` (Android) | `AUTO` (default, 3.0.7+) · … |
| `ShoplivePipPosition` | `bottomRight` (default) · … |
| `ShopliveOverlayUIMode` | `builtIn` (default) · `hidden` |
| `ShopliveNavigationAction` | close · `pip` · … |
| `ShopliveGender` | `male` · `female` · `neutral` · `undefined` |
| `ShoplivePlayerType` (Android) | `LIVE` · `PREVIEW` |
| `ShopliveBroadcastState` | `IDLE` · `LIVE` · `ENDED` (advances by rank; `ENDED` is terminal) |

> **iOS: add `@unknown default` to every switch.** The SDK ships with `BUILD_LIBRARY_FOR_DISTRIBUTION=YES`, so public enums are **resilient**. Omitting `@unknown default` gives a warning, and an **error** under the Swift 6 language mode, even if you list every existing case. For `ShoplivePlayerRequest`, log the unknown case so that a new request type does not go unanswered.
>
> In Kotlin, `when` over a `sealed` class is exhaustive at compile time.

---

## Error codes

`ShopliveError` carries `code` (`ShopliveErrorCode`), `rawCode`, `isRecoverable`, and `message`. Keep `rawCode` and `message` in your logs even when you show the user a friendly sentence.

| Code | Cause | What to tell the user |
|---|---|---|
| `NOT_INITIALIZED_ACCESS_KEY` (9000) | `initialize` wasn't called, or the key is wrong | Setup problem — check the access key |
| `CAMPAIGN_NOT_FOUND` | No such campaign key | Wrong campaign key |
| `CAMPAIGN_NOT_ON_AIR` | Campaign exists but isn't broadcasting | Not live right now |
| `AUTHENTICATION_FAILED` | Auth rejected | Sign-in needed |
| `GUEST_LOGIN_NOT_ALLOWED` | Campaign requires a login | Sign-in needed |
| `CUSTOM_ACCOUNT_NOT_FOUND` · `CUSTOM_ACCOUNT_EXPIRED` | Account issue | Sign-in needed |
| `INVALID_SIGNATURE` | JWT signature mismatch | Sign-in needed (check your signing secret) |
| `DUPLICATE_SESSION` · `EXPIRED_SESSION` | Session conflict / expiry | Sign in again |
| `CONNECTION_ISSUE` · `FAILED_NETWORK` | Network | Check the connection |
| `SERVER_ERROR` | Server-side | Try again shortly |

`initialize` stores the key without checking it; a wrong key shows up when playback starts. The recommended pattern is: local format check → play → turn the error event into a message for the user. See `describe(error)` in [`ShoplivePlayerEventLogger.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShoplivePlayerEventLogger.kt).

Guide: [Error handling](https://sdk.shoplive.cloud/#errors).

---

## Streamer

| | iOS | Android |
|---|---|---|
| Entry | `ShopliveStreamerViewController(campaignKey:)` | `ShopliveStreamer(activity)` → `.start(campaignKey =, appearance =)` |
| Delegate | `.streamerDelegate` (weak) | `.streamerDelegate` |
| Current state | — | `.state` |
| Appearance | — | `ShopliveAppearanceOptions()` — countdown progress, text, cancel button |
| Token | `Shoplive.setStreamToken(_:)` — **required, separate from viewer auth** | same |

**Events** — two channels only:

| Event | Payload |
|---|---|
| `stateChanged` | `ShopliveBroadcastState` (+ `isRehearsal` on Android) |
| `error` | `code`, `rawCode`, `isRecoverable`, `message` |

Failures surface as `.ended`; `error` is a separate channel. Attach the delegate before calling `start()`, and on Android read `state` once after attaching, because earlier events are not replayed.

**One session at a time.** `start()` during an active session (not `IDLE`/`ENDED`) is ignored.

Details: [Mission 8](mission-08-go-live.md).

---

## v3 renames (iOS, breaking)

Every public type has a `Shoplive` prefix in v3. Rename these when you upgrade.

| Old name | Current name |
|---|---|
| `PlayerState` | `ShoplivePlayerState` |
| `CampaignStatus` | `ShopliveCampaignStatus` |
| `ConnectionState` | `ShopliveConnectionState` |
| `ResizeMode` | `ShopliveResizeMode` |
| `PipPosition` | `ShoplivePipPosition` |
| `OverlayUIMode` | `ShopliveOverlayUIMode` |
| `NavigationAction` | `ShopliveNavigationAction` |
| `CampaignInfo` | `ShopliveCampaignInfo` |
| `PlayerConfiguration` | `ShoplivePlayerConfiguration` |
| `PlayOptions` | `ShoplivePlayOptions` |
| `PlayerEvent` / `PlayerRequest` | `ShoplivePlayerEvent` / `ShoplivePlayerRequest` |
| `Attribution` | `ShopliveAttribution` |
| `Gender` | `ShopliveGender` |
| `ErrorCode` | `ShopliveErrorCode` |
| `BroadcastState` / `StreamerEvent` | `ShopliveBroadcastState` / `ShopliveStreamerEvent` |
| `ShopLiveAnalyticsInfo` | `ShopliveAnalyticsInfo` (lowercase `l`) |
| `ShopLivePlayerCampaign` | `ShopliveCampaign` (lowercase `l`) |

**Nested option types are unchanged** — `PipOptions`, `SoundOptions`, `AppearanceOptions`, `NavigationOptions`, `OverlayOptions` are inside `ShoplivePlayerConfiguration` under their original names.

**Remove these from your iOS code when you upgrade;** they are not part of the current API: `PipOptions.keepWindowStyleOnReturnFromOSPip`, `PipOptions.autoEnterOnLeaveScreen`, `AppearanceOptions.isStatusBarVisible`, and the Streamer's `ShopliveAppearanceOptions`.

Guide: [v2 → v3 migration](https://sdk.shoplive.cloud/#migration).

---

[◀ Mission 8](mission-08-go-live.md) · [Docs home](../README.md) · Next: [Platform Differences ▶](platform-differences.md)
