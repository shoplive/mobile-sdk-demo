# 1. Getting Started

[◀ Docs home](../README.md) · Next: [Demo App Tour ▶](02-demo-app-tour.md)

> **Official integration guide:** [ShopLive SDK v3 Integration Guide](https://sdk.shoplive.cloud/)
> Relevant sections for this page: [Overview & requirements](https://sdk.shoplive.cloud/#overview) · [Install](https://sdk.shoplive.cloud/#install) · [Quick start](https://sdk.shoplive.cloud/#quickstart)

This page gets the iOS and Android demo apps running on your machine, then shows you the smallest possible integration — the three lines that produce a playing live stream. For the Flutter demo, see [Flutter/README.md](../Flutter/README.md).

---

## 1.1 What you need before you start

You need three values. All of them are issued with your ShopLive account; your ShopLive contact can help.

| Value | Required for | Where it goes |
|---|---|---|
| **accessKey** | Everything | `Shoplive.initialize(...)`, once per app launch |
| **campaignKey** | Playing a specific broadcast | Every `start` / `play` call |
| **streamToken** | Broadcasting only (Mission 8) | `Shoplive.setStreamToken(...)` |

Neither platform needs repository credentials: iOS pulls the SDK through SPM from a public GitHub repository, Android from the public Maven repository at `https://sdk.shoplive.cloud/maven-repo`.

> **Tip:** You can complete Missions 1–7 with just `accessKey` + `campaignKey`. Mission 8 shows a notice until a `streamToken` is present: going live is available after your ShopLive account is issued.

---

## 1.2 Requirements

| | iOS | Android |
|---|---|---|
| Toolchain | Xcode 26+ | AGP 8.10.1 · Kotlin 2.0.21 · Java 17 |
| Minimum OS — **SDK requirement** | iOS 15.0 (WebRTC OS PIP uses iOS 15+ APIs) | **API 23** (transitive `shoplive-android-webrtc` declares `minSdk 23`) |
| Minimum OS — *this demo's setting* | iOS 15.0 | `minSdk 24` · `compileSdk 36` |
| SDK delivery | Swift Package Manager — `github.com/shoplive/shoplive-sdk-ios` `3.0.6` | Public Maven (`sdk.shoplive.cloud`) — `cloud.shoplive:shoplive-player-sdk` / `-streamer-sdk` `3.0.8` |
| UI framework in the demo | UIKit | Jetpack Compose + Material 3 |

> **Android: set `minSdk` to 23 or higher,** whichever artifact you use. With a lower value the manifest merge stops with `minSdkVersion 21 cannot be smaller than version 23 declared in library [org.webrtc]`. App size, build time and dependency details: [README § Cost of integration](../README.md#cost-of-integration--app-size-minimum-os-build-dependencies).

> iOS and Android have their own version numbers (iOS `3.0.6`, Android `3.0.8` here), and some fields exist on one platform only — see [Platform Differences](platform-differences.md).

---

## 1.3 Run the iOS demo

```bash
cd iOS
open ShopliveOnboardingDemo.xcodeproj
```

**Xcode is the only thing you need.** Xcode downloads the SDK through Swift Package Manager on the first build, so you
need network access once. `ShopliveOnboardingDemo.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`
pins the exact revision.

**Credentials** live in [`iOS/ShopliveOnboardingDemo/Support/DemoCredentials.swift`](../iOS/ShopliveOnboardingDemo/Support/DemoCredentials.swift):

```swift
enum DemoDefaults {
    static let accessKey   = "…"   // your access key
    static let campaignKey = "…"   // a campaign that is currently on air
}
```

They are empty in the demo. Fill in your own keys to use "Take a tour", or type them on the start screen ("Use my account") instead of editing the file. Values you type stay on the device (access/campaign keys in `UserDefaults`, the stream token in the Keychain) and are used only to call the SDK.

> **The demo does not include a stream token.** A stream token grants **broadcast permission**, so keep yours out of source control. Missions 1–7 need only an access key and a campaign key; Mission 8 is available after your ShopLive account is issued — enter its keys and stream token on the start screen. The access and campaign keys are identifiers rather than secrets.

**Code signing:** simulator builds need no signing setup. To run on a device, select your own team in Signing & Capabilities and replace the bundle ID `cloud.shoplive.onboarding.demo` with your own.

### What the SDK contains

The demo adds the SDK with Swift Package Manager, the same way your app will:

```
https://github.com/shoplive/shoplive-sdk-ios
```

**You add up to two products.** The other three frameworks come with them:

| xcframework | What it is | You add it |
|---|---|---|
| `ShoplivePlayerSDK` | Watching — HLS/WebRTC engines, automatic failover, PIP, overlay | ✅ |
| `ShopliveStreamerSDK` | Broadcasting — the entire studio UI | ✅ |
| `ShopliveCore` | Shared layer — auth, configuration, user, errors | comes along |
| `ShopLiveWebRTCHelperSDK` | Used by Player/Streamer | comes along |
| `WebRTC` | `rtc-ios` 1.0.26 binary | comes along |

You do not `import ShopliveCore` either — the Player and Streamer modules re-export it, so
`import ShoplivePlayerSDK` alone puts `Shoplive.*` in scope.

The dependency is registered in the Xcode project itself (Package Dependencies, pinned to
**Exact 3.0.6**), and Xcode embeds the five xcframeworks into the app bundle automatically. In your own
project you can choose a looser version rule if you want updates automatically.

---

## 1.4 Run the Android demo

Clone and build — the SDK comes from a **public** Maven repository, so there is nothing to configure first:

```bash
cd Android
./gradlew :app:assembleDebug
```

To use "Take a tour", copy the sample properties file and fill in your keys:

```bash
cp local.properties.sample local.properties
```

```properties
sdk.dir=/Users/<you>/Library/Android/sdk

# Keys for "Take a tour" mode
shoplive.demo.accessKey=
shoplive.demo.campaignKey=
```

`local.properties` is git-ignored, so nothing you put there gets committed. For CI, the same values can come from environment variables — `SHOPLIVE_DEMO_ACCESS_KEY`, `SHOPLIVE_DEMO_CAMPAIGN_KEY`. Resolution order is `local.properties` → `gradle.properties` → environment.

If the keys are blank, enter them on the start screen with "Use my account" instead.

### Gradle setup for your own project

**Repository** — in `settings.gradle.kts` (the modern location). The SDK is published as AAR + POM to
`https://sdk.shoplive.cloud/maven-repo` (release notes:
[shoplive/shoplive-sdk-android](https://github.com/shoplive/shoplive-sdk-android)). It is public, so no `credentials { }` block is needed:

```kotlin
dependencyResolutionManagement {
    repositories {
        google()
        maven {
            url = uri("https://sdk.shoplive.cloud/maven-repo")
            content { includeGroup("cloud.shoplive") }   // optional: only cloud.shoplive is looked up here
        }
        mavenCentral()
    }
}
```

The older Groovy `allprojects { repositories { … } }` form in the root `build.gradle` works exactly the same way if that's what your project uses.

> Keep `mavenCentral()`: the SDK's POMs depend on `kotlin-stdlib`, `kotlinx-coroutines-android`, `appcompat`,
> `material`, `lifecycle-runtime-ktx` and `gson`.

**Dependencies** — in your app module:

```kotlin
dependencies {
    implementation("cloud.shoplive:shoplive-player-sdk:3.0.8")     // watching
    implementation("cloud.shoplive:shoplive-streamer-sdk:3.0.8")   // broadcasting
}
```

- Watching only → `shoplive-player-sdk`
- Broadcasting only → `shoplive-streamer-sdk`
- Both → declare both, at the same version

You never declare `core`, `android-webrtc`, or `rootencoder` — all three are POM transitives, and overlaps between Player and Streamer are de-duplicated by version. Per-artifact sizes: [Android/README.md](../Android/README.md).

This demo declares them the same way, as plain coordinates in [`Android/integration/build.gradle.kts`](../Android/integration/build.gradle.kts) and [`Android/app/build.gradle.kts`](../Android/app/build.gradle.kts).

> **The SDK needs compileSdk 36.** The player's HLS engine is AndroidX Media3 (resolves to 1.10.1), which requires compileSdk 36 / AGP 8.10+. ExoPlayer 2 is not supported.

**Manifest permissions.** `INTERNET`, `ACCESS_NETWORK_STATE`, `VIBRATE`, and `CAMERA` are already declared in the AAR and merge in automatically. **`RECORD_AUDIO` is not** — any app that broadcasts must declare it itself:

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<!-- Only if you use advertising-ID based attribution -->
<uses-permission android:name="com.google.android.gms.permission.AD_ID" />
```

Runtime permission prompts are handled for you by `ShopliveStreamer.start()`. (If you build the Intent yourself with `intent()`, request them in your app — see [Mission 8](mission-08-go-live.md).)

---

## 1.5 The smallest working integration

This is the whole thing. Everything else in these docs is refinement.

### iOS

```swift
// ① Once per app launch — AppDelegate / App init
import ShopliveCore

Shoplive.initialize(ShopliveConfiguration(accessKey: "{ACCESS_KEY}"))

// ② Optional — identify the viewer
Shoplive.setUser(.guest)

// ③ Play
import ShoplivePlayerSDK

let player = ShoplivePlayerViewController(campaignKey: "{CAMPAIGN_KEY}")
present(player, animated: true)
```

### Android

```kotlin
// ① Once per app launch — Application.onCreate()
Shoplive.initialize(context, ShopliveConfiguration(accessKey = "{ACCESS_KEY}"))

// ② Optional — identify the viewer
Shoplive.setUser(ShopliveUser.Guest)

// ③ Play
ShoplivePlayer(activity).start(campaignKey = "{CAMPAIGN_KEY}")
```

Three things to get right from the start:

1. **Initialization is once per app, not once per playback.** Calling `present`/`start` before `initialize` returns `notInitializedAccessKey` / `NOT_INITIALIZED_ACCESS_KEY` (code 9000). Put it in `AppDelegate` / `Application.onCreate()` so that even a cold start from a deep link is covered — see [Mission 2](mission-02-deep-link.md).
2. **On Android the context must be an Activity.** `ShoplivePlayer(context)` requires a `LifecycleOwner`. With `applicationContext` the player does not start, and a warning is written to logcat.
3. **Keep a strong reference to your delegate.** If nothing in your app holds it, events stop arriving. See [Mission 6](mission-06-events-products-coupons.md).

---

## 1.6 Where to go next

| If you want to… | Read |
|---|---|
| See what the demo app does, screen by screen | [Demo App Tour](02-demo-app-tour.md) |
| See which files to copy into your app | [Architecture & Copy Boundary](03-architecture.md) |
| Start integrating feature by feature | [Mission 1 — Open the player](mission-01-open-the-player.md) |
| Look up a specific type or field | [API Reference](api-reference.md) |
| Solve a problem you ran into | [Troubleshooting](troubleshooting.md) |

---

[◀ Docs home](../README.md) · Next: [Demo App Tour ▶](02-demo-app-tour.md)
