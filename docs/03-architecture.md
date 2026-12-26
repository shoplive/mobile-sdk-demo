# 3. Architecture & the Copy Boundary

[◀ Demo App Tour](02-demo-app-tour.md) · [Docs home](../README.md) · Next: [Mission 1 ▶](mission-01-open-the-player.md)

> **Guide cross-reference:** [Quick start](https://sdk.shoplive.cloud/#quickstart) · [Items you configure](https://sdk.shoplive.cloud/#customer-config)

The demo keeps the code you copy into your app separate from the code that only makes the demo work. This page shows where that line is.

---

## 3.1 Two layers

| Layer | iOS | Android | Copy it? |
|---|---|---|---|
| **Integration** | `iOS/ShopliveIntegration/` | `Android/integration/` | ★ **Yes** — SDK calls only |
| **Harness** | `Screens/` · `Support/` · `App/` | `Android/app/` | No — mission list, log sheet, options, theme, localization |

The integration layer is written to be **read and copied as is**. Comments explain why a call is written the way it is — why the context must be an Activity, when configuration is applied, why `respond` must always be called.

---

## 3.2 iOS: a folder that builds on its own

`ShopliveIntegration/` has **no** dependency on the demo harness, so you can copy the folder into your project and build it. If you change the files here, two checks tell you whether that still holds:

**① Boundary scanner** — fails if a harness symbol (`EventLog`, `DemoTheme`, `L("…")`, …) appears anywhere under `ShopliveIntegration/`:

```bash
cd iOS
python3 scripts/integration_boundary_scanner.py
```

**② A separate build target** — `IntegrationCopyPasteProof` is a framework target whose *only* sources are `ShopliveIntegration/**`, the same as copying the folder into a blank project:

```bash
cd iOS
xcodebuild -project ShopliveOnboardingDemo.xcodeproj -scheme IntegrationCopyPasteProof \
  -destination 'generic/platform=iOS' build
```

### The integration layer has exactly three outward hooks

After you copy it, these are the only places to connect to your app.

| Hook | Default | Purpose |
|---|---|---|
| `shopliveLog(_:_:)` | no-op | Logging. Plug in your own logger, or delete the call sites (each is one line). |
| `DeepLinkRouter.configurationProvider` | `{ .init() }` | Which configuration deep-link playback should use |
| `DeepLinkRouter.delegateProvider` | `{ nil }` | Which delegate receives deep-link playback events |

The demo wires all three in one place — [`App/DemoBootstrap.swift`](../iOS/ShopliveOnboardingDemo/App/DemoBootstrap.swift) — as an example of what your app connects:

```swift
// Route the integration layer's log hook into the developer sheet.
shopliveLog = { kind, message in EventLog.shared.log(kind.demoKind, message) }

// Tell the deep-link router which configuration and delegate to use.
DeepLinkRouter.shared.configurationProvider = { DemoConfigBuilder.makeConfiguration(.fullScreenLive) }
DeepLinkRouter.shared.delegateProvider     = { DemoPlayerDelegate.shared }
```

Logging goes through a single function so that the copied files do not refer to the demo's own logger.

---

## 3.3 Android: a separate Gradle module

| Module | Role |
|---|---|
| `Android/integration/` | ★ The integration layer. SDK calls only, no dependency on `:app`. KDoc on each file explains the *why*. |
| `Android/app/` | Compose screens, developer sheet, theme, credential storage, options state, log buffer, mission progress |

Dependencies flow `:app → :integration` only, so the module builds without the demo. Logging goes through one hook, `shopliveLog`.

The demo does not use a DI framework: `DemoContainer` in [`DemoApplication.kt`](../Android/app/src/main/java/cloud/shoplive/onboarding/DemoApplication.kt) is a small service locator, so the code fits whether or not you use Hilt or Koin.

---

## 3.4 Mission → file map

The 📄 path printed on each card in the app is this table. Tap a card to see the behavior, then open the file to see what produced it.

| # | Mission | iOS | Android |
|---|---|---|---|
| — | Initialize (once per app) | [`ShopliveBootstrap.swift`](../iOS/ShopliveIntegration/ShopliveBootstrap.swift) | [`ShopliveInitializer.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShopliveInitializer.kt) |
| 1 | [Open the player](mission-01-open-the-player.md) | [`PlayerLauncher.swift`](../iOS/ShopliveIntegration/PlayerLauncher.swift) | [`ShoplivePlayerLauncher.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShoplivePlayerLauncher.kt) |
| 2 | [Open from a deep link](mission-02-deep-link.md) | [`DeepLinkRouter.swift`](../iOS/ShopliveIntegration/DeepLinkRouter.swift) + [`SceneDelegate.swift`](../iOS/ShopliveOnboardingDemo/App/SceneDelegate.swift) | [`ShopliveDeepLinkRouter.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShopliveDeepLinkRouter.kt) + [`SchemeActivity.kt`](../Android/app/src/main/java/cloud/shoplive/onboarding/SchemeActivity.kt) |
| 3 | [Connect member info](mission-03-user-identity.md) | [`UserSetup.swift`](../iOS/ShopliveIntegration/UserSetup.swift) | [`ShopliveUserSetup.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShopliveUserSetup.kt) |
| 4 | [Embed in your screen](mission-04-embed-in-your-screen.md) | [`EmbeddedPlayerView.swift`](../iOS/ShopliveIntegration/EmbeddedPlayerView.swift) | [`ShopliveEmbeddedPlayer.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShopliveEmbeddedPlayer.kt) |
| 5 | [Keep watching in PIP](mission-05-pip.md) | [`PipOptions.swift`](../iOS/ShopliveIntegration/PipOptions.swift) | [`ShoplivePipPresets.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShoplivePipPresets.kt) |
| 6 | [Events · products · coupons](mission-06-events-products-coupons.md) | [`DemoPlayerDelegate.swift`](../iOS/ShopliveIntegration/DemoPlayerDelegate.swift) | [`ShoplivePlayerEventLogger.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShoplivePlayerEventLogger.kt) |
| 7 | [Customize the UI](mission-07-ui-customization.md) | [`PlayerConfigurationFactory.swift`](../iOS/ShopliveIntegration/PlayerConfigurationFactory.swift) | [`ShoplivePlayerPresets.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShoplivePlayerPresets.kt) |
| 8 | [Go live](mission-08-go-live.md) | [`StudioLauncher.swift`](../iOS/ShopliveIntegration/StudioLauncher.swift) | [`ShopliveStudioLauncher.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShopliveStudioLauncher.kt) |
| — | Runtime control handle | (`ShoplivePlayerControlling` directly) | [`ShoplivePlayerSession.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShoplivePlayerSession.kt) |
| — | Log hook / enum labels | [`ShopliveLog.swift`](../iOS/ShopliveIntegration/ShopliveLog.swift) · [`ShopliveLabels.swift`](../iOS/ShopliveIntegration/ShopliveLabels.swift) | [`ShopliveLog.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShopliveLog.kt) · [`ShopliveEventLabels.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShopliveEventLabels.kt) |

---

## 3.5 Three mental models to carry into the missions

Most integration questions come back to one of these three.

### ① Configuration vs. play options vs. runtime properties

Three different lifetimes, three different places to set things.

| | `ShoplivePlayerConfiguration` | `ShoplivePlayOptions` | Runtime properties |
|---|---|---|---|
| Scope | Policy for a playback session | One single `play` / `start` call | Right now, mid-playback |
| Can it change during playback? | iOS: no, set it before playback starts. Android 3.0.6+: partly (see below) | n/a | Yes |
| Examples | PIP policy, sound policy, colors, overlay mode, navigation behavior | `referrer`, `keepWindowStateOnPlayExecuted` | `isMuted`, `resizeMode`, `overlayUI` |

On Android 3.0.6+, `pip`, `mixWithOthers`, `appearance` and `navigation` can be changed during playback and apply at once, while `muteOnStart`, `overlay.ui` and `customParameters` apply from the next playback.

Put per-playback values such as `referrer` in the play options, not in the configuration. To apply a whole new configuration, start playback again; the demo's Options tab has a **"Play again with these options"** button for this.

### ② Events vs. requests

The delegate has exactly two methods:

- **Event** (`didReceive` / `onEvent`) — a notification. Handle what you care about, ignore the rest.
- **Request** (`didRequest` / `onRequest`) — the SDK is **asking you something**. `coupon` and `customWebAction` hand you a `respond` callback, and the overlay popup stays open until you call it. **Always respond**, also when the answer is a failure.

Always handle `navigation`: your app opens the product page when the viewer taps a product.

### ③ Full-screen and embedded share one control contract

`ShoplivePlayerViewController` / `ShoplivePlayer` (full screen) and `ShoplivePlayerView` (embedded) both implement `ShoplivePlayerControlling`. Mute, resize, reload, `send()`, and PIP enter/exit are **identical code** on either path. Only present/dismiss/close differ.

This is why you can write your player-control code once, and why [`ShoplivePlayerSession.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShoplivePlayerSession.kt) stores the handle as the shared interface type rather than a concrete class.

---

## 3.6 One more thing: `@unknown default` on iOS

The iOS SDK is built with `BUILD_LIBRARY_FOR_DISTRIBUTION=YES`, so its public enums are **resilient**: a later version may add cases. Switching over `ShoplivePlayerEvent`, `ShoplivePlayerRequest`, `ShopliveStreamerEvent`, or `ShoplivePlayerState` without `@unknown default` produces a warning today and an **error** under the Swift 6 language mode — even if you list every case that currently exists.

Every switch in `ShopliveIntegration/` includes it. For `ShoplivePlayerRequest`, log the unknown case so that a new request type does not go unanswered after an SDK update.

In Kotlin, `when` over a `sealed` hierarchy is exhaustive at compile time, so the compiler points out a newly added case.

---

[◀ Demo App Tour](02-demo-app-tour.md) · [Docs home](../README.md) · Next: [Mission 1 ▶](mission-01-open-the-player.md)
