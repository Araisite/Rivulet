// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import UIKit

/// Play/Pause on a detail page, claimed as a pair: an Ended that travels up without its Began
/// makes the system close a page of its own accord (see `PlexHomeViewController.pressesBegan`).
struct PlayPausePress {
    private var isClaimed = false

    static func isIn(_ presses: Set<UIPress>) -> Bool { presses.contains { $0.type == .playPause } }

    /// Call when the page acts on the press.
    mutating func claim() { isClaimed = true }

    /// True when these presses finish a claimed one, and must not reach `super`.
    mutating func finishes(_ presses: Set<UIPress>) -> Bool {
        guard isClaimed, Self.isIn(presses) else { return false }
        isClaimed = false
        return true
    }
}
