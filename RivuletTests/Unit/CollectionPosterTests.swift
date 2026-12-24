// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2026 Bain Gurley

import XCTest
@testable import Rivulet

@MainActor
final class CollectionPosterTests: XCTestCase {
    private func item(_ kind: MediaKind, members: Int? = nil) -> MediaItem {
        MediaItem(ref: MediaItemRef(providerID: "p", itemID: "1"), kind: kind, title: "T", sortTitle: nil, overview: nil,
                  year: nil, runtime: nil, parentRef: nil, grandparentRef: nil, episodeNumber: nil, seasonNumber: nil,
                  childProgress: nil, userState: MediaItem.gridPlaceholder.userState, artwork: MediaItem.gridPlaceholder.artwork,
                  parentArtwork: nil, grandparentArtwork: nil, memberCount: members)
    }

    func test_onlyACollectionWearsTheBadge() {
        let cell = PosterCell(frame: CGRect(x: 0, y: 0, width: 300, height: 480))
        cell.configure(item: item(.collection, members: 12))
        XCTAssertEqual(cell.collectionBadgeText, "12")
        cell.configure(item: item(.movie))
        XCTAssertNil(cell.collectionBadgeText, "a reused cell drops it")
    }

    func test_switchOffersCollectionsOnlyWhereThereAreSome() {
        let control = LibraryPageSwitchView(page: .browse, offersCollections: false)
        XCTAssertEqual(control.shownPages, [.recommended, .browse])
        control.offersCollections = true
        XCTAssertEqual(control.shownPages, [.recommended, .browse, .collections])
        control.offersCollections = false
        XCTAssertEqual(control.shownPages, [.recommended, .browse])
    }
}
