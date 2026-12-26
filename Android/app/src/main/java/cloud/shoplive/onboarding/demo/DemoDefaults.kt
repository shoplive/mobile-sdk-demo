package cloud.shoplive.onboarding.demo

/**
 * Built-in credentials for tour mode.
 *
 * They are empty: fill in the access key and campaign key of your ShopLive account to
 * use "take a tour", or type them in on the start screen. The iOS demo has the same
 * setting (`DemoDefaults` in `DemoCredentials.swift`).
 *
 * ## Using your own keys
 * Put them in `local.properties` (git-ignored) or the environment, both of which
 * override the values below — see [cloud.shoplive.onboarding.DemoContainer] — or type
 * them in on the start screen.
 *
 * ## Stream token
 * A stream token is a signed credential that grants broadcast permission, so the demo
 * does not include one. Mission 8 (going live) works after your
 * ShopLive account is issued: enter that account's keys and stream token on the start
 * screen.
 */
object DemoDefaults {

    /** Your access key. */
    const val ACCESS_KEY = ""

    /** A campaign on that account. */
    const val CAMPAIGN_KEY = ""
}
