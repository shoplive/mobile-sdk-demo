# ShopLive SDK v3 — Mobile Onboarding Demo

Demo apps — **iOS (UIKit)**, **Android (Jetpack Compose)** and **Flutter** — that walk you through integrating the ShopLive SDK v3, one feature at a time. The iOS and Android apps show 8 missions and the Flutter app shows 9; tapping a card runs the real SDK feature and tells you which file produced it. These docs are the written companion to that walkthrough.

> **📘 Official integration guide: <https://sdk.shoplive.cloud/>**
>
> The page opens in Korean, English, or Japanese depending on your browser language. Choose one with `?lang=ko`, `?lang=en`, or `?lang=ja`. Every doc here links to the matching guide section.

---

## Start here

| | |
|---|---|
| 🚀 **[1. Getting Started](docs/01-getting-started.md)** | Install, credentials, run the iOS and Android apps, and the 3-line integration (Flutter: [Flutter/README.md](Flutter/README.md)) |
| 🧭 **[2. Demo App Tour](docs/02-demo-app-tour.md)** | The five screens, the developer sheet, and how missions are marked done |
| 🏗 **[3. Architecture & Copy Boundary](docs/03-architecture.md)** | Which files to copy, which to ignore, and the three mental models |

Then work through the missions in order. Each one is self-contained: what you're building, iOS and Android snippets, how the demo runs it, and what to watch for.

---

## The 8 missions

| # | Mission | What it covers | Source |
|---|---|---|---|
| **1** | [Open the player](docs/mission-01-open-the-player.md) | `initialize` + full-screen playback | `PlayerLauncher` |
| **2** | [Open from a deep link](docs/mission-02-deep-link.md) | Push/SMS/web → playback, and cold-start ordering | `DeepLinkRouter` |
| **3** | [Connect member info](docs/mission-03-user-identity.md) | Token / profile / guest, ID hashing, logout | `UserSetup` |
| **4** | [Embed in your screen](docs/mission-04-embed-in-your-screen.md) | `ShoplivePlayerView` inside your own layout | `EmbeddedPlayerView` · `FeedScreen` |
| **5** | [Keep watching in PIP](docs/mission-05-pip.md) | in-app PIP vs. OS PIP, host hand-off | `PipOptions` |
| **6** | [Events · products · coupons](docs/mission-06-events-products-coupons.md) | The delegate — events vs. requests | `DemoPlayerDelegate` |
| **7** | [Customize the UI](docs/mission-07-ui-customization.md) | Colors, fonts, or replacing the overlay entirely | `PlayerConfigurationFactory` |
| **8** | [Go live](docs/mission-08-go-live.md) | Broadcasting from the SDK's studio | `StudioLauncher` |

**If you only read one, read Mission 6.** Everything else is configuration; the delegate is where your app takes part.

---

## Reference

| | |
|---|---|
| 📖 **[API Reference](docs/api-reference.md)** | Public types and fields, iOS and Android side by side |
| 🔀 **[Platform Differences](docs/platform-differences.md)** | What is available on each platform, plus a cross-platform checklist |
| 🛠 **[Troubleshooting](docs/troubleshooting.md)** | Recommended practices, a symptom → cause table, and what to include when you contact support |

---

## The 60-second version

The whole integration is three calls.

**iOS**

```swift
// ① once per app launch
Shoplive.initialize(ShopliveConfiguration(accessKey: "{ACCESS_KEY}"))

// ② optional — identify the viewer
Shoplive.setUser(.guest)

// ③ play
present(ShoplivePlayerViewController(campaignKey: "{CAMPAIGN_KEY}"), animated: true)
```

**Android**

```kotlin
// ① once per app launch
Shoplive.initialize(context, ShopliveConfiguration(accessKey = "{ACCESS_KEY}"))

// ② optional — identify the viewer
Shoplive.setUser(ShopliveUser.Guest)

// ③ play
ShoplivePlayer(activity).start(campaignKey = "{CAMPAIGN_KEY}")
```

