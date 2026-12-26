# ShopLive onboarding demo app (Android)

An app for **trying the 8 features of the SDK v3 (Player · Streamer) with a single tap**.
See each behavior on your device, then **open the file printed on the feature card and copy that code straight into your
own app**.

- Integration guide: https://sdk.shoplive.cloud (한국어 / English / 日本語)
- Card number = the **Mission number** in the guide

---

## 1. Clone and build

**No credentials are needed to build.** The SDK is published to a public Maven repository
(`https://sdk.shoplive.cloud/maven-repo`), which is already wired up in [`settings.gradle.kts`](settings.gradle.kts).

```bash
./gradlew :app:assembleDebug
```

The build needs JDK 17 or 21. If your Android Studio bundles a newer one, pick 17 or 21 under
**Settings → Build, Execution, Deployment → Build Tools → Gradle → Gradle JDK**, or set `JAVA_HOME` in the terminal.

To run the missions, enter the access key and campaign key of your ShopLive account on the start screen, or copy
`local.properties.sample` to `local.properties` and fill them in there.
`local.properties` is git-ignored, so **it never gets committed.**

```
sdk.dir=/Users/<you>/Library/Android/sdk

# Keys for "take a tour" mode
shoplive.demo.accessKey=
shoplive.demo.campaignKey=
```

They can also be injected through the environment variables
`SHOPLIVE_DEMO_ACCESS_KEY` / `SHOPLIVE_DEMO_CAMPAIGN_KEY` (for CI).
Resolution order is `local.properties` → `gradle.properties` → environment.

The demo does not include any keys. While they are empty, "take a tour" asks you to use "Use my own account" instead.
Mission 8 also needs a stream token, so it shows a notice until your ShopLive account is issued. Enter that account's keys
and stream token on the start screen.

A stream token is a signed credential, so enter it only on the start screen.

---

## Gradle dependencies (the part you copy)

### Repository — `settings.gradle.kts`

