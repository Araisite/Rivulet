// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import XCTest
@testable import Rivulet

@MainActor
final class PosterCaptionTests: XCTestCase {
    func test_eachSettingShowsItsOwnLine() {
        typealias Lines = PosterCaption.Lines
        XCTAssertEqual(PosterCaption.lines(title: "Dune", year: 2021, titles: true, years: true), Lines(title: "Dune", year: "2021"))
        XCTAssertEqual(PosterCaption.lines(title: "Dune", year: 2021, titles: true, years: false), Lines(title: "Dune"))
        XCTAssertEqual(PosterCaption.lines(title: "Dune", year: 2021, titles: false, years: true), Lines(year: "2021"))
        XCTAssertNil(PosterCaption.lines(title: "Dune", year: 2021, titles: false, years: false))
    }

    /// A title with no year still has a caption row, or its artwork would sit lower than its neighbours'.
    func test_aMissingYearKeepsTheRow() {
        XCTAssertNotNil(PosterCaption.lines(title: "Dune", year: nil, titles: false, years: true))
    }

    func test_rowHeightFollowsTheLines() {
        XCTAssertEqual(MediaRowMetrics.posterCaptionSpace(titles: false, years: false), 0)
        XCTAssertEqual(MediaRowMetrics.posterCaptionSpace(titles: true, years: false), MediaRowMetrics.posterCaptionHeight)
        XCTAssertEqual(MediaRowMetrics.posterCaptionSpace(titles: false, years: true), MediaRowMetrics.posterCaptionHeight)
        XCTAssertEqual(MediaRowMetrics.posterCaptionSpace(titles: true, years: true),
                       MediaRowMetrics.posterCaptionHeight + MediaRowMetrics.posterYearHeight)
    }
}
