# Mission 7 — Customize the UI

[◀ Mission 6](mission-06-events-products-coupons.md) · [Docs home](../README.md) · Next: [Mission 8 — Go live ▶](mission-08-go-live.md)

> **Guide cross-reference:** [Mission 7 · UI customization & positioning](https://sdk.shoplive.cloud/#m7) · [PlayerConfiguration fields](https://sdk.shoplive.cloud/#f-playerconfig) · [PlayOptions fields](https://sdk.shoplive.cloud/#f-playoptions) · [Items you configure](https://sdk.shoplive.cloud/#customer-config)
>
> **Source:** [`ShopliveIntegration/PlayerConfigurationFactory.swift`](../iOS/ShopliveIntegration/PlayerConfigurationFactory.swift) · [`ShoplivePlayerPresets.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShoplivePlayerPresets.kt)
>
> **In the app:** card ⑦ — *"Customize the UI"*. Opens the Options tab automatically. Change colors and the overlay, then replay.

---

## What you're building

Making the player look like *your* product — brand colors, fonts, loading indicator — and, if you need to go further, hiding the built-in overlay entirely and drawing your own UI from delegate data.

**Checkpoint:** your color is applied, and events still arrive when the overlay is hidden.

---

## First: three groups of settings

Before touching any field, know which of the three groups it belongs to. If you changed a value and nothing happened, check this first.

| | `ShoplivePlayerConfiguration` | `ShoplivePlayOptions` | Runtime properties |
|---|---|---|---|
| What it is | Policy for a playback session | Values for one `play`/`start` call | Live handle properties |
| Set it | Before playback starts | At each play call | Any time during playback |
| Change it mid-playback? | iOS: **replay to apply** · Android 3.0.6+: **yes, by field** (see below) | n/a | **Yes** |
| Examples | PIP, sound, colors, overlay mode, navigation | `referrer`, `keepWindowStateOnPlayExecuted` | `isMuted`, `resizeMode`, `overlayUI` (iOS) |

**On iOS, set the configuration before playback starts.** To see a different configuration, **replay** with a new one.

**On Android 3.0.6 and later, you can change the configuration during playback.** When each field applies:

| Applies at once | Applies from the next playback |
|---|---|
| `pip`, `sound.mixWithOthers`, `appearance`, `navigation` | `sound.muteOnStart`, `overlay.ui`, `customParameters` |

Replaying works for every field on both platforms, which is what the Android demo's **"Replay with these options"** button in the Options tab does.

Every field has a working default, so `ShoplivePlayerConfiguration()` alone plays correctly and you override only what you care about.

---

## Approach ① — Standard appearance options

The usual case. Swap in your brand color and fonts, keep everything else.

### iOS

```swift
static func branded(indicatorColor: UIColor,
                    chatInputFont: UIFont? = nil,
                    chatSendButtonFont: UIFont? = nil) -> ShoplivePlayerConfiguration {
    var config = ShoplivePlayerConfiguration()
    config.appearance.indicatorColor      = indicatorColor
    config.appearance.chatInputFont       = chatInputFont
    config.appearance.chatSendButtonFont  = chatSendButtonFont
    return config
}
```

### Android

```kotlin
appearance = ShoplivePlayerConfiguration.AppearanceOptions(
    indicatorColor = 0xFFFF2D55.toInt(),
    loadingAnimation = R.drawable.ic_demo_loading,   // null = SDK default
    isStatusBarVisible = true,
    chatInputTypeface = Typeface.DEFAULT_BOLD,       // null = SDK default
    // false makes the SDK apply FLAG_SECURE — screenshots and mirroring go black
    allowScreenCapture = true,
)
```

### `allowScreenCapture`

The default is `true` (capture allowed). Setting it to `false` blocks screen capture — on Android via `FLAG_SECURE`, on iOS via the SDK's capture guard. If your content must not be captured, set it explicitly and test it on a real device.

### Appearance fields differ by platform

| Field | iOS | Android |
|---|---|---|
| `indicatorColor` | ✅ | ✅ |
| `allowScreenCapture` | ✅ | ✅ |
| `chatInputFont` / `chatInputTypeface` | ✅ `UIFont` | ✅ `Typeface` |
| `chatSendButtonFont` | ✅ | ✗ |
| `resizeMode` | ✅ (under `appearance`, default `.default`) | ✅ (runtime property, default `ShopliveResizeMode.DEFAULT`) |
| `loadingAnimation` | ✗ | ✅ (`@DrawableRes`) |
| `isStatusBarVisible` | ✗ | ✅ |

Full list: [Platform Differences](platform-differences.md).

---

## Approach ② — Hide the built-in overlay, draw your own

When the standard options aren't enough, you can turn off the SDK's chat/product/coupon UI and build your own from the data your delegate receives.

### iOS

```swift
static func overlayHidden() -> ShoplivePlayerConfiguration {
    var config = ShoplivePlayerConfiguration()
    config.overlay.ui = .hidden
    return config
}
```

### Android

```kotlin
overlay = ShoplivePlayerConfiguration.OverlayOptions(
    ui = ShopliveOverlayUIMode.HIDDEN,
)
```

### The critical detail: `hidden` ≠ torn down

**`.hidden` turns off display only.** The overlay web view stays alive internally, because **it is the command channel**. That's why `navigation`, `coupon`, and `customWebAction` requests keep arriving at your delegate while nothing is drawn.

So you can hide the SDK's chat and render your own, and product taps still reach your app. The web view is released when the session ends.

The recipe:

1. `overlay.ui = .hidden`
2. Handle every request in your delegate ([Mission 6](mission-06-events-products-coupons.md)) — this is now mandatory, not optional, since there's no built-in UI to fall back on
3. Draw your own chat/product/coupon UI from that data
4. Use `send(command:payload:)` to push state back to the overlay

### Toggling the overlay mid-playback

On iOS, `overlayUI` is also a runtime property, so you can flip it during a session:

```swift
static func applyRuntimeOverlay(_ mode: ShopliveOverlayUIMode, to player: ShoplivePlayerControlling) {
    player.overlayUI = mode
}
```

Use configuration for the initial state and keep the runtime property for genuine mid-playback toggles.

> **Android:** set the mode with `overlay.ui` in the configuration and replay; it applies from the next playback. The embedded view always uses `HIDDEN`.

---

## Named presets by usage (iOS)

Rather than assembling policy by hand, the iOS SDK provides two named presets. Using them keeps intent visible at the call site.

```swift
static func fullScreenLive() -> ShoplivePlayerConfiguration {
    ShoplivePlayerConfiguration.default    // equals .init() — everything on
}

static func embeddedPreview() -> ShoplivePlayerConfiguration {
    ShoplivePlayerConfiguration.preview    // PIP off, overlay hidden, muted, fill
}
```

`.default` has the same *value* as `.init()`, but a name at the call site shows what the configuration is for. The demo picks between the two presets by `Usage` in [`DemoConfigBuilder.swift`](../iOS/ShopliveOnboardingDemo/Support/DemoConfigBuilder.swift):

- `MissionListViewController`, deep links, PIP promotion → `.fullScreenLive`
- `FeedDemoViewController` embed → `.embeddedPreview`

Full comparison table in [Mission 4](mission-04-embed-in-your-screen.md#choosing-a-preset-for-the-embedded-slot).

On Android the equivalent is `ShoplivePlayerType.LIVE` / `PREVIEW` in the `type` field, which drives volume-key policy and received stream resolution.

> **Tip:** pick a preset *or* configure field by field, not both — overriding most of a preset's fields loses what the preset is for. When the demo uses `.preview`, it adds only the indicator color and `customParameters`.

---

## The other configuration groups

Everything not covered above, for orientation. Field-level details are in the [API Reference](api-reference.md#shopliveplayerconfiguration).

**`sound`**

| Field | iOS | Android |
|---|---|---|
| `muteOnStart` | ✅ | ✅ |
| `mixWithOthers` | ✅ | ✅ |
| `autoResumeOnCallEnded` | ✅ | ✗ |
| `autoResumeOnFocusGained` | ✗ | ✅ |
| `isVolumeKeyEnabled` | ✗ | ✅ (`null` → follows `type`: LIVE=true, PREVIEW=false) |

**`navigation`**

| Field | Purpose |
|---|---|
| `actionOnNavigation` | What happens to the player when a product tap navigates away — close, or PIP ([Mission 5](mission-05-pip.md)) |
| `shareScheme` | Your app's URL scheme, used by the overlay's share button |
| `closeWhenAppDestroyed` | Android only |

**`customParameters`** — extra query parameters appended to the overlay URL. This is your hook for passing app-specific context (store ID, A/B bucket, membership tier) to your overlay web content.

**`ShoplivePlayOptions`** — the per-playback pair:

| Field | Purpose |
|---|---|
| `referrer` | Traffic source. Essential for deep links — [Mission 2](mission-02-deep-link.md) |
| `keepWindowStateOnPlayExecuted` | Preserve window state across a `play` call |

---

## How the demo runs this mission

Card ⑦ starts playback and **auto-opens the Options tab**, where you can change configuration fields one by one and replay to see the result.

The build path is [`DemoConfigBuilder.makeConfiguration(_:from:)`](../iOS/ShopliveOnboardingDemo/Support/DemoConfigBuilder.swift) on iOS and [`DemoConfigurationFactory.from(options)`](../Android/app/src/main/java/cloud/shoplive/onboarding/demo/DemoConfigurationFactory.kt) on Android. This code belongs to the demo app: it exists to connect the Options tab to every field, and your app doesn't need it. For copy-ready examples, use `branded()` / `overlayHidden()` in [`PlayerConfigurationFactory.swift`](../iOS/ShopliveIntegration/PlayerConfigurationFactory.swift) and [`ShoplivePlayerPresets.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShoplivePlayerPresets.kt).

The "done" badge lights up on `playback(started)` after a replay.

**Worth trying:** set `overlayUI` to hidden and replay. The video keeps playing, the chat disappears — and the Log tab still shows `navigation` and `coupon` requests arriving. That's the "hidden ≠ torn down" rule in action.

---

[◀ Mission 6](mission-06-events-products-coupons.md) · [Docs home](../README.md) · Next: [Mission 8 ▶](mission-08-go-live.md)
