// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import XCTest
@testable import Rivulet

final class ThroughputCacheTests: XCTestCase {
    private func key(_ host: String = "plex.local:32400", network: String = "wifi", away: Bool = false) -> ThroughputCache.Key {
        ThroughputCache.Key(host: host, network: network, isAwayPath: away)
    }

    func test_reading_standsForTenMinutes() {
        let cache = ThroughputCache()
        let measured = Date(timeIntervalSince1970: 1_000_000)
        cache.store((kbps: 20000, at: measured), for: key())
        XCTAssertEqual(cache.reading(for: key(), now: measured.addingTimeInterval(599))?.kbps, 20000)
        XCTAssertNil(cache.reading(for: key(), now: measured.addingTimeInterval(600)))
    }

    func test_reading_belongsToOneServerOnOneNetwork() {
        let cache = ThroughputCache()
        cache.store((kbps: 20000, at: Date()), for: key())
        XCTAssertNil(cache.reading(for: key("other.local:32400")))
        XCTAssertNil(cache.reading(for: key(network: "ethernet")))
        XCTAssertNil(cache.reading(for: key(away: true)))
        cache.forget(key())
        XCTAssertNil(cache.reading(for: key()))
    }

    func test_key_isTheServerNotTheFile() {
        let server = ThroughputCache.Key(serverURL: "http://Plex.local:32400")
        XCTAssertNotNil(server)
        XCTAssertEqual(server, ThroughputCache.Key(serverURL: "http://plex.local:32400/library/parts/1/file.mkv?X-Plex-Token=t"))
        XCTAssertNotEqual(server, ThroughputCache.Key(serverURL: "http://plex.local:8096"))
        XCTAssertNil(ThroughputCache.Key(serverURL: ""))
    }
}
