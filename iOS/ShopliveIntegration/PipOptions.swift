//
//  PipOptions.swift
//  ★ COPY THIS — mission 5 · enabling PIP
//
//  There are two kinds of PIP:
//    · in-App PIP — a floating window the SDK puts above the host window. Controlled directly with
//                   enter/exit.
//    · OS PIP     — owned by the system. Happens automatically when the app goes to the background,
//                   provided `pip.isOSPipEnabled` is on.
//
//  ★ The app does not designate a target view. `enterPictureInPicture()` promotes the internal
//    render surface the SDK owns, so the host passes no view reference, container, or frame.
//

import UIKit
import ShoplivePlayerSDK

enum PipSetup {

    // MARK: - Configuration

    /// PIP policy such as position and scale. The VC approach and the View approach share the same
    /// settings.
    /// - Note: To keep playing when the user leaves the screen, call `enterPictureInPicture()`
    ///   yourself.
    static func configuration(position: ShoplivePipPosition = .bottomRight,
                              scale: CGFloat = 0.4,
                              enableOSPip: Bool = true) -> ShoplivePlayerConfiguration {
        var config = ShoplivePlayerConfiguration()
        config.pip.isInAppPipEnabled = true
        config.pip.defaultPosition = position
        config.pip.scale = scale                    // ratio relative to the window width (0...1)
        config.pip.isOSPipEnabled = enableOSPip
        return config
    }

    // MARK: - Control

    /// Promotes to in-App PIP. The same method works for both VC and View (shared control contract).
    ///
    /// Promotion requires all four conditions: ① playback is active (a render surface exists),
    /// ② `pip.isInAppPipEnabled == true`, ③ the window to attach to resolves successfully, and
    /// ④ no other instance is already floating.
    /// Confirm success via `isInPictureInPicture` or the `stateChanged(.inAppPIP)` event.
    static func enter(_ player: ShoplivePlayerControlling) {
        player.enterPictureInPicture()
        shopliveLog(.call, "enterPictureInPicture() → isInPictureInPicture=\(player.isInPictureInPicture)")
    }

    /// Returns to the original position.
    static func exit(_ player: ShoplivePlayerControlling) {
        player.exitPictureInPicture()
        shopliveLog(.call, "exitPictureInPicture() → isInPictureInPicture=\(player.isInPictureInPicture)")
    }

    static func toggle(_ player: ShoplivePlayerControlling) {
        player.isInPictureInPicture ? exit(player) : enter(player)
    }

    // MARK: - Default behavior on navigation

    /// What to do with the player when the app navigates elsewhere, e.g. to a product landing page.
    /// With `.pip`, the SDK performs `enterPictureInPicture()` internally.
    static func applyNavigationPolicy(_ action: ShopliveNavigationAction,
                                      to config: inout ShoplivePlayerConfiguration) {
        config.navigation.actionOnNavigation = action
    }
}

// MARK: - Constraints worth knowing

/*
 · Only **one** in-App PIP can be active at a time. If another instance is already floating, `enter`
   is refused and the existing PIP window stays as it is.

 · Call `enterPictureInPicture()` while the player's view is still attached to a window. Once the
   view has left the screen, there is no window for the PIP to attach to.

 · OS PIP for WebRTC campaigns uses iOS 15+ only APIs, so set your deployment target to 15.0 or later.
 */
