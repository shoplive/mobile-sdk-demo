# Mission 5 — Keep Watching in PIP

[◀ Mission 4](mission-04-embed-in-your-screen.md) · [Docs home](../README.md) · Next: [Mission 6 — Events, products, coupons ▶](mission-06-events-products-coupons.md)

> **Guide cross-reference:** [Mission 5 · Applying PIP](https://sdk.shoplive.cloud/#m5) · [PlayerConfiguration fields](https://sdk.shoplive.cloud/#f-playerconfig)
>
> **Source:** [`ShopliveIntegration/PipOptions.swift`](../iOS/ShopliveIntegration/PipOptions.swift) · [`ShoplivePipPresets.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShoplivePipPresets.kt)
>
> **In the app:** card ⑤ — *"Keep watching in PIP"*. During playback, tap a product and the stream continues in a small window.

---

## What you're building

Playback that survives the user going somewhere else — a product page, another screen, or another app. In live commerce this is the difference between "watched and bought" and "left and never came back".

**Checkpoint:** the small window persists, and tapping it returns you to full screen without interrupting playback.

---

## Two kinds of PIP, and they behave differently

| | **in-app PIP** | **OS PIP** |
|---|---|---|
| Who owns it | The SDK — a floating window above your app window | The system (`Activity.enterPictureInPictureMode()` on Android) |
| Triggered by | You: `enterPictureInPicture()` | Automatically when the app backgrounds, if `pip.isOSPipEnabled` |
| Works with full screen | Yes | Yes |
| Works with embedded view | Yes | **No** |
| Scope | Within your app | Over the home screen and other apps |

**Why OS PIP can't work with the embedded view:** OS PIP shrinks the *entire host Activity*. That has no meaning for a view sitting inside your layout. So setting `isOSPipEnabled = true` on an embedded view has no effect.

---

## Configuration

### iOS

```swift
static func configuration(position: ShoplivePipPosition = .bottomRight,
                          scale: CGFloat = 0.4,
                          enableOSPip: Bool = true) -> ShoplivePlayerConfiguration {
    var config = ShoplivePlayerConfiguration()
    config.pip.isInAppPipEnabled = true
    config.pip.defaultPosition   = position
    config.pip.scale             = scale        // fraction of window width, 0...1
    config.pip.isOSPipEnabled    = enableOSPip
    return config
}
```

### Android

```kotlin
ShoplivePlayerConfiguration.PipOptions(
    isInAppPipEnabled = true,
    isOSPipEnabled = true,
    backPressEntersPip = true,               // Android only — default false, needs isInAppPipEnabled
    defaultPosition = ShoplivePipPosition.BOTTOM_RIGHT,
    scale = 0.4f,
    aspectRatio = ShoplivePipRatio.AUTO,     // Android only — default from 3.0.7
    padding = ShopliveInsets.all(12),        // or ShopliveInsets(left, top, right, bottom)
)
```

**The defaults already work.** `ShoplivePlayerConfiguration.PipOptions()` with nothing specified gives you in-app + OS PIP both on, bottom-right, at 40% of the screen, in the shape of the broadcast video (Android 3.0.7+). You only touch this to change the look.

> **One default worth overriding:** `pip.padding` defaults to 0, which places the PIP window flush against the right and bottom edges, over the home indicator area. Set a padding to inset it; the iOS demo uses `12`.

---

## Control — identical for full screen and embedded

```swift
// iOS — ShoplivePlayerControlling, so this works for both the VC and the View
static func enter(_ player: ShoplivePlayerControlling) { player.enterPictureInPicture() }
static func exit (_ player: ShoplivePlayerControlling) { player.exitPictureInPicture() }
static func toggle(_ player: ShoplivePlayerControlling) {
    player.isInPictureInPicture ? exit(player) : enter(player)
}
```

```kotlin
// Android — same idea, via the shared handle
ShoplivePlayerSession.enterPictureInPicture()
ShoplivePlayerSession.exitPictureInPicture()
```

### You do not designate a target view

`enterPictureInPicture()` promotes the SDK's own internal render surface. There is no view reference, container, or frame to pass.

### Promotion requires four conditions

1. Playback is active (a render surface exists)
2. `pip.isInAppPipEnabled == true`
3. The window to attach to resolves successfully
4. **No other instance is already floating** — only one in-app PIP can exist at a time, and an existing one is not evicted for you (ownership is checked)

If any condition fails, the call is **ignored with no error**. Confirm success by reading `isInPictureInPicture` or by waiting for `stateChanged(.inAppPIP)`.

---

## Automatic PIP on navigation

The most common real trigger isn't a button — it's the user tapping a product.

```swift
config.navigation.actionOnNavigation = .pip
```

```kotlin
navigation = ShoplivePlayerConfiguration.NavigationOptions(
    actionOnNavigation = ShopliveNavigationAction.PIP,
)
```

With `.pip`, the SDK performs `enterPictureInPicture()` internally when a product tap navigates away. **That is the behavior card ⑤ demonstrates** — "tap a product → small window" is this one field, not app code.

---

## PIP when the view leaves the screen is your app's call

There is no option that enters PIP automatically when the player view leaves the screen. If you want that behavior, watch scroll position or lifecycle and call `enterPictureInPicture()` yourself.

Make the call **while the view is still attached to a window.** Once the view's window is `nil`, there is no window to attach the floating container to, and promotion can't succeed.

In the Android demo's feed, the **⤡ PIP** button makes this same call.

---

## ⚠️ iOS: the full-screen host must step out of the way

**What happens:** on promotion to PIP, the render surface moves to a floating container over the app window. **The original full-screen view is left with nothing in it.** Leave that view visible and the user sees the entire screen covered in black with a small PIP window floating on top.

**What to do, as implemented in [`PlayerHostOverlay.swift`](../iOS/ShopliveOnboardingDemo/Screens/PlayerHostOverlay.swift):**

1. **Present the host as `.overFullScreen`, not `.fullScreen`.** `.fullScreen` detaches the presenter's view from the hierarchy, so hiding your host reveals nothing behind it.
2. **Hide the host when PIP is entered:**

```swift
// In your delegate:
case .stateChanged(let state):
    onPipStateChanged?(state == .inAppPIP)

// In the host:
func setPipPresentation(_ isPip: Bool) { /* hide/show the host */ }
```

Now the screen behind — the mission list in the demo — is visible under the floating PIP window.

3. **Check `isInPictureInPicture` for the return trip.** While PIP is active, the demo polls it every 0.5 s and shows the host again once it becomes `false`.

Use `stateChanged` for PIP and session-end transitions, and `playback(started / rendering)` to detect that playback has begun. For related symptoms, see [Troubleshooting](troubleshooting.md).

---

## Platform-specific fields

Some PIP fields exist on one platform only. Reaching for the wrong one is a compile error, so check here first.

| Field | iOS | Android |
|---|---|---|
| `isInAppPipEnabled`, `isOSPipEnabled`, `defaultPosition`, `scale` | ✅ | ✅ |
| `padding` | ✅ `UIEdgeInsets` | ✅ `ShopliveInsets` |
| `floatingOffset`, `fixedWidth` | ✅ | ✗ |
| `backPressEntersPip`, `aspectRatio` | ✗ | ✅ |

Full list: [Platform Differences](platform-differences.md).

---

## Platform notes

**iOS**

- OS PIP for WebRTC campaigns uses **iOS 15+ only** APIs. The demo's deployment target is 15.0, so it's covered — check yours if you support iOS 14.
- Set `pip.isOSPipEnabled = false` to skip OS PIP.

**Android**

- Back closes the player by default. `backPressEntersPip = true` (with `isInAppPipEnabled` on) keeps it playing in PIP instead. This option was formerly named `enterOSPipOnBackPressed`.

---

## How the demo runs this mission

Card ⑤ starts full-screen playback with the Options tab's PIP settings applied. Because `actionOnNavigation` defaults to PIP behavior in the demo config, tapping a product in the overlay both opens the product detail screen and shrinks the player.

The "done" badge lights up on `stateChanged(.inAppPIP)` / `IN_APP_PIP` — one of the two missions not gated on `playback(started)`.

**Worth trying:** in the Options tab, set `pip.padding` to 0 and replay to see the window sit against the screen edge, then set `pip.scale` very small and replay. Both are one-field changes with a visible effect.

---

[◀ Mission 4](mission-04-embed-in-your-screen.md) · [Docs home](../README.md) · Next: [Mission 6 ▶](mission-06-events-products-coupons.md)