The SDK is distributed as AAR + POM from the static Maven repository at **`https://sdk.shoplive.cloud/maven-repo`**
(release notes: [shoplive/shoplive-sdk-android](https://github.com/shoplive/shoplive-sdk-android)). The repository is **public — no credentials, no account, no
request**. This is the whole setup:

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

The Groovy + older form (root `build.gradle`) works exactly the same way.

```groovy
allprojects {
    repositories {
        google()
        maven {
            url 'https://sdk.shoplive.cloud/maven-repo'
            content { includeGroup 'cloud.shoplive' }
        }
        mavenCentral()
    }
}
```

`mavenCentral()` has to stay: the SDK's POMs depend on `kotlin-stdlib`, `kotlinx-coroutines-android`, `appcompat`,
`material`, `lifecycle-runtime-ktx` and `gson`, and those resolve from Central / Google.

If your project uses `RepositoriesMode.FAIL_ON_PROJECT_REPOS`, a repository declared in a *module's* build file is an
error — the repository belongs in `settings.gradle.kts` only.

### Dependencies — app module

```kotlin
dependencies {
    implementation("cloud.shoplive:shoplive-player-sdk:3.0.8")     // watching
    implementation("cloud.shoplive:shoplive-streamer-sdk:3.0.8")   // broadcasting
}
```

- **Watching only** → just `shoplive-player-sdk`
- **Broadcasting only** → just `shoplive-streamer-sdk`
- Both → declare both, **at the same version**. Since 3.0.4 the SDK modules are obfuscated, so a player and a
  streamer that pull different `shoplive-core` versions fail at runtime with `NoSuchMethodError`. Overlapping
  transitives are de-duplicated by version, so you do not pay for them twice.
- **You do not declare anything else** — `shoplive-core`, `shoplive-android-webrtc` and `shoplive-rootencoder`
  arrive as POM transitives.
- **`shoplive-core` included.** `Shoplive`, `ShopliveUser`, `ShopliveConfiguration` and `ShopliveError`
  (= `cloud.shoplive.core.publicsurface`) live in that artifact, and the released POMs list it at **compile scope**, so
  it *is* on your compile classpath without a declaration. This project's `:integration` module declares only the two
  entry points.

**minSdk must be 23 or higher.** The transitive `shoplive-android-webrtc` declares minSdk 23, so a lower value fails
manifest merging (`minSdkVersion 21 cannot be smaller than version 23 declared in library [org.webrtc]`).

This project declares them the same way, as plain coordinates — see
[`integration/build.gradle.kts`](integration/build.gradle.kts) and [`app/build.gradle.kts`](app/build.gradle.kts).

> **Media3 is the HLS engine, and it needs compileSdk 36.** `shoplive-player-sdk` depends on AndroidX Media3 directly
> (`[1.6.0, 1.12)`, resolves to 1.10.1), and Media3 1.10.1 requires **compileSdk 36** (AGP 8.10+). Since 3.0.3 the
> separate WebRTC, RTMP, ExoPlayer and media3 artifacts are no longer published, and ExoPlayer 2 is no longer supported
> ([release notes](https://github.com/shoplive/shoplive-sdk-android/releases/tag/3.0.8)).

### What the two lines actually pull in

For 3.0.8, that is the two declared entry points plus three `cloud.shoplive` transitives (AndroidX/Kotlin/Media3
libraries come on top, from Google/Central). Sizes are AAR download sizes, not what they add to your app (for that see
[Cost of integration](../README.md#cost-of-integration--app-size-minimum-os-build-dependencies)).

| Artifact | AAR | You declare it | Comes from |
|---|---|---|---|
| `shoplive-player-sdk:3.0.8` | 2.1 MB | ✅ watching | — |
| `shoplive-streamer-sdk:3.0.8` | 0.9 MB | ✅ broadcasting | — |
| `shoplive-core:3.0.8` | 1.0 MB | no | both entry points |
| `shoplive-android-webrtc:3.0.8` | 22.6 MB | no | both entry points — **this is what forces minSdk 23** |
| `shoplive-rootencoder:3.0.8` | 1.4 MB | no | streamer-sdk (encoding) |

Checking what resolution actually picked, and from where:

```bash
./gradlew :app:dependencyInsight --configuration debugCompileClasspath --dependency cloud.shoplive
```

> Note the `shoplive-` prefix: coordinates without it do not exist in the repository.

### Manifest

`INTERNET`, `ACCESS_NETWORK_STATE`, and `CAMERA` are already declared in the AAR and get merged, but
**`RECORD_AUDIO` is not in the AAR, so an app that broadcasts has to declare it itself.**

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<!-- Only when using advertising-ID based attribution -->
<uses-permission android:name="com.google.android.gms.permission.AD_ID" />
```

`ShopliveStreamer.start()` requests the runtime permissions for you (`intent()` does not).

---

## Composition

- **Jetpack Compose + Material 3**, single Activity + Navigation Compose, ViewModel + StateFlow
- compileSdk 36 (required by the SDK's media3 1.10.1) / minSdk 24 (`:integration` is 23) / Java 17 / Kotlin 2.0.21 / AGP 8.10.1
- Two modules — `:app` (the demo harness) and `:integration` (**the integration code you copy verbatim**, see below)
- applicationId `cloud.shoplive.onboarding`

### Screens

| | Screen | Owner |
| --- | --- | --- |
| S1 | Start (take a tour / my account) | demo app |
| S2 | The 8 feature cards — **tapping a card runs it immediately** | demo app |
| S3 | Player · studio | **SDK** (Activity) |
| S3 | Home feed (Mission 4) | demo app (layout) + `:integration` (player creation and control) |
| V1 | Developer sheet (log / options) | demo app · ModalBottomSheet |
| V2 | Product detail | demo app · Activity |

### The copy-verbatim layer — `:integration`

**All integration code lives in `integration/` alone, and the files can be copied as-is into your own app.** To be
copyable it may only reference the SDK and standard frameworks, so this module **does not depend on** the demo app
(`:app`). The dependency direction is one-way, `:app → :integration`, and a single reference in the other direction
makes `:integration` fail to compile — the same condition as your app after you copy only these files.

| # | Feature | File (`integration/src/main/java/cloud/shoplive/onboarding/integration/`) | Copy |
| --- | --- | --- | --- |
| 1 | Present the player | `ShoplivePlayerLauncher.kt` | ✅ |
| 2 | Open from a deep link | `ShopliveDeepLinkRouter.kt` | ✅ |
| 3 | Connect member info | `ShopliveUserSetup.kt` | ✅ |
| 4 | Embed in a screen | `ShopliveEmbeddedPlayer.kt` | ✅ |
| 5 | Keep watching in PIP | `ShoplivePipPresets.kt` | ✅ |
| 6 | Events · products · coupons | `ShoplivePlayerEventLogger.kt` | ✅ |
| 7 | UI customization | `ShoplivePlayerPresets.kt` | ✅ |
| 8 | Go live | `ShopliveStudioLauncher.kt` | ✅ |
| — | Initialization · logout · key format validation | `ShopliveInitializer.kt` | ✅ |
| — | Runtime control handle (`isMuted`, `resizeMode`, `reload`, PIP) | `ShoplivePlayerSession.kt` | ✅ |
| — | Log hook (no-op by default) · token masking | `ShopliveLog.kt` | ✅ |
| — | SDK enum → readable labels · error cause classification | `ShopliveEventLabels.kt` | ✅ |

These 12 files carry KDoc explaining **why it has to be written that way** — the Activity context requirement, the
immutable configuration contract, and why every request needs a `respond`.

#### What copying involves

1. Copy the 12 files into your source tree and change only the `package` declaration to your own package.
   (Nothing else needs editing.)
2. Add the 2 SDK lines to `build.gradle` — `shoplive-player-sdk`, `shoplive-streamer-sdk`.
   (`shoplive-core`, which holds `Shoplive`, `ShopliveUser`, and `ShopliveError`, comes in transitively.)
3. If you want logs, one line in `Application.onCreate()`:
   `shopliveLog = { kind, message -> Log.d("Shoplive", "${kind.tag} $message") }`

#### There is exactly one injection point

Just `shopliveLog` (no-op by default). Every other app-specific decision — product URL routing, the wording shown to
users, progress recording, coupon copy — arrives through **constructor callbacks** on
`ShoplivePlayerEventLogger`. Because it is not global state, each instance can be given different ones.

The deep-link router takes no configuration or delegate, because it only parses the link. This app's deep-link path splits
parsing (`SchemeActivity`) from playback (`MainActivity`) for cold-start safety, so pass the configuration and the delegate
where playback starts. (The iOS router starts playback itself, so it has two more injection points,
`configurationProvider` and `delegateProvider`.)

#### The harness (not a copy target)

| Location | What | Why it is harness |
| --- | --- | --- |
| `app/.../demo/DemoLogBridge.kt` | Wires `shopliveLog` → the demo event log | Your app plugs in its own logger |
| `app/.../demo/DemoConfigurationFactory.kt` | Assembles **every field** of the options tab into a configuration | Bound to demo screen state (the example to copy is `ShoplivePlayerPresets`) |
| `app/.../demo/DemoLabels.kt` | SDK error-cause enum → `R.string` | Localization belongs to the app that owns the resources |
| `app/.../data/` | Mission progress · options tab state · credential storage · language setting | Demo-only state |
| `app/.../ui/` | All Compose screens | Demo UI |

`DemoConfigurationFactory` is the dividing line. "Assembling a configuration" looks like one thing but is really two —
the **example** you copy (`branded()`, `overlayHidden()`, `embeddedPreview()`), and the **assembly** that reflects the demo
screen's mutable state across every field.

### Checking the copy boundary

Two checks keep `:integration` free of anything from the demo app. They are also useful after you extend these files.

| | What it catches |
| --- | --- |
| **Isolated compile** — `./gradlew :integration:assembleDebug` | Anything that breaks compilation: harness symbols, `R`, `BuildConfig`, enum extensions, factory functions |
| **Boundary scanner** — `python3 scripts/integration_boundary_scanner.py` | Things that compile here but may not suit your app: `android.util.Log`, Timber, `@Inject`, `@Composable`, ViewBinding, non-English comments |

The scanner **strips comments** before looking for demo references, so mentioning the demo in a comment is not a violation.
It is wired into `./gradlew check`.

```bash
# Boundary scan (no build needed)
python3 scripts/integration_boundary_scanner.py

# Compile the files with the Shoplive SDK only
./gradlew :integration:assembleDebug
```

If you extend these files, **do not name an extension property on `ShopliveError` `cause`.** `ShopliveError` inherits
`Throwable`, so `Throwable.cause` shadows it at every call site. The extension here is named `causeGroup`.

### Deep links (Mission 2)

```
shoplivedemo://live?campaign={CAMPAIGN_KEY}&ref={REFERRER}
```

The in-app "fake push" banner fires a real `ACTION_VIEW` intent and goes through the actual `SchemeActivity` →
`MainActivity` path. Parsing and playback are split so that playback starts after `initialize` even on a cold start.

```bash
adb shell am start -a android.intent.action.VIEW \
  -d "shoplivedemo://live?campaign=<CAMPAIGN_KEY>&ref=push_test"
```

### QR code input

"Use my own account" → **Scan a QR code** fills the form from a credentials QR (`ak`·`ck`·`title`·`userjwt`, plus `st`
for the stream token), using `com.journeyapps:zxing-android-embedded`.
Format and rules: [Demo App Tour § QR code input](../docs/02-demo-app-tour.md#qr-code-input). Code:
[`data/QrCredentials.kt`](app/src/main/java/cloud/shoplive/onboarding/data/QrCredentials.kt) (unit tests:
`./gradlew :app:testDebugUnitTest`), [`ui/start/QrScanScreen.kt`](app/src/main/java/cloud/shoplive/onboarding/ui/start/QrScanScreen.kt).

### Localization

- `values/` = **English** · `values-ko/` = 한국어 · `values-ja/` = 日本語
- Every string key is defined in all three locales.

**The default language is English, and the app does not follow the device language.** On a Korean device the app still
opens in English, so you can see all three languages on any device without changing its settings.

Switching is done with the **`English / 한국어 / 日本語` segmented control at the top of the start screen**, and the
choice is stored on the device. The implementation is
[`data/LocaleSetting.kt`](app/src/main/java/cloud/shoplive/onboarding/data/LocaleSetting.kt) — it uses its own setting
plus each Activity's `attachBaseContext` rather than Android 13+'s per-app language setting (`LocaleManager`), because it
has to behave identically down to minSdk 24 and because it avoids the system setting and the app setting overwriting
each other.

To follow the device language instead, make `LocaleSetting.wrap()` return the original Context and delete the
`attachBaseContext` overrides in each Activity.

Two exceptions:

- **The language of SDK-drawn screens (player overlay, studio) is independent of this setting.** SDK Activities do not go
  through the demo app's `attachBaseContext`, and overlay copy is managed by the SDK and the server. The app UI may be in
  English while the player's chat UI appears in the device language.
- **The developer log (⌗ sheet) is deliberately English-only.** It mirrors SDK API calls verbatim as a technical log.

---

## How confirmation happens automatically

The "confirmed" badge is not checked off by the user — it is **decided automatically from SDK events**
(`data/MissionProgress.kt`).

| Evidence | Mission |
| --- | --- |
| `Playback.Started` | 1 · 2 · 3 · 4 · 7 |
| `StateChanged(IN_APP_PIP)` | 5 |
| `Navigation` / `Coupon` request received | 6 |
| `StreamerEvent.StateChanged(LIVE)` | 8 |

---

## What the SDK decides for you

| Item | Behavior |
| --- | --- |
| Demo controls over the player screen | **Not possible** — the player and studio are SDK-owned Activities. Logs accumulate and are read after returning to the app |
| PIP on leaving the screen | The app enters PIP itself via `enterPictureInPicture()` |
| Embedded view | **Video only** — `overlayUI` is HIDDEN (the command channel stays) |
| Embedded view + OS PIP | **Full screen only** — embedded gets in-app PIP alone |
| `appearance.allowScreenCapture` default | `true` |
| Mission 8 | **Needs a stream token**, which is issued with your ShopLive account. Without one the card shows a notice |
| Key pre-validation | The SDK has no pre-validation API → local format check only, plus translating error events into cause-specific sentences |
| Product detail | **A separate Activity** — it has to be placed above the SDK player to be visible |
| Feed list | `Column + verticalScroll` instead of `LazyColumn` — the embedded view releases resources on detach, so as a lazy item playback would break from scrolling alone |

## Playing a campaign without a stream

The player stays black while the SDK retries, and these events arrive:

```
playback(requested) → playback(failed(code: 404, message: 404))   ← repeats every 5 seconds
playback(ended) → stateChanged(IDLE) → stateChanged(CLOSED)
```

Handle `playback(failed)` as well as `ShoplivePlayerEvent.Error`, so that you can tell the viewer there is nothing to play.
The demo counts consecutive `playback(failed)` events and reports them — `onRepeatedPlaybackFailure()` in
[`ShoplivePlayerEventLogger.kt`](integration/src/main/java/cloud/shoplive/onboarding/integration/ShoplivePlayerEventLogger.kt).
More symptoms and what to do about them: [Troubleshooting](../docs/troubleshooting.md).
