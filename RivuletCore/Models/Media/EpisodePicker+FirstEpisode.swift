// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

// Where Watch from Beginning starts on a show or season, which has no file of its own.

import Foundation

extension EpisodePicker {

    /// The first episode of a show (specials only when it has nothing else) or of a season.
    /// A movie or episode is its own answer. Nil when nothing playable was found.
    static func firstEpisode(of item: MediaItem, provider: any MediaProvider) async -> MediaItem? {
        switch item.kind {
        case .movie, .episode:
            return item
        case .season:
            return firstEpisode(in: (try? await provider.children(of: item.ref)) ?? [], season: item.seasonNumber)
        case .show:
            guard let children = try? await provider.children(of: item.ref) else { return nil }
            // A season can be listed with no episodes in it.
            for season in seasonsFromFirst(children) {
                // A failed read must not pass for an empty season, or a later one would start instead.
                guard let episodes = try? await provider.children(of: season.ref) else { return nil }
                if let first = firstEpisode(in: episodes, season: season.seasonNumber) { return first }
            }
            return nil
        default:
            return nil
        }
    }

    /// Numbered seasons in order, then the rest (Specials, or a season with no number).
    static func seasonsFromFirst(_ children: [MediaItem]) -> [MediaItem] {
        let seasons = children.filter { $0.kind == .season }
        let numbered = seasons.filter { ($0.seasonNumber ?? 0) > 0 }
            .sorted { ($0.seasonNumber ?? 0) < ($1.seasonNumber ?? 0) }
        return numbered + seasons.filter { ($0.seasonNumber ?? 0) <= 0 }
    }

    /// A special the server lists inside a season carries its own season number and is passed over.
    static func firstEpisode(in children: [MediaItem], season: Int?) -> MediaItem? {
        let episodes = children.filter { $0.kind == .episode }
        let own = season == nil ? episodes : episodes.filter { $0.seasonNumber == season }
        return inPlaybackOrder(own.isEmpty ? episodes : own).first
    }
}
