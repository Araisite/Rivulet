// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//
//  LibraryFilter.swift
//  Rivulet
//
//  What a video library page can narrow its Titles grid by: genre, decade,
//  quality, codec, unwatched, in progress and a title search. Session state per library, except
//  Unwatched, which is remembered (#618); every provider maps it onto its own query.
//

import Foundation

struct LibraryGenre: Hashable, Sendable {
    /// The provider's own genre id (Plex tag id, Jellyfin and Emby item id).
    let id: String
    let name: String
}

/// A picture quality to narrow a library to. A server offers only what it can filter by.
enum LibraryQuality: String, CaseIterable, Sendable {
    case uhd4K, hd1080, hdr, dolbyVision

    /// Format names, the same in every language.
    var title: String {
        switch self {
        case .uhd4K: "4K"
        case .hd1080: "1080p"
        case .hdr: "HDR"
        case .dolbyVision: "Dolby Vision"
        }
    }
}

struct LibraryFilter: Equatable, Sendable {
    var genre: LibraryGenre?
    /// First year of the decade, e.g. 1990.
    var decade: Int?
    var quality: LibraryQuality?
    /// The server's own name for a video codec, e.g. "hevc".
    var codec: String?
    /// Titles matching this text, by the server's own search; nil or trimmed text, never blank.
    var search: String?
    var unwatchedOnly = false
    /// Favorites only: no server is asked for it (`FavoritesPage.filtered` applies it).
    var watchedOnly = false
    /// Shows with some episodes watched and some left. Plex only (`LibraryFilterOptions.offersInProgress`).
    var inProgressOnly = false

    /// The choices about what has been watched, of which one holds at a time.
    enum Watched: Hashable, Sendable { case all, unwatched, inProgress, watched }

    var watched: Watched {
        get { unwatchedOnly ? .unwatched : inProgressOnly ? .inProgress : watchedOnly ? .watched : .all }
        set {
            unwatchedOnly = newValue == .unwatched
            inProgressOnly = newValue == .inProgress
            watchedOnly = newValue == .watched
        }
    }

    static let none = LibraryFilter()

    /// Where iOS and Mac remember a library's Unwatched choice; tvOS keeps it per profile.
    static func unwatchedOnlyKey(_ libraryKey: String) -> String { "libraryUnwatchedOnly.\(libraryKey)" }

    static func watchedOnlyKey(_ libraryKey: String) -> String { "libraryWatchedOnly.\(libraryKey)" }

    /// A library's starting filter: its remembered Unwatched (and, on Favorites, Watched) choice, nothing else.
    static func remembered(_ libraryKey: String, defaults: UserDefaults = .standard) -> LibraryFilter {
        LibraryFilter(unwatchedOnly: defaults.bool(forKey: unwatchedOnlyKey(libraryKey)),
                      watchedOnly: defaults.bool(forKey: watchedOnlyKey(libraryKey)))
    }

    static func remember(_ filter: LibraryFilter, for libraryKey: String, defaults: UserDefaults = .standard) {
        defaults.set(filter.unwatchedOnly, forKey: unwatchedOnlyKey(libraryKey))
        defaults.set(filter.watchedOnly, forKey: watchedOnlyKey(libraryKey))
    }

    var isActive: Bool { self != .none }

    /// Every choice off but the search, which has a control of its own.
    var cleared: LibraryFilter { LibraryFilter(search: search) }

    /// `text` as a search: trimmed, nil when blank.
    static func searchText(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Every year of the decade, for servers that filter by a year list.
    var decadeYears: [Int] { decade.map { Array($0..<($0 + 10)) } ?? [] }

    /// "1990s"; German reads "1990er". The year goes in as text: a number takes the locale's grouping ("1.990er").
    static func decadeTitle(_ decade: Int) -> String { String(localized: "library.decade", defaultValue: "\(String(decade))s") }
}

struct LibraryFilterOptions: Equatable, Sendable {
    var genres: [LibraryGenre] = []
    /// Decades present, newest first.
    var decades: [Int] = []
    var qualities: [LibraryQuality] = []
    /// Video codecs present, by the server's names.
    var codecs: [String] = []
    /// The page can narrow to what is watched too (Favorites); a library's server has no such filter.
    var offersWatched = false
    /// The server can list the shows that are partly watched.
    var offersInProgress = false

    static func decades(fromYears years: [Int]) -> [Int] {
        Array(Set(years.filter { $0 > 0 }.map { $0 / 10 * 10 })).sorted(by: >)
    }
}
