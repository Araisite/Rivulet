// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//  How far into a show or season someone is, in the words every app shows: a show page's
//  "2 seasons · 13 episodes left", and a season's check mark or number left.

import Foundation

/// A season's place in its picker: finished, or how many episodes are left.
enum SeasonProgress: Equatable, Sendable {
    case finished
    case left(Int)

    init?(_ season: MediaItem) {
        guard season.kind == .season else { return nil }
        if let progress = season.childProgress, progress.total > 0 {
            self = progress.left > 0 ? .left(progress.left) : .finished
        } else if season.isWatched {
            // A server that only counts what is unplayed sends no count for a finished season.
            self = .finished
        } else {
            return nil
        }
    }

    /// For a menu that draws text only.
    var text: String {
        switch self {
        case .finished: String(localized: "Watched")
        case .left(let count): String(localized: "\(count) left")
        }
    }
}

extension ChildProgress {
    var left: Int { max(0, total - played) }
}

enum SeriesProgress {
    /// The real seasons among a show's children: Specials are not one.
    static func seasonCount(_ children: [MediaItem]) -> Int {
        children.count { $0.kind == .season && $0.seasonNumber != 0 }
    }

    /// "2 seasons", then "13 episodes left" once the show is started, or "24 episodes" when it is
    /// untouched or finished. Either part is left out when the server didn't say.
    static func parts(seasons: Int?, progress: ChildProgress?) -> [String] {
        var parts: [String] = []
        if let seasons, seasons > 0 { parts.append(String(localized: "\(seasons) seasons")) }
        if let progress, progress.total > 0 {
            let started = progress.unplayedOnly == true || (progress.played > 0 && progress.left > 0)
            parts.append(started ? String(localized: "\(progress.left) episodes left")
                                 : String(localized: "\(progress.total) episodes"))
        }
        return parts
    }
}

extension MediaItem {
    /// A season in a text-only picker: "Season 2 · 5 left".
    var seasonLabelWithProgress: String {
        [seasonLabel, SeasonProgress(self)?.text].compactMap { $0 }.joined(separator: " · ")
    }
}
