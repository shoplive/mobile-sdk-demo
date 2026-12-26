//
//  EmbeddedPlayerView.swift
//  ★ COPY THIS — mission 4 · embedding inside a screen (View approach)
//
//  A thin wrapper you place inside the host app's layout. The host owns layout entirely, while
//  controls, events, and PIP use **exactly the same API** as full screen (the same
//  `ShoplivePlayerControlling`). The only VC-specific parts are present/dismiss/close.
//
//  This file contains SDK calls only — copy it and use it as-is.
//  (Demo scaffolding such as feed cards and callouts lives in
//  Screens/FeedDemoViewController.swift.)
//

import UIKit
import ShoplivePlayerSDK

/// Wraps `ShoplivePlayerView` to make it easy to drop into a host layout.
public final class EmbeddedPlayerView: UIView {

    /// ★ `configuration` is a required argument — it decides the PIP host window, overlay, and sound
    ///   policy, so create the view in code with `ShoplivePlayerView(configuration:)`.
    ///   To get the defaults, pass `.init()` **explicitly**.
    private let player: ShoplivePlayerView

    private var campaignKey: String?

    public init(configuration: ShoplivePlayerConfiguration) {
        self.player = ShoplivePlayerView(configuration: configuration)
        super.init(frame: .zero)

        player.translatesAutoresizingMaskIntoConstraints = false
        addSubview(player)
        NSLayoutConstraint.activate([
            player.topAnchor.constraint(equalTo: topAnchor),
            player.bottomAnchor.constraint(equalTo: bottomAnchor),
            player.leadingAnchor.constraint(equalTo: leadingAnchor),
            player.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported — use init(configuration:)") }

    // MARK: - Delegate

    /// `delegate` is **weak** — the host owns its lifetime. If nothing holds it strongly, events stop
    /// arriving silently.
    public var delegate: ShoplivePlayerDelegate? {
        get { player.delegate }
        set { player.delegate = newValue }
    }

    // MARK: - Lifecycle

    /// The embedded view never starts playback on its own — the host calls this.
    public func play(campaignKey: String, options: ShoplivePlayOptions = .init()) {
        self.campaignKey = campaignKey
        player.play(campaignKey: campaignKey, options: options)
        shopliveLog(.call, "playerView.play(campaignKey: \"\(campaignKey)\")")

        // ★ The View approach is **video-only**, so set `overlayUI = .hidden` right after `play()`.
        //   With `.builtIn`, the full-screen overlay is drawn scaled down inside the embed box.
        //   The command channel stays alive, so coupon and product requests keep arriving
        //   (hidden ≠ teardown).
        player.overlayUI = .hidden
        shopliveLog(.call, "playerView.overlayUI = .hidden (View = video only)")
    }

    /// Must be called when leaving the screen. Skip it and audio keeps playing.
    public func stop() {
        player.stop()
        shopliveLog(.call, "playerView.stop() — session ended")
    }

    public var state: ShoplivePlayerState { player.state }

    // MARK: - Controls (identical API to full screen)

    public var isMuted: Bool {
        get { player.isMuted }
        set {
            player.isMuted = newValue
            shopliveLog(.call, "playerView.isMuted = \(newValue)")
        }
    }

    public var resizeMode: ShopliveResizeMode {
        get { player.resizeMode }
        set { player.resizeMode = newValue }
    }

    public func reload() { player.reload() }

    public func enterPictureInPicture() { PipSetup.enter(player) }
    public func exitPictureInPicture() { PipSetup.exit(player) }
    public var isInPictureInPicture: Bool { player.isInPictureInPicture }

    public func send(command: String, payload: [String: Any]?) {
        player.send(command: command, payload: payload)
    }

    // MARK: - Embedded → full screen

    /// Ends the embedded session and presents a new full-screen VC for the same campaign.
    ///
    /// - Note: The full-screen VC resolves the stream again, so expect one more brief loading pass.
    @discardableResult
    public func expandToFullScreen(from presenter: UIViewController,
                                   options: ShoplivePlayOptions = .init(),
                                   configuration: ShoplivePlayerConfiguration = .init(),
                                   delegate: ShoplivePlayerDelegate? = nil) -> ShoplivePlayerViewController? {
        guard let campaignKey else { return nil }
        stop()
        shopliveLog(.call, "embedded session ended → presenting a new full-screen VC")
        return PlayerLauncher.present(campaignKey: campaignKey,
                                      from: presenter,
                                      options: options,
                                      configuration: configuration,
                                      delegate: delegate)
    }
}
