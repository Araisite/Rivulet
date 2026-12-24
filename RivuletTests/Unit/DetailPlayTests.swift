// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import XCTest
@testable import Rivulet

/// The resume prompt's rule and the detail pages' poster menu.
@MainActor
final class DetailPlayTests: XCTestCase {

    private func item(_ kind: MediaKind = .movie, provider: String = "plex:test",
                      offset: TimeInterval = 0, played: Bool = false) -> MediaItem {
        MediaItem(
            ref: MediaItemRef(providerID: provider, itemID: "1"), kind: kind, title: "Title", sortTitle: nil,
            overview: nil, year: nil, runtime: 6000, parentRef: nil, grandparentRef: nil, episodeNumber: nil,
            seasonNumber: nil, childProgress: nil,
            userState: MediaUserState(isPlayed: played, viewOffset: offset, isFavorite: false, lastViewedAt: nil),
            artwork: MediaArtwork(poster: nil, backdrop: nil, thumbnail: nil, logo: nil),
            parentArtwork: nil, grandparentArtwork: nil)
    }

    func test_prompt_asksOnlyForAResumePointWithTheSettingOn() {
        XCTAssertTrue(ResumePrompt.isNeeded(for: item(offset: 3000), enabled: true))
        XCTAssertFalse(ResumePrompt.isNeeded(for: item(offset: 3000), enabled: false))
        XCTAssertFalse(ResumePrompt.isNeeded(for: item(), enabled: true))
        XCTAssertFalse(ResumePrompt.isNeeded(for: item(offset: 30), enabled: true), "under the 2% floor")
        XCTAssertFalse(ResumePrompt.isNeeded(for: item(offset: 5900), enabled: true), "past the 90% ceiling")
    }

    func test_prompt_neverAsksFromTheBeginning_andAsksOnARewatch() {
        XCTAssertFalse(ResumePrompt.isNeeded(for: item(offset: 3000), fromBeginning: true, enabled: true))
        XCTAssertTrue(ResumePrompt.isNeeded(for: item(offset: 3000, played: true), enabled: true))
    }

    func test_isPlayable_needsATitleOnAServer() {
        XCTAssertTrue(DetailTileMenu.isPlayable(item(.show)))
        XCTAssertFalse(DetailTileMenu.isPlayable(item(.collection)))
        XCTAssertFalse(DetailTileMenu.isPlayable(item(provider: TMDBMediaMapper.providerID)))
    }

    func test_posterMenu_dropsDeleteAndItsEmptyGroup() {
        let info = TileMenuAction(title: "More Info", systemImage: "info.circle") {}
        let delete = TileMenuAction(title: "Delete", systemImage: "trash", destructive: true) {}
        XCTAssertEqual(DetailTileMenu.withoutDelete([[info], [delete]]).map { $0.map(\.title) }, [[info.title]])
    }
}
