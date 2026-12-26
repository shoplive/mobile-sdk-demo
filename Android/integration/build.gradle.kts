plugins {
    alias(libs.plugins.android.library)
    alias(libs.plugins.kotlin.android)
}

// ─────────────────────────────────────────────────────────────────────────────
// The copy-paste module.
//
// Every file in this module is meant to be copied into your app as-is.
// That is only true if it compiles with NOTHING but the Shoplive SDK on the
// classpath, so this module deliberately has no dependency on `:app`.
//
// Gradle enforces the boundary: dependencies flow `:app -> :integration` only.
// A reference back into the demo harness (DemoLog, DemoOptions, R.string,
// BuildConfig, ...) stops this module from compiling, just as it would in your
// app after copying the files out.
//
// Deliberately NOT enabled here:
//   - buildConfig  -> BuildConfig would exist and could be referenced
//   - compose      -> your app may be XML/View based
//   - res/         -> your app has its own resource IDs
// ─────────────────────────────────────────────────────────────────────────────

android {
    namespace = "cloud.shoplive.onboarding.integration"
    compileSdk = 36

    defaultConfig {
        // Use 23 or higher in your app too: shoplive-android-webrtc, pulled in
        // transitively, declares minSdk 23, and an app below that fails manifest
        // merging with "minSdkVersion 21 cannot be smaller than version 23 declared in
        // library [org.webrtc]".
        minSdk = 23
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlin {
        jvmToolchain(17)
    }

    buildFeatures {
        buildConfig = false
    }
}

dependencies {
    // The Shoplive SDK, and nothing that belongs to the demo.
    // `api` because the public surface of this module hands SDK types back to
    // the caller (configurations, delegates, player handles).
    api("cloud.shoplive:shoplive-player-sdk:3.0.8")
    api("cloud.shoplive:shoplive-streamer-sdk:3.0.8")

    // Nothing else is declared: shoplive-core (Shoplive, ShopliveUser,
    // ShopliveConfiguration, ShopliveError) and the other SDK modules arrive as
    // POM transitives of the two lines above.

    // LifecycleOwner only, for ShoplivePlayerView.bindLifecycle(...) in
    // ShopliveEmbeddedPlayer.kt. Any app that hosts an Activity already has it.
    implementation(libs.androidx.lifecycle.runtime.ktx)
}

// ── Boundary scanner ────────────────────────────────────────────────────────
// The compiler catches hard dependencies (R, BuildConfig, demo classes). The
// scanner catches things that compile fine here but may not suit your app:
// android.util.Log, Timber, DI annotations, @Composable, non-English comments.
// Wired into `check` so it runs with the rest of the build.
val checkIntegrationBoundary by tasks.registering(Exec::class) {
    group = "verification"
    description = "Fails if the copy-paste sources depend on the demo harness."
    workingDir = rootProject.projectDir
    commandLine("python3", "scripts/integration_boundary_scanner.py")
}

tasks.named("check") {
    dependsOn(checkIntegrationBoundary)
}
