//
//  StudioLauncher.swift
//  ★ COPY THIS — mission 8 · broadcasting
//
//  The SDK provides the entire studio UI (camera preview, switching, zoom, chat, settings). There is
//  nothing for the app to draw.
//  Resolution and bitrate are server-driven, so no app code is needed for them.
//
//  Info.plist must contain NSCameraUsageDescription and NSMicrophoneUsageDescription.
//

import UIKit
import ShopliveCore
import ShopliveStreamerSDK

enum StudioLauncher {

    /// Presents the studio.
    ///
    /// - Important: The stream token (`Shoplive.setStreamToken`) is a **completely separate path from
    ///   viewer authentication**. Calling `setUser` does not enable broadcasting, and presenting
    ///   without a token fails to assemble with an authentication error.
    ///
    /// - Note: The caller does not pass whether this is a rehearsal — the SDK fetches the campaign
    ///         config and decides on its own.
    @discardableResult
    static func present(campaignKey: String,
                        streamToken: String,
                        from presenter: UIViewController,
                        delegate: ShopliveStreamerDelegate? = nil) -> ShopliveStreamerViewController {

        // 1) Stream token (required)
        Shoplive.setStreamToken(streamToken)
        shopliveLog(.call, "setStreamToken(\"\(shopliveMasked(streamToken))\")")

        // 2) Launch the studio
        let studio = ShopliveStreamerViewController(campaignKey: campaignKey)
        studio.streamerDelegate = delegate      // weak — the host owns its lifetime
        studio.modalPresentationStyle = .fullScreen

        shopliveLog(.call, "ShopliveStreamerViewController(campaignKey: \"\(campaignKey)\") → present")
        presenter.present(studio, animated: true)
        return studio
    }

    // NOTE: `init(campaignKey:)` is the only entry point. The studio uses the SDK's own fonts and
    //       colors.
}

// MARK: - Receiving state

/// Streamer events come on two channels — state transitions (`stateChanged`) and errors (`error`).
/// Read the failure reason from `error`.
final class DemoStreamerDelegate: NSObject, ShopliveStreamerDelegate {

    static let shared = DemoStreamerDelegate()

    /// Optional — lets your UI refresh on state changes.
    var onStateChanged: ((ShopliveBroadcastState) -> Void)?

    func streamer(_ streamer: ShopliveStreamerViewController, didReceive event: ShopliveStreamerEvent) {
        switch event {
        case .stateChanged(let state):
            shopliveLog(.event, "ShopliveStreamerEvent.stateChanged(.\(state.logLabel))")
            onStateChanged?(state)

        case .error(let error):
            shopliveLog(.error,
                "ShopliveStreamerEvent.error(code: .\(error.code.logLabel), isRecoverable: \(error.isRecoverable)) — \(error.message)")

        @unknown default:
            shopliveLog(.event, "Unknown ShopliveStreamerEvent — an SDK update added a new case")
        }
    }
}
