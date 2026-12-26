# 2. Demo App Tour

[◀ Getting Started](01-getting-started.md) · [Docs home](../README.md) · Next: [Architecture & Copy Boundary ▶](03-architecture.md)

> **Guide cross-reference:** [Screen terminology](https://sdk.shoplive.cloud/#screens) · [Player screen](https://sdk.shoplive.cloud/#screens-player) · [Studio screen](https://sdk.shoplive.cloud/#screens-streamer) · [Checking things with the demo app](https://sdk.shoplive.cloud/#demo)

Each of the eight cards in the demo app runs one real SDK feature and names the source file behind it. This page explains the screens.

---

## 2.1 The five screens

The iOS and Android apps have the same screens. The short names (S1, S2, S3, V1, V2) also appear in source comments.

| | Screen | Who draws it | iOS | Android |
|---|---|---|---|---|
| **S1** | Start — pick a mode, enter keys | Demo app | [`StartViewController.swift`](../iOS/ShopliveOnboardingDemo/Screens/StartViewController.swift) | [`StartScreen.kt`](../Android/app/src/main/java/cloud/shoplive/onboarding/ui/start/StartScreen.kt) |
| **S2** | Mission list — 8 cards | Demo app | [`MissionListViewController.swift`](../iOS/ShopliveOnboardingDemo/Screens/MissionListViewController.swift) | [`MissionListScreen.kt`](../Android/app/src/main/java/cloud/shoplive/onboarding/ui/missions/MissionListScreen.kt) |
| **S3** | Player / studio | **The SDK** | + [`PlayerHostOverlay.swift`](../iOS/ShopliveOnboardingDemo/Screens/PlayerHostOverlay.swift) | SDK Activity |
| **S3′** | Home feed (embedded player) | Demo app | [`FeedDemoViewController.swift`](../iOS/ShopliveOnboardingDemo/Screens/FeedDemoViewController.swift) | [`FeedScreen.kt`](../Android/app/src/main/java/cloud/shoplive/onboarding/ui/feed/FeedScreen.kt) |
| **V1** | Developer sheet — Log / Options | Demo app | [`DevSheetViewController.swift`](../iOS/ShopliveOnboardingDemo/Screens/DevSheetViewController.swift) | [`DevSheet.kt`](../Android/app/src/main/java/cloud/shoplive/onboarding/ui/devtools/DevSheet.kt) |
| **V2** | Product detail | Demo app | [`ProductDetailViewController.swift`](../iOS/ShopliveOnboardingDemo/Screens/ProductDetailViewController.swift) | [`ProductDetailScreen.kt`](../Android/app/src/main/java/cloud/shoplive/onboarding/ui/product/ProductDetailScreen.kt) |

**Note the line between S2 and S3.** Everything up to the mission list stands in for your app. The moment playback starts, the screen belongs to the SDK — it renders the video, the chat, the LIVE badge, the product banner, the share and PIP buttons, and the close button. You do not build any of that.

---

## 2.2 S1 — two modes

| Mode | What it does |
|---|---|
| **Take a tour** | Uses the keys you filled in for the project. No typing on the device. |
| **Use my account** | You type — or scan from a QR code — your own `accessKey` + `campaignKey` (and optionally a stream token and a User JWT). |

On relaunch the app skips S1 and re-enters the last mode used, so you don't retype keys every run.

The start screen's header carries the **English / 한국어 / 日本語** language selector on all three apps. See [§2.6](#26-localization).

### QR code input

"Use my account" → **Scan a QR code** fills the form from a credentials QR code. The QR holds
a URL; only its query is read, and the rules are identical on iOS, Android and Flutter:

```
https://<any host>/<any path>?ak=<accessKey>&ck=<campaignKey>&title=<label>&st=<streamToken>&userjwt=<JWT>
```

| Key | Fills |
|---|---|
| `ak` + `ck` | accessKey + campaignKey — **only as a pair** |
| `title` | the confirmation message only |
| `userjwt` | User JWT (Mission 3) |
| `st` | Stream token (Mission 8) |

Nothing is saved or initialized until "Validate and start". A QR without usable values keeps the camera open and says
why. Parsers: [`QrCredentials.swift`](../iOS/ShopliveOnboardingDemo/Support/QrCredentials.swift) ·
[`QrCredentials.kt`](../Android/app/src/main/java/cloud/shoplive/onboarding/data/QrCredentials.kt) ·
[`qr_credentials.dart`](../Flutter/lib/demo/data/qr_credentials.dart). QR input is a convenience of the demo app, not
part of the integration code you copy.

---

## 2.3 S2 — the mission list

Each card shows four things:

```
┌────────────────────────────────────────────────┐
│ ①  Open the player                    ✔ done   │
│     Tap to open a full-screen live stream.     │
│     ✅ Plays within 2–3s · chat and LIVE badge │
│     📄 ShopliveIntegration/PlayerLauncher.swift│
└────────────────────────────────────────────────┘
```

1. **Number and title** — the number is the same Mission number used in [the integration guide](https://sdk.shoplive.cloud/#m1) and in these docs.
2. **What it does.**
3. **Checkpoint** — what you should see if it worked.
4. **📄 Source path** — the file that produced the behavior. Open that file to see the SDK calls. The list is defined in [`MissionCatalog.swift`](../iOS/ShopliveOnboardingDemo/Support/MissionCatalog.swift) and [`Missions.kt`](../Android/app/src/main/java/cloud/shoplive/onboarding/data/Missions.kt).

**Tapping a card runs the mission immediately.** There is no detail screen in between.

### The "done" badge

The badge appears when an SDK event confirms that the feature ran:

| Event | Marks complete |
|---|---|
| `playback(started)` — playback reached the first frame | Missions 1, 2, 3, 4, 7 |
| `stateChanged(.inAppPIP)` / `IN_APP_PIP` | Mission 5 |
| A `navigation` or `coupon` **request** arrived | Mission 6 |
| `StreamerEvent.stateChanged(LIVE)` | Mission 8 |

Implementation: [`MissionProgress`](../Android/app/src/main/java/cloud/shoplive/onboarding/data/MissionProgress.kt) on Android, the `MissionProgress` class in [`MissionCatalog.swift`](../iOS/ShopliveOnboardingDemo/Support/MissionCatalog.swift) on iOS.

> **In your own app:** use `playback(started / rendering)` to detect that playback has begun, and `stateChanged` for PIP and session-end transitions. More in [Troubleshooting](troubleshooting.md).

---

## 2.4 V1 — the developer sheet

Open it with the **⌗** button. Two tabs:

**Log tab.** Every SDK interaction, in order, tagged by direction:

| Tag | Meaning |
|---|---|
| `→SDK` | Your app called the SDK |
| `EVENT` | The SDK notified you (`didReceive` / `onEvent`) |
| `REQUEST` | The SDK asked you something and **needs a response** |
| `ERROR` | An error |

Reading a session from top to bottom in this tab is the fastest way to understand the SDK's event model. The log is in **English only**, so it matches the API names and you can paste it into a support request.

**Options tab.** Controls for the fields of `ShoplivePlayerConfiguration`, plus the runtime-only controls. The **"Play again with these options"** button starts a new playback with the configuration you chose.

Runtime controls (`isMuted`, `resizeMode`, `overlayUI`, `reload()`, `send()`, PIP enter/exit) act on the **live player handle**, not on configuration. Android keeps that handle in [`ShoplivePlayerSession.kt`](../Android/integration/src/main/java/cloud/shoplive/onboarding/integration/ShoplivePlayerSession.kt); full-screen and embedded players implement the *same* `ShoplivePlayerControlling` contract, so one object covers both.

> **Opening the sheet during full-screen playback.** On Android the player is an SDK-owned Activity, so the demo's bottom sheet sits behind it. Logs keep accumulating; read them after coming back. On iOS the demo hosts the player as a child view controller, so it can put its own controls on top — see [§2.5](#25-the-ios-player-host).

---

## 2.5 The iOS player host

On iOS the demo doesn't present `ShoplivePlayerViewController` directly. It wraps it in `PlayerHostViewController` ([`PlayerHostOverlay.swift`](../iOS/ShopliveOnboardingDemo/Screens/PlayerHostOverlay.swift)) and adds two sibling buttons: **‹ List** and **⌗ Developer**.

Both are useful patterns for your own app:

1. **An exit button your app owns.** The SDK's close button is part of the overlay, which loads together with the campaign. A button in the host lets the viewer leave at any time, including when a stream is unavailable. The host's subviews are ordered `[player.view, controls]`, so the controls always receive touches first.
2. **PIP hand-off.** When the player promotes to in-app PIP, the render surface moves to a floating container over the app window and the original full-screen view is left empty. So the host is presented `.overFullScreen` and hides itself on `stateChanged(.inAppPIP)`, which reveals the screen behind it. See [Mission 5](mission-05-pip.md).

---

## 2.6 Localization

Both apps ship **English (default) · 한국어 · 日本語**.

| | iOS | Android |
|---|---|---|
| Files | `Resources/{en,ko,ja}.lproj/Localizable.strings` | `values/`, `values-ko/`, `values-ja/` |
| Lookup | `L("key")` — [`DemoStrings.swift`](../iOS/ShopliveOnboardingDemo/Support/DemoStrings.swift) | `stringResource(R.string.…)` |
| Language selection | An in-app segmented control, persisted; see [`DemoStrings.swift`](../iOS/ShopliveOnboardingDemo/Support/DemoStrings.swift) | An in-app segmented control, persisted; see [`LocaleSetting.kt`](../Android/app/src/main/java/cloud/shoplive/onboarding/data/LocaleSetting.kt) |

The language is chosen inside the app and does not follow the device language, so you can see all three on one device. The Flutter demo works the same way.

**What the in-app setting does not change:**

- **Anything the SDK draws.** The text of the player overlay and the studio comes from the SDK and the server, so your app UI can be in English while the chat UI shows the device language.
- **The developer log**, which is always in English.

---

## 2.7 Suggested walkthrough order

If you're new to the SDK, this order works well:

1. **Mission 1** — see playback work, and how few lines it takes.
2. **Mission 6** with the Log tab open — this is where the event model becomes clear.
3. **Mission 3** — decide which authentication approach your app will use.
4. **Mission 4** — decide whether you need the embedded player, which changes your layout work substantially.
5. **Missions 2, 5, 7** — polish: entry points, background viewing, branding.
6. **Mission 8** — only if your product broadcasts.

---

[◀ Getting Started](01-getting-started.md) · [Docs home](../README.md) · Next: [Architecture & Copy Boundary ▶](03-architecture.md)
