// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import XCTest
@testable import Rivulet

/// Hide Spoilers: an unwatched episode's own still is never the picture picked for it.
@MainActor
final class SpoilerArtworkTests: XCTestCase {

    private func url(_ name: String) -> URL { URL(string: "http://x/\(name)")! }

    private func item(_ kind: MediaKind, played: Bool = false, offset: TimeInterval = 0,
                      showArt: Bool = true) -> MediaItem {
        MediaItem(
            ref: MediaItemRef(providerID: "jellyfin:x", itemID: "1"), kind: kind, title: "T", sortTitle: nil,
            overview: nil, year: nil, runtime: 1800, parentRef: nil, grandparentRef: nil,
            episodeNumber: 1, seasonNumber: 1, childProgress: nil,
            userState: MediaUserState(isPlayed: played, viewOffset: offset, isFavorite: false, lastViewedAt: nil),
            artwork: MediaArtwork(poster: url("still"), backdrop: url("ownBackdrop"),
                                  thumbnail: url("still"), logo: nil),
            parentArtwork: nil,
            grandparentArtwork: showArt
                ? MediaArtwork(poster: url("showPoster"), backdrop: url("showBackdrop"), thumbnail: nil, logo: nil)
                : nil)
    }

    private let episode = PlexMetadata(ratingKey: "1", type: "episode", title: "Pilot", thumb: "/still",
                                       grandparentThumb: "/showPoster", grandparentArt: "/showArt")

    private func hide(_ on: Bool) { UserDefaults.standard.set(on, forKey: Spoilers.key) }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: Spoilers.key)
        super.tearDown()
    }

    private func assertChoices(_ item: MediaItem, card: String?, hero: String?, thumbnail: String?,
                               extra: String?, shelfPoster: String, shelfWide: String,
                               file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(ContinueWatchingCell.TitleArtwork(item).still, card.map(url), "card", file: file, line: line)
        let request = item.heroBackdropRequest()
        XCTAssertEqual(request.backdropURL, hero.map(url), "hero", file: file, line: line)
        XCTAssertEqual(request.thumbnailURL, thumbnail.map(url), "thumbnail", file: file, line: line)
        XCTAssertEqual(BelowFoldContentLoader.extraFallbackArt(for: item), extra.map(url), "extra",
                       file: file, line: line)
        let shelf = TopShelfMapper.items(from: [item])[0]
        XCTAssertEqual(shelf.imageURL, shelfPoster.isEmpty ? "" : url(shelfPoster).absoluteString,
                       "shelf poster", file: file, line: line)
        XCTAssertEqual(shelf.wideImageURL, shelfWide.isEmpty ? "" : url(shelfWide).absoluteString,
                       "shelf wide", file: file, line: line)
    }

    func test_hiddenEpisodeUsesShowArtwork() {
        hide(true)
        assertChoices(item(.episode), card: "showBackdrop", hero: "showBackdrop", thumbnail: "showPoster",
                      extra: "showBackdrop", shelfPoster: "showPoster", shelfWide: "showBackdrop")
    }

    func test_hiddenEpisodeWithoutShowArtworkHasNoPicture() {
        hide(true)
        assertChoices(item(.episode, showArt: false), card: nil, hero: nil, thumbnail: nil,
                      extra: nil, shelfPoster: "", shelfWide: "")
    }

    func test_settingOffAndStartedOrMovieAreUnchanged() {
        func check(_ item: MediaItem, line: UInt = #line) {
            assertChoices(item, card: "showBackdrop", hero: "ownBackdrop", thumbnail: "still", extra: "still",
                          shelfPoster: item.kind == .episode ? "showPoster" : "still",
                          shelfWide: "ownBackdrop", line: line)
        }
        hide(false)
        check(item(.episode))
        hide(true)
        check(item(.episode, played: true))
        check(item(.episode, offset: 600))
        check(item(.movie))
    }

    func test_plexMetadata() {
        func paths() -> [String] {
            let request = episode.heroBackdropRequest(serverURL: "http://x", authToken: "t")
            let shelf = TopShelfMapper.items(from: [episode], serverURL: "http://x", token: "t")[0]
            return [request.backdropURL?.path, request.thumbnailURL?.path,
                    URL(string: shelf.imageURL)?.path, URL(string: shelf.wideImageURL)?.path].compactMap { $0 }
        }
        hide(false)
        XCTAssertEqual(paths(), ["/showArt", "/still", "/showPoster", "/showArt"])
        hide(true)
        XCTAssertEqual(paths(), ["/showArt", "/showPoster", "/showPoster", "/showArt"])
    }
}
