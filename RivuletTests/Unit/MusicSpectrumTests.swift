// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import XCTest
@testable import Rivulet

final class MusicSpectrumTests: XCTestCase {
    private func loudestBand(_ hertz: Double) -> Int? {
        let tone = (0..<2048).map { Float(0.1 * sin(2 * .pi * hertz * Double($0) / 44_100)) }
        let levels = MusicSpectrum.shared.levels(of: tone, rate: 44_100)
        return levels.max().flatMap(levels.firstIndex(of:))
    }

    func test_aHigherNoteLightsAHigherBar() throws {
        let bands = try [60.0, 440, 5000, 14_000].map { try XCTUnwrap(loudestBand($0)) }
        XCTAssertEqual(bands, bands.sorted())
        XCTAssertEqual(Set(bands).count, 4)
    }

    func test_silenceIsFlat() {
        let levels = MusicSpectrum.shared.levels(of: [Float](repeating: 0, count: 2048), rate: 44_100)
        XCTAssertEqual(levels, [Float](repeating: 0, count: MusicSpectrum.bandCount))
    }

    func test_barsRiseFasterThanTheyFallAndEndFlat() {
        var bars = MusicSpectrumBars()
        let loud = [Float](repeating: 1, count: MusicSpectrum.bandCount)
        bars.follow(loud, after: 0.05)
        let risen = bars.levels[0]
        bars.follow(nil, after: 0.05)
        XCTAssertGreaterThan(risen, 0.6)
        XCTAssertGreaterThan(bars.levels[0], risen * 0.6)
        for _ in 0..<60 { bars.follow(nil, after: 0.05) }
        XCTAssertTrue(bars.isFlat)
        XCTAssertTrue(bars.path(in: CGRect(x: 0, y: 0, width: 320, height: 60)).isEmpty)
    }
}
