/// Built-in credentials for tour mode.
///
/// They are empty: "take a tour" needs the access key and campaign key of your ShopLive
/// account. The Android and iOS demos have the same setting
/// (`Android/.../DemoDefaults.kt`, `iOS/.../DemoCredentials.swift`).
///
/// ## Using your own keys
/// Enter them on the start screen, or pass them with `--dart-define`, which overrides
/// the values below without putting your keys in source control:
///
/// ```
/// flutter run \
///   --dart-define=SHOPLIVE_DEMO_ACCESS_KEY=... \
///   --dart-define=SHOPLIVE_DEMO_CAMPAIGN_KEY=...
/// ```
///
/// The demo does not include a stream token — a signed credential that grants
/// broadcast permission. Broadcasting (Mission 9) works after your ShopLive account is
/// issued: enter that account's keys and stream token on the start screen.
abstract final class DemoDefaults {
  static const String _accessKey = '';
  static const String _campaignKey = '';

  static const String _envAccessKey = String.fromEnvironment('SHOPLIVE_DEMO_ACCESS_KEY');
  static const String _envCampaignKey = String.fromEnvironment('SHOPLIVE_DEMO_CAMPAIGN_KEY');

  static String get accessKey => _envAccessKey.isNotEmpty ? _envAccessKey : _accessKey;
  static String get campaignKey => _envCampaignKey.isNotEmpty ? _envCampaignKey : _campaignKey;

  static bool get hasDemoKeys => accessKey.isNotEmpty && campaignKey.isNotEmpty;
}

/// App-level wiring values that must match the native host files.
abstract final class DemoConfig {
  /// Mission 4 (deep link). Must match the `<data android:scheme>` in
  /// `android/app/src/main/AndroidManifest.xml` and `CFBundleURLSchemes` in
  /// `ios/Runner/Info.plist`. Different from the native demos' `shoplivedemo`, so
  /// that all three apps can be installed on one device without a chooser.
  static const String deepLinkScheme = 'shoplivedemoflutter';
}
