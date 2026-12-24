// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//
//  HomeContinueWatchingCarryOverTests.swift
//  RivuletTests
//
//  The cached Continue Watching row stays until the first fetch says there is none (#236).
//

import XCTest
@testable import Rivulet

final class HomeContinueWatchingCarryOverTests: XCTestCase {

    func test_continueWatching_carriesOverUntilItsFirstFetch() {
        XCTAssertTrue(PlexDataStore.carriesOverContinueWatching(hasFetched: false, isHidden: false))
    }

    func test_continueWatching_isDroppedOnceAFetchSaysThereIsNone() {
        // Otherwise a stale row re-persists itself on every projection.
        XCTAssertFalse(PlexDataStore.carriesOverContinueWatching(hasFetched: true, isHidden: false))
    }

    func test_continueWatching_hiddenRowIsNotCarried() {
        XCTAssertFalse(PlexDataStore.carriesOverContinueWatching(hasFetched: false, isHidden: true))
    }

    // MARK: Library rows at launch

    private func row(_ id: String, library: String?, isContinueWatching: Bool = false) -> CachedHomeHub {
        CachedHomeHub(id: id, title: id, isContinueWatching: isContinueWatching, hubKey: nil,
                      hubIdentifier: id, totalSize: nil, items: [], libraryKey: library)
    }

    /// Continue Watching is fetched before the library list: its answer must not take the cached rows off Home.
    func test_libraryRows_stayWhileTheLibrariesAreUnknown() {
        let rail = [row("cw", library: nil, isContinueWatching: true), row("movies", library: "1"), row("shows", library: "2")]
        XCTAssertEqual(PlexDataStore.cachedLibraryRows(rail, pinnedLibraries: nil).map(\.id), ["movies", "shows"])
    }

    func test_libraryRows_leaveWithTheirLibrary() {
        let rail = [row("movies", library: "1"), row("shows", library: "2"), row("old", library: nil)]
        XCTAssertEqual(PlexDataStore.cachedLibraryRows(rail, pinnedLibraries: ["2"]).map(\.id), ["shows", "old"])
    }
}