Everything after that is refinement. Guide: [Quick start](https://sdk.shoplive.cloud/#quickstart).

---

## Five integration tips

1. **Initialize once per app launch, before any playback.** Playing before `initialize` returns code 9000. Doing it at app launch also covers a cold start from a deep link. → [Mission 1](docs/mission-01-open-the-player.md), [Mission 2](docs/mission-02-deep-link.md)
2. **Android: pass an Activity as the context.** The player needs a `LifecycleOwner`; with `applicationContext` it does not start and logs a warning to logcat. → [Mission 1](docs/mission-01-open-the-player.md)
3. **Keep a strong reference to your delegate.** The SDK holds it weakly on iOS, and it belongs to the player instance on Android. → [Mission 6](docs/mission-06-events-products-coupons.md)
4. **Set the configuration before playback starts.** To change something during playback, use the runtime properties (`isMuted`, `resizeMode`). On Android 3.0.6+, part of the configuration can also be changed during playback. → [API Reference](docs/api-reference.md#shopliveplayerconfiguration), [Mission 7](docs/mission-07-ui-customization.md)
5. **Detect playback with `playback(started / rendering)`,** and count repeated `playback(failed)` events so you can tell the viewer when a stream is unavailable. → [Troubleshooting](docs/troubleshooting.md)

---

## Repository layout

```
(repository root)
├── README.md                    ← you are here
├── docs/                        ← this documentation set
├── iOS/
│   ├── ShopliveIntegration/     ★ COPY THIS — SDK calls only, no dependency on the demo
│   ├── ShopliveOnboardingDemo/    demo harness (Screens · Support · App)
│   ├── ShopliveOnboardingDemo.xcodeproj  SDK dependency (SPM), pinned to 3.0.6
│   └── scripts/                   checks that the folder to copy stays independent
├── Flutter/                     9 missions on the Flutter SDK 3.0.5 → Flutter/README.md
│   ├── lib/shoplive_integration/ ★ COPY THIS — SDK calls only, no dependency on the demo
│   └── lib/demo/                  demo harness (screens · developer sheet · strings)
└── Android/
    ├── integration/             ★ COPY THIS — SDK calls, with KDoc on the "why"
    └── app/                       demo harness (screens · developer sheet · options · progress)
```

The folders marked ★ build on their own, without the demo screens. On iOS the `IntegrationCopyPasteProof` target builds `ShopliveIntegration/**` and nothing else; on Android `:integration` is a separate module that does not depend on `:app`. → [Architecture](docs/03-architecture.md)

---

## Reading paths

**Integrating for the first time (~1 hour)**
[Getting Started](docs/01-getting-started.md) → [Demo App Tour](docs/02-demo-app-tour.md) → [Mission 1](docs/mission-01-open-the-player.md) → [Mission 6](docs/mission-06-events-products-coupons.md) → then whichever missions your product needs.

**Building for iOS and Android together**
[Demo App Tour](docs/02-demo-app-tour.md) → [Platform Differences](docs/platform-differences.md) → [Troubleshooting](docs/troubleshooting.md).

**Migrating from v2**
[API Reference § v3 renames](docs/api-reference.md#v3-renames-ios-breaking) → [v2 → v3 migration guide](https://sdk.shoplive.cloud/#migration).

**Looking into a problem**
[Troubleshooting § By symptom](docs/troubleshooting.md#troubleshooting-by-symptom).

---

## Installing the SDK

Both SDKs are **prebuilt binaries on public channels** — iOS from a public GitHub repository (SPM), Android from a
public Maven repository at `sdk.shoplive.cloud`. You need no credentials to download them, and nothing has to be
committed into your project. For Flutter, see [Flutter/README.md](Flutter/README.md).

| | iOS | Android |
|---|---|---|
| **What it is** | 5 xcframeworks (`ios-arm64` + simulator slices), built with `BUILD_LIBRARY_FOR_DISTRIBUTION=YES` | 5 `cloud.shoplive` AARs with POM metadata (2 declared + 3 transitive) |
| **Distribution repo** | [shoplive/shoplive-sdk-ios](https://github.com/shoplive/shoplive-sdk-ios) — a `Package.swift` of binary targets | [shoplive/shoplive-sdk-android](https://github.com/shoplive/shoplive-sdk-android) — release notes and AAR/POM release assets |
| **Where the binaries are** | XCFramework zips attached to [release `3.0.6`](https://github.com/shoplive/shoplive-sdk-ios/releases/tag/3.0.6), checksum-pinned in `Package.swift` | Maven repository at `https://sdk.shoplive.cloud/maven-repo`. Release notes: [`3.0.8`](https://github.com/shoplive/shoplive-sdk-android/releases/tag/3.0.8) |
| **How you integrate** | Swift Package Manager | Gradle |
| **You declare** | 2 products | 2 coordinates |
| **Auth** | none — public | none — public |
| **Minimum OS** | iOS 15.0 | API 23 |

### iOS — Swift Package Manager

Xcode → **File ▸ Add Package Dependencies…**, paste the repository URL, and pick **Exact 3.0.6**:

```
https://github.com/shoplive/shoplive-sdk-ios
```

Then add **`ShoplivePlayerSDK`** (watching) and/or **`ShopliveStreamerSDK`** (broadcasting) to your target.
Xcode downloads the xcframeworks into DerivedData and embeds them automatically — no Embed step, nothing in your repo.

For a package-based project:

```swift
dependencies: [
    .package(url: "https://github.com/shoplive/shoplive-sdk-ios", exact: "3.0.6")
],
targets: [
    .target(name: "YourApp", dependencies: [
        .product(name: "ShoplivePlayerSDK", package: "ShopliveSDK"),
        .product(name: "ShopliveStreamerSDK", package: "ShopliveSDK"),
    ])
]
```

`import ShoplivePlayerSDK` is enough — `ShopliveCore` is re-exported, so you never import it directly.

| xcframework | Download (zip) | You declare it |
|---|---|---|
| `ShoplivePlayerSDK` | 10.9 MB | ✅ watching |
| `ShopliveStreamerSDK` | 18.1 MB | ✅ broadcasting |
| `ShopliveCore` | 7.4 MB | no — part of both products |
| `ShopLiveWebRTCHelperSDK` | 2.0 MB | no — part of both products |
| `WebRTC` (`rtc-ios` 1.0.26) | 15.4 MB | no — part of both products |

### Android — Gradle

`settings.gradle.kts`:

```kotlin
dependencyResolutionManagement {
    repositories {
        google()
        maven {
            url = uri("https://sdk.shoplive.cloud/maven-repo")
            content { includeGroup("cloud.shoplive") }   // optional: only cloud.shoplive is looked up here
        }
        mavenCentral()   // required: the SDK's POMs depend on kotlin-stdlib, appcompat, material, gson…
    }
}
```

Your app module:

```kotlin
dependencies {
    implementation("cloud.shoplive:shoplive-player-sdk:3.0.8")     // watching
    implementation("cloud.shoplive:shoplive-streamer-sdk:3.0.8")   // broadcasting
}
```

Those two lines resolve five `cloud.shoplive` artifacts, plus AndroidX / Kotlin / Media3 libraries from Google and Central. Note the `shoplive-` prefix in the artifact names.

| Artifact | Download (AAR) | You declare it |
|---|---|---|
| `shoplive-player-sdk:3.0.8` | 2.1 MB | ✅ watching |
| `shoplive-streamer-sdk:3.0.8` | 0.9 MB | ✅ broadcasting |
| `shoplive-core:3.0.8` | 1.0 MB | no — transitive from both |
| `shoplive-android-webrtc:3.0.8` | 22.6 MB | no — transitive from both; requires API 23 |
| `shoplive-rootencoder:3.0.8` | 1.4 MB | no — transitive (streamer encoding) |

Sizes are the AAR files attached to the 3.0.8 release. The player depends on AndroidX Media3 directly (`[1.6.0, 1.12)`, resolves to 1.10.1), which requires **compileSdk 36**. If you are upgrading from a version before 3.0.3, remove the separate WebRTC, RTMP, ExoPlayer and media3 artifacts from your dependencies; ExoPlayer 2 is not supported.

These are download sizes. Both platforms strip and split binaries at packaging time, so what is
added to your app differs — see the next section. How the demo is set up:
[`Android/settings.gradle.kts`](Android/settings.gradle.kts) · [Android details](Android/README.md) ·
[iOS details](iOS/README.md)

---

## Cost of integration — app size, minimum OS, build, dependencies

### App size

Size **added to your app** by the SDK. Pick the row that matches what you use.

**iOS**

| What you integrate | Added |
|---|---|
| Player + Streamer (both) | **17.0 MB** |
| Player only (watching) | **13.1 MB** |
| Streamer only (broadcasting) | **15.0 MB** |

**Android — AAB** (the format Google Play uses)

| What you integrate | Added |
|---|---|
| Player + Streamer (both) | **19.9 MB** |
| Player only | **13.5 MB** |
| Streamer only | **18.7 MB** |

**Android — universal APK** (direct distribution, sideloading)

| What you integrate | Added |
|---|---|
| Player + Streamer (both) | **53.8 MB** |
| Player only | **47.4 MB** |
| Streamer only | **52.6 MB** |

- **Player and Streamer share `ShopliveCore` and the WebRTC binary,** so adding the second one costs much less than its own row suggests.
- **Ship an AAB where you can.** A universal APK carries the native WebRTC libraries for every ABI (`arm64-v8a`, `armeabi-v7a`, …), while an AAB delivers only the one each device needs.

### Minimum OS version

| | Minimum | Why |
|---|---|---|
| **iOS** | **15.0** | WebRTC OS PIP uses iOS 15+ APIs |
| **Android** | **API 23** (6.0 Marshmallow) | `shoplive-android-webrtc`, which both SDKs include, declares `minSdk 23` |

Set `minSdk` to 23 or higher whichever Android artifact you use. With a lower value the manifest merge stops with:

```
minSdkVersion 21 cannot be smaller than version 23 declared in library [org.webrtc]
```

The demo app itself uses `minSdk 24` (its `:integration` module uses 23).

### Build time

The SDK is linked into your app, not compiled by your build: iOS ships `.xcframework` bundles built with `BUILD_LIBRARY_FOR_DISTRIBUTION=YES`, and Android ships AARs. The added cost is in download (first build), link and packaging time.

### Dependencies

**Android**

| If you see | Do this |
|---|---|
| `minSdkVersion 21 cannot be smaller than version 23 declared in library [org.webrtc]` | Raise your `minSdk` to 23 |
| The SDK artifacts do not resolve | Check that the `https://sdk.shoplive.cloud/maven-repo` repository is declared, and use the full names `cloud.shoplive:shoplive-player-sdk` / `shoplive-streamer-sdk` |

Declare only the player and streamer artifacts. `shoplive-core`, `shoplive-android-webrtc` and `shoplive-rootencoder` are transitive, and Gradle resolves the ones Player and Streamer share to a single version.

**iOS**

The package links and embeds five xcframeworks, including `WebRTC.xcframework` (`rtc-ios` 1.0.26). If your app already links another WebRTC build — through another RTC SDK, for example — check early that the two do not clash.

Field-by-field platform differences: [Platform Differences](docs/platform-differences.md).

---

## Versions covered

| | SDK version | Delivery |
|---|---|---|
| iOS | `3.0.6` | SPM — `github.com/shoplive/shoplive-sdk-ios`, Exact 3.0.6 |
| Android | `3.0.8` | Gradle — `cloud.shoplive:shoplive-{player,streamer}-sdk:3.0.8` from `sdk.shoplive.cloud` |
| Flutter | `3.0.5` | pub.dev — `shoplive_player` / `shoplive_streamer` 3.0.5 (wraps Android 3.0.8 / iOS 3.0.6) |

Release notes: [iOS](https://github.com/shoplive/shoplive-sdk-ios/releases) · [Android](https://github.com/shoplive/shoplive-sdk-android/releases)
