// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//  When a library grid's failed first page shows its own error under the header.

import XCTest
@testable import Rivulet

@MainActor
final class LibraryGridFailureTests: XCTestCase {

    private func shows(loaded: Int = 0, browsing: Bool = false, filtered: Bool = false,
                       collections: Bool = false) -> Bool {
        PlexHomeViewController.showsGridError(loadedSlots: loaded, isBrowsing: browsing,
                                              filterActive: filtered, showsCollections: collections)
    }

    func test_browse_showsError() {
        XCTAssertTrue(shows(browsing: true))
    }

    func test_activeFilter_showsError() {
        XCTAssertTrue(shows(filtered: true))
    }

    func test_recommendedUnfiltered_keepsItsRows() {
        XCTAssertFalse(shows())
    }

    func test_tilesAlreadyUp_showsNoError() {
        XCTAssertFalse(shows(loaded: 60, browsing: true, filtered: true))
    }

    func test_collectionsView_showsNoError() {
        XCTAssertFalse(shows(browsing: true, collections: true))
    }
}
