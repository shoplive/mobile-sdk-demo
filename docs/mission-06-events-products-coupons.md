# Mission 6 — Events · Products · Coupons

[◀ Mission 5](mission-05-pip.md) · [Docs home](../README.md) · Next: [Mission 7 — Customize the UI ▶](mission-07-ui-customization.md)

> **Guide cross-reference:** [Mission 6 · Events, products, coupons](https://sdk.shoplive.cloud/#m6) · [Types & states](https://sdk.shoplive.cloud/#types) · [Error handling](https://sdk.shoplive.cloud/#errors)
>
> **Source:** [`ShopliveIntegration/DemoPlayerDelegate.swift`](../iOS/ShopliveIntegration/DemoPlayerDelegate.swift) · [`ShoplivePlayerEventLogger.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShoplivePlayerEventLogger.kt)
>
> **In the app:** card ⑥ — *"Events · products · coupons"*. Opens the Log tab automatically. Tap products and coupons and watch what arrives.

---

## What you're building

The connection between the SDK's overlay and your app's screens and APIs. This is **the most important mission in the set** — if you only read one, read this one. This is where your app and the player work together.

**Checkpoint:** `navigation` and `coupon` requests arrive, and `respond` is called for each.

---

## The delegate has exactly two methods

The difference between them matters:

| | **Event** | **Request** |
|---|---|---|
| iOS | `player(_:didReceive event:)` | `player(_:didRequest request:)` |
| Android | `onEvent(player, event)` | `onRequest(player, request)` |
| Meaning | "here's what happened" | "**I need an answer**" |
| If you ignore it | Fine — handle only what you care about | **Don't.** The overlay keeps waiting and the popup stays open |

Both callbacks are **guaranteed to arrive on the main thread**. The `respond` callback may be called from **any** thread — which is intentional, since responding after a server round-trip is the normal case.

**Memory:** the delegate is weakly held on iOS and instance-owned on Android. If nothing owns it, events stop arriving with no warning. The demo holds it in a singleton on iOS and in `ShoplivePlayerSession` on Android.

---

## Part 1 — Events (notifications)

### iOS

```swift
func player(_ player: ShoplivePlayerControlling, didReceive event: ShoplivePlayerEvent) {
    switch event {

    case .stateChanged(let state):
        // Playback lifecycle. Entering/leaving .inAppPIP also arrives here.
        onPipStateChanged?(state == .inAppPIP)

    case .campaignStatusChanged(let status):
        // .ready / .live / .ended — drive your LIVE badge from this.
        break

    case .campaignInfoReceived(let info):
        // info.campaignKey, info.title, info.status
        break

    case .playback(let playback):
        // PlaybackEvent is a CLASS. The state is in `.event`, details in `.datas`.
        if playback.event == .started || playback.event == .rendering {
            onPlaybackReached?()
        }

    case .connectionStateChanged(let state):
        // Engine-independent connection state. Drive a network banner off `.reconnecting`.
        break

    case .userNameUpdateRequested(let payload):
        // The overlay asked to change the nickname — send the user to your profile screen.
        break

    case .analytics(let info):
        // Forward viewing stats to your own analytics.
        break

    case .error(let error):
        // ONLY unrecoverable errors arrive here.
        if !error.isRecoverable { onFatalError?(error) }

    // Required: the SDK's enums are resilient (library evolution).
    @unknown default:
        break
    }
}
```

### Android

```kotlin
override fun onEvent(player: ShoplivePlayerControlling, event: ShoplivePlayerEvent) {
    when (event) {
        is ShoplivePlayerEvent.StateChanged -> when (event.state) {
            ShoplivePlayerState.Loading     -> { /* new session — reset your counters here */ }
            ShoplivePlayerState.InAppPIP    -> { /* now in the small window */ }
            // Session over — drop the control handle so you don't command a dead player.
            is ShoplivePlayerState.Closed   -> ShoplivePlayerSession.detach(player)
            else -> Unit
        }

        is ShoplivePlayerEvent.CampaignStatusChanged -> { /* READY / LIVE / ENDED */ }
        is ShoplivePlayerEvent.CampaignInfoReceived  -> { /* event.info.title, .status */ }

        is ShoplivePlayerEvent.Playback -> when (val pb = event.event) {
            is ShoplivePlaybackEvent.Started   -> { /* playback has begun */ }
            is ShoplivePlaybackEvent.Rendering -> { /* frames are on screen */ }
            is ShoplivePlaybackEvent.Failed    -> onRepeatedPlaybackFailure(pb.code)
            else -> Unit
        }

        is ShoplivePlayerEvent.ConnectionStateChanged -> { /* reconnecting banner */ }
        is ShoplivePlayerEvent.UserNameUpdateRequested -> { /* open profile */ }
        is ShoplivePlayerEvent.Analytics -> { /* forward to your analytics */ }
        is ShoplivePlayerEvent.WebCommandReceived -> { /* event.name, event.payload (null without data) */ }
        is ShoplivePlayerEvent.ShareRequested -> { /* only with NavigationOptions.isCustomShareEnabled */ }

        is ShoplivePlayerEvent.Error -> {
            if (!event.error.isRecoverable) onFatalError(event.error)
        }
    }
}
```

`ShoplivePlaybackEvent` is a sealed hierarchy: `Requested`, `AudioLoaded`, `Started`, `Rendering`, `Buffering`, `RebufferingStarted`, `RebufferingEnded`, `Ended`, `Failed(code, message)`.

### Two things that never arrive as events

1. **Engine failover (HLS ↔ WebRTC) is not reported.** The SDK handles it internally. To observe network conditions, use the `Playback` rebuffering events.
2. **Issues being auto-recovered do not produce an `error`.** `Error` is delivered only when a session ends unrecoverably (`isRecoverable = false`). So an `error` in your log is always meaningful. To notice a stream that isn't playing, also watch `playback(failed)`, as described [below](#handle-a-stream-that-isnt-available).

---

## Part 2 — Requests (you must answer)

### The one you cannot skip: `navigation`

```swift
case .navigation(let url):
    // Without this, tapping a product does NOTHING at all.
    onNavigation?(url)
```

```kotlin
is ShoplivePlayerRequest.Navigation -> {
    ProductRouter.open(request.url)
}
```

The SDK hands you a URL and nothing else — **no context, no view controller.** Routing is entirely your app's job, which means your app needs to know where it can present from.

**On Android, plan where the screen opens.** When the request arrives the **SDK's player Activity is in front**. Your Compose screens are behind it, so a bottom sheet or dialog from your nav graph will not be visible. The demo uses a dedicated Activity plus a foreground-Activity tracker:

```kotlin
object ProductRouter {
    private var foreground: WeakReference<Activity> = WeakReference(null)

    fun install(application: Application) {
        application.registerActivityLifecycleCallbacks(object : ActivityLifecycleCallbacks {
            override fun onActivityResumed(activity: Activity) { foreground = WeakReference(activity) }
            override fun onActivityPaused(activity: Activity) {
                if (foreground.get() === activity) foreground = WeakReference(null)
            }
            /* … */
        })
    }

    fun open(url: String) {
        val host = foreground.get()
        if (host != null) {
            host.startActivity(ProductDetailActivity.intent(host, url))
            return
        }
        // Nothing in the foreground (backgrounded) — start a new task.
        application?.startActivity(
            ProductDetailActivity.intent(application, url)
                .apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
        )
    }
}
```

On iOS, the demo hosts the player as a child view controller, so it can present the product detail modal from a host it controls.

**Related:** `navigation.actionOnNavigation` decides what happens to the *player* on navigation — close it, or shrink to PIP. See [Mission 5](mission-05-pip.md).

### `coupon` — respond to close the popup

```swift
case .coupon(let id, let respond):
    // In a real app: call your coupon API, then fill in success/message from its result.
    let result = ShopliveCouponResult(
        couponId: id,
        success: true,
        message: "Your coupon has been issued",
        status: .show,      // surface the result in the overlay
        alertType: .toast   // as a toast
    )
    respond(result)
```

```kotlin
is ShoplivePlayerRequest.Coupon -> {
    request.respond(
        ShopliveCouponResult(
            couponId = request.id,
            success = true,
            message = "Your coupon has been issued",
            status = ShopliveResultStatus.HIDE,
            alertType = ShopliveResultAlertType.TOAST,
        )
    )
}
```

- `status` — `SHOW` keeps the overlay's result view up; `HIDE` closes it.
- `alertType` — `TOAST` or `ALERT`.
- `success = false` is a legitimate answer. "Out of stock" or "already claimed" is a response, not a failure to respond.

> ⚠️ **Migrating from v2?** Instead of `respond(.success)`, construct the **full** `ShopliveCouponResult(couponId:success:message:status:alertType:)`.

### `customWebAction` — your overlay's custom hooks

```swift
case .customWebAction(let id, let type, let payload, let respond):
    // Branch on `type` to run an app feature.
    let result = ShopliveCustomActionResult(
        id: id,
        success: true,
        message: nil,
        status: .keep,      // leave the overlay's display state alone
        alertType: .alert
    )
    respond(result)
```

Use this for actions defined by your overlay web content — "add to cart", "share to KakaoTalk", "open the size guide". Branch on `type`.

### iOS: `@unknown default` matters more here than anywhere else

```swift
@unknown default:
    // A request that demands an answer, and we don't know how to answer it.
    // Logging and moving on can leave the overlay waiting forever.
    shopliveLog(.error, "Unknown ShoplivePlayerRequest — cannot respond. Check your SDK version")
```

For events, an unhandled case is harmless. For **requests**, silently ignoring one means never calling `respond` — and the overlay stalls. Log loudly so this is discoverable after an SDK upgrade.

---

## Part 3 — App → overlay commands

There's a send-only channel in the other direction:

```swift
player.send(command: "HIGHLIGHT_PRODUCT", payload: ["sku": sku])
```

```kotlin
ShoplivePlayerSession.send("HIGHLIGHT_PRODUCT", mapOf("sku" to sku))
```

The command names are agreed with whoever builds your overlay web content.

---

## Handle a stream that isn't available

When a campaign has no stream to play — for example, it is not on air — tell the viewer instead of leaving a black screen.

- **Android:** watch `playback(failed)` as well as `error`. The failure is reported again on each retry, so count consecutive failures and notify the viewer once.
- **iOS:** watch `error` with `isRecoverable == false`. It can arrive repeatedly, so notify the viewer once per session. The `message` string carries the cause.

The Android demo counts failures like this:

```kotlin
private fun onRepeatedPlaybackFailure(code: Int?) {
    consecutiveFailures += 1
    if (failureNotified || consecutiveFailures < FAILURE_THRESHOLD) return   // threshold = 2
    failureNotified = true
    // … notify the user once per session …
}
```

Two details to copy:

- **Notify once per session.** Reset the flag on `stateChanged(LOADING)`, since the delegate is reused across sessions.
- **Use a `Toast`, not a Snackbar.** At this moment the SDK's player Activity is in front, so a Compose Snackbar would be hidden behind it. A `Toast` draws above another Activity.

The iOS demo does the equivalent: it keeps the player open, explains the reason **once per session**, and offers its own **‹ List** button above the player so the viewer can always leave.

---

## Translate error codes into sentences

A bad access key, a missing campaign, an auth problem, and a network failure are told apart by the code on the error event. Map the codes once. On Android, `causeGroup` in [`ShopliveEventLabels.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShopliveEventLabels.kt) groups them by what your app should do:

```kotlin
val ShopliveError.causeGroup: ShopliveErrorCause
    get() = when (code) {
        ShopliveErrorCode.NOT_INITIALIZED_ACCESS_KEY -> ShopliveErrorCause.ACCESS_KEY
        ShopliveErrorCode.CAMPAIGN_NOT_FOUND         -> ShopliveErrorCause.CAMPAIGN_NOT_FOUND
        ShopliveErrorCode.CAMPAIGN_NOT_ON_AIR        -> ShopliveErrorCause.NOT_ON_AIR

        ShopliveErrorCode.AUTHENTICATION_FAILED,
        ShopliveErrorCode.GUEST_LOGIN_NOT_ALLOWED,
        ShopliveErrorCode.CUSTOM_ACCOUNT_NOT_FOUND,
        ShopliveErrorCode.CUSTOM_ACCOUNT_EXPIRED,
        ShopliveErrorCode.INVALID_SIGNATURE,
        ShopliveErrorCode.DUPLICATE_SESSION,
        ShopliveErrorCode.EXPIRED_SESSION            -> ShopliveErrorCause.AUTH_REQUIRED

        ShopliveErrorCode.CONNECTION_ISSUE,
        ShopliveErrorCode.FAILED_NETWORK             -> ShopliveErrorCause.NETWORK
        ShopliveErrorCode.SERVER_ERROR               -> ShopliveErrorCause.SERVER
        else                                         -> ShopliveErrorCause.OTHER
    }
```

Show the viewer your own localized sentence for each cause, and log `rawCode` and `message` alongside it so you can diagnose the problem later (`ShopliveError.logLine` in the same file does this). Full table: [API Reference § Error codes](api-reference.md#error-codes).

---

## How the demo runs this mission

Card ⑥ starts playback and **auto-opens the Log tab**, because reading the log *is* the mission. Every request is logged as a pair:

```
REQUEST  coupon(id: "CPN-1", respond:) received
REQUEST  → respond(success: true, status: .show, alertType: .toast) called
```

Pairing them makes a missing `respond` visible at a glance.

The "done" badge appears as soon as **any** `navigation` or `coupon` request arrives, since receiving one proves the channel works.

---

## Next

[Mission 7 — Customize the UI ▶](mission-07-ui-customization.md) — including the "hide the built-in overlay and draw your own" mode, which depends entirely on the requests you just wired up.

---

[◀ Mission 5](mission-05-pip.md) · [Docs home](../README.md) · Next: [Mission 7 ▶](mission-07-ui-customization.md)
