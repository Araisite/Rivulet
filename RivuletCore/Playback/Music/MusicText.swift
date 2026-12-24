// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2026 Bain Gurley

import Foundation

nonisolated enum MusicText {
    /// Play for music. Its own key: a film's "Play" reads "watch" in some languages (French "Regarder").
    static var play: String { String(localized: "music.play", defaultValue: "Play") }
}
