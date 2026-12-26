import java.util.Properties

plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.compose)
}

// Demo keys for tour mode. Read from local.properties (never committed), then the
// environment. Left blank, the app uses the built-in demo account (DemoDefaults.kt).
val localProps = Properties().apply {
    val file = rootProject.file("local.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

fun demoKey(key: String, env: String): String =
    localProps.getProperty(key)?.takeIf { it.isNotBlank() }
        ?: providers.gradleProperty(key).orNull?.takeIf { it.isNotBlank() }
        ?: System.getenv(env)?.takeIf { it.isNotBlank() }
        ?: ""

android {
    namespace = "cloud.shoplive.onboarding"
    compileSdk = 36

    defaultConfig {
        // The demo's own id. Yours will be different.
        applicationId = "cloud.shoplive.onboarding"

        // The SDK needs minSdk 23 (see integration/build.gradle.kts). This demo uses 24;
        // your app can go down to 23, as :integration does.
        minSdk = 24
        targetSdk = 35

        versionCode = 1
        versionName = "3.0.0"

        buildConfigField("String", "DEMO_ACCESS_KEY", "\"${demoKey("shoplive.demo.accessKey", "SHOPLIVE_DEMO_ACCESS_KEY")}\"")
        buildConfigField("String", "DEMO_CAMPAIGN_KEY", "\"${demoKey("shoplive.demo.campaignKey", "SHOPLIVE_DEMO_CAMPAIGN_KEY")}\"")

        // Mission 2 — the deep-link scheme. One value shared with the manifest's
        // intent-filter, and passed into ShopliveDeepLinkRouter as a parameter.
        val scheme = "shoplivedemo"
        manifestPlaceholders["deepLinkScheme"] = scheme
        buildConfigField("String", "DEEP_LINK_SCHEME", "\"$scheme\"")
    }

    buildTypes {
        debug {
            isMinifyEnabled = false
        }
        release {
            // Add your own signing config here before you release.
            isMinifyEnabled = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlin {
        jvmToolchain(17)
    }

    buildFeatures {
        compose = true
        buildConfig = true
    }

    packaging {
        resources.excludes += setOf(
            "/META-INF/{AL2.0,LGPL2.1}",
            "/META-INF/DEPENDENCIES",
        )
    }
}

dependencies {
    // ── The copy-paste layer ────────────────────────────────────────────────
    // Every Shoplive call the demo makes goes through here. The dependency points
    // one way only: :integration knows nothing about this module, which is what
    // keeps it copyable. It exposes the SDK with `api`, so the two `implementation`
    // lines below are only for the app's own direct use of SDK types.
    implementation(project(":integration"))

    // ── Shoplive SDK v3 ─────────────────────────────────────────────────────
    // Watching only: keep the first line. Broadcasting only: the second. Both: both.
    // core / android-webrtc / rootencoder arrive as POM transitives — you do not
    // declare them — and the overlap between the two entry points is de-duplicated
    // by version. Keep both lines on the same version: the SDK is obfuscated, so
    // mixed versions fail at runtime with NoSuchMethodError.
    implementation("cloud.shoplive:shoplive-player-sdk:3.0.8")
    implementation("cloud.shoplive:shoplive-streamer-sdk:3.0.8")

    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.lifecycle.runtime.ktx)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(libs.androidx.lifecycle.viewmodel.compose)
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.navigation.compose)
    implementation(libs.androidx.security.crypto)

    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.compose.ui)
    implementation(libs.androidx.compose.ui.graphics)
    implementation(libs.androidx.compose.ui.tooling.preview)
    implementation(libs.androidx.compose.material3)
    implementation(libs.androidx.compose.material.icons.extended)

    // Demo harness only: scanning credential QR codes on the start screen.
    implementation(libs.zxing.android.embedded)

    testImplementation(libs.junit)

    debugImplementation(libs.androidx.compose.ui.tooling)
}
