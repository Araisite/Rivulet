// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

// The "Resume or Restart Prompt" setting: the one question every Play that would resume goes through.

import UIKit

@MainActor
enum ResumePrompt {
    static var isEnabled: Bool { UserDefaults.standard.bool(forKey: "promptResumeOrRestart") }

    /// Whether playing `item` asks first: the setting is on, the item has a resume point, and the
    /// viewer has not already chosen to start over.
    static func isNeeded(for item: MediaItem, fromBeginning: Bool = false, enabled: Bool? = nil) -> Bool {
        (enabled ?? isEnabled) && !fromBeginning && item.isInProgress && item.userState.viewOffset > 0
    }

    /// Calls `play` at once, or after the prompt when one is needed. Cancel plays nothing.
    static func ask(for item: MediaItem, fromBeginning: Bool = false, from presenter: UIViewController,
                    play: @escaping (_ fromBeginning: Bool) -> Void) {
        guard isNeeded(for: item, fromBeginning: fromBeginning) else { return play(fromBeginning) }
        present(offsetMs: Int(item.userState.viewOffset * 1000), from: presenter, play: play)
    }

    /// The same for the Plex hero, whose items are still the server's own type.
    static func ask(for item: PlexMetadata, fromBeginning: Bool, from presenter: UIViewController,
                    play: @escaping (_ fromBeginning: Bool) -> Void) {
        guard isEnabled, !fromBeginning, item.isInProgress, let offsetMs = item.viewOffset, offsetMs > 0
        else { return play(fromBeginning) }
        present(offsetMs: offsetMs, from: presenter, play: play)
    }

    private static func present(offsetMs: Int, from presenter: UIViewController,
                                play: @escaping (_ fromBeginning: Bool) -> Void) {
        // Home plays for the episode page above it, and a covered controller cannot present.
        let host = presenter.topmostPresented
        // A second press while the first was still finding its episode: one question is enough.
        guard !(host is UIAlertController) || host.isBeingDismissed else { return }
        let alert = UIAlertController(
            title: String(localized: "Resume Playback?"),
            message: nil,
            preferredStyle: .actionSheet
        )
        alert.addAction(UIAlertAction(title: String(localized: "Resume from \(PlexMetadata.formatResumeTime(offsetMs))"), style: .default) { _ in
            play(false)
        })
        alert.addAction(UIAlertAction(title: String(localized: "Start from Beginning"), style: .default) { _ in
            play(true)
        })
        alert.addAction(UIAlertAction(title: String(localized: "Cancel"), style: .cancel))
        host.present(alert, animated: true)
    }
}
