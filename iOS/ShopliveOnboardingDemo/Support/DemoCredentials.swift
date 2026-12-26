//
//  DemoCredentials.swift
//  ShopliveOnboardingDemo — demo harness (not a copy target)
//
//  Keeps the accessKey / campaignKey / stream token entered in S1 on the device only — nothing is
//  sent to a server.
//

import Foundation
import Security

/// Built-in demo credentials (the "take a tour" path).
///
/// They are empty. Fill in the access key and campaign key of your ShopLive account, or enter them on
/// the start screen ("Use my own account").
///
/// There is no stream token here. It is a signed credential that grants **broadcast
/// permission** — anyone who can read it can start a broadcast on that campaign. Mission 8 works after
/// your ShopLive account is issued: enter that account's keys and stream token on the start screen (the
/// token goes to the Keychain and never touches source). Do the same in your own app — keep yours out
/// of source control.
enum DemoDefaults {
    static let accessKey = ""
    static let campaignKey = ""

    static var isAvailable: Bool { !accessKey.isEmpty && !campaignKey.isEmpty }
}

final class DemoCredentials {

    static let shared = DemoCredentials()

    enum Mode: String { case tour, own }

    private enum Key {
        static let mode = "demo.mode"
        static let accessKey = "demo.accessKey"
        static let campaignKey = "demo.campaignKey"
        static let streamToken = "demo.streamToken"
        static let userJwt = "demo.userJwt"
    }

    private let defaults = UserDefaults.standard

    private init() {}

    // MARK: - Stored values

    var mode: Mode {
        get { Mode(rawValue: defaults.string(forKey: Key.mode) ?? "") ?? .tour }
        set { defaults.set(newValue.rawValue, forKey: Key.mode) }
    }

    /// accessKey and campaignKey are identifiers rather than secrets, so UserDefaults is enough.
    var accessKey: String {
        get { mode == .tour ? DemoDefaults.accessKey : (defaults.string(forKey: Key.accessKey) ?? "") }
        set { defaults.set(newValue, forKey: Key.accessKey) }
    }

    var campaignKey: String {
        get { mode == .tour ? DemoDefaults.campaignKey : (defaults.string(forKey: Key.campaignKey) ?? "") }
        set { defaults.set(newValue, forKey: Key.campaignKey) }
    }

    /// The stream token is a signed credential, so it goes in the Keychain. Tour mode has none.
    var streamToken: String {
        get { mode == .tour ? "" : (Keychain.read(Key.streamToken) ?? "") }
        set { Keychain.write(Key.streamToken, newValue) }
    }

    /// A server-issued user JWT for Mission 3's token method. Signed, so it goes in the Keychain.
    /// Used in both modes — tour mode has no built-in JWT.
    var userJwt: String {
        get { Keychain.read(Key.userJwt) ?? "" }
        set { Keychain.write(Key.userJwt, newValue) }
    }

    /// The stream token the user typed in — used to restore the S1 form.
    var enteredStreamToken: String { Keychain.read(Key.streamToken) ?? "" }

    /// Values the user typed in, regardless of mode — used to restore the S1 form.
    var enteredAccessKey: String { defaults.string(forKey: Key.accessKey) ?? "" }
    var enteredCampaignKey: String { defaults.string(forKey: Key.campaignKey) ?? "" }

    // MARK: - Readiness

    var isReadyForPlayback: Bool { !accessKey.isEmpty && !campaignKey.isEmpty }
    var isReadyForStreaming: Bool { isReadyForPlayback && !streamToken.isEmpty }

    /// Masking for logs and on-screen display: the first 8 characters + "…".
    static func masked(_ value: String) -> String {
        guard !value.isEmpty else { return "(not set)" }
        return value.count <= 8 ? value : String(value.prefix(8)) + "…"
    }

    func reset() {
        [Key.accessKey, Key.campaignKey, Key.mode].forEach { defaults.removeObject(forKey: $0) }
        Keychain.delete(Key.streamToken)
        Keychain.delete(Key.userJwt)
    }
}

// MARK: - Minimal Keychain wrapper

private enum Keychain {

    private static let service = "cloud.shoplive.onboarding.demo"

    static func write(_ account: String, _ value: String) {
        delete(account)
        guard !value.isEmpty else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: Data(value.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    static func read(_ account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete(_ account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }
}
