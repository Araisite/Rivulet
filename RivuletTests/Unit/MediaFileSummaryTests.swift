// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import XCTest
@testable import Rivulet

/// The details line under a poster, and the file facts each server's list gives it.
@MainActor
final class MediaFileSummaryTests: XCTestCase {
    private let base = URL(string: "http://s:8096")!

    private func plex(_ json: String) throws -> MediaItem {
        let meta = try JSONDecoder().decode(PlexMetadata.self, from: Data(json.utf8))
        return PlexMediaMapper.item(meta, providerID: "plex:abc", serverURL: "http://s", authToken: "t")
    }

    private func gigabytes(_ value: Double) -> String { MediaFileSummary.sizeText(Int64(value * 1_000_000_000)) }

    func test_plexMovie_namesYearQualityAndSize() throws {
        let item = try plex(#"{"ratingKey":"7","type":"movie","title":"Heat","year":1995,"Media":[{"id":1,"videoResolution":"4k","Part":[{"id":1,"size":24310000000}]}]}"#)
        XCTAssertEqual(item.file, MediaFileSummary(tier: 2160, size: 24_310_000_000))
        XCTAssertEqual(item.tileDetails, "1995 · 4K · \(gigabytes(24.31))")
    }

    func test_plexMovie_describesTheVersionThatPlays_andAddsUpItsParts() throws {
        let item = try plex(#"{"ratingKey":"7","type":"movie","title":"Heat","Media":[{"id":1,"videoResolution":"720","Part":[{"id":1,"size":2000000000}]},{"id":2,"videoResolution":"1080","Part":[{"id":2,"size":4000000000},{"id":3,"size":5000000000}]}]}"#)
        XCTAssertEqual(item.file, MediaFileSummary(tier: 1080, size: 9_000_000_000))
    }

    func test_plexMovie_withoutMedia_showsTheYearAlone() throws {
        let item = try plex(#"{"ratingKey":"7","type":"movie","title":"Heat","year":1995}"#)
        XCTAssertNil(item.file)
        XCTAssertEqual(item.tileDetails, "1995")
    }

    func test_jellyfinMovie_readsItsSources() {
        let json = #"{"Id":"m1","Name":"Heat","Type":"Movie","ProductionYear":1995,"MediaSources":[{"Id":"a","Size":9000000000,"MediaStreams":[{"Index":0,"Type":"Video","Codec":"h264","Height":800}]}]}"#
        let item = JellyfinMediaMapper.item(JellyfinFixtures.decode(json), providerID: "jellyfin:srv", baseURL: base)
        XCTAssertEqual(item.file, MediaFileSummary(tier: 1080, size: 9_000_000_000))
    }

    func test_embyMovie_readsItsSources() throws {
        let sources = [2_000_000_000, 60_000_000_000].enumerated().map { index, size in
            #"{"Id":"s\#(index)","Size":\#(size),"MediaStreams":[{"Index":0,"Type":"Video","Codec":"hevc","Height":\#(index == 0 ? 720 : 2160)}]}"#
        }
        let json = #"{"Id":"1","Name":"Heat","Type":"Movie","MediaSources":[\#(sources.joined(separator: ","))]}"#
        let item = try EmbyMediaMapper.item(EmbyTestJSON.decode(json), providerID: "emby:srv", baseURL: base)
        XCTAssertEqual(item.file, MediaFileSummary(tier: 2160, size: 60_000_000_000))
    }

    func test_onlyMovieLists_askForSources() {
        XCTAssertTrue(JellyfinProvider.movieListFields.value?.hasSuffix(",MediaSources") == true)
        XCTAssertFalse(JellyfinProvider.listFields.value?.contains("MediaSources") == true)
        XCTAssertTrue(EmbyProvider.movieListFields.value?.hasSuffix(",MediaSources") == true)
        XCTAssertFalse(EmbyProvider.listFields.value?.contains("MediaSources") == true)
    }

    func test_sizeText_usesTheLocaleAndOneDecimal() {
        let english = Locale(identifier: "en_US")
        XCTAssertEqual(MediaFileSummary.sizeText(24_310_000_000, locale: english), "24.3 GB")
        XCTAssertEqual(MediaFileSummary.sizeText(700_400_000, locale: english), "700 MB")
        XCTAssertTrue(MediaFileSummary.sizeText(24_310_000_000, locale: Locale(identifier: "fr_FR")).hasPrefix("24,3"))
    }

    func test_nothingKnown_isNoSummary() {
        XCTAssertNil(MediaFileSummary(tier: 0, size: 0))
        XCTAssertNil(MediaFileSummary(tier: 0, size: nil))
    }

    func test_itemStoredBeforeTheField_stillDecodes() throws {
        var stored = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(
            plex(#"{"ratingKey":"7","type":"movie","title":"Heat","Media":[{"id":1,"videoResolution":"4k"}]}"#))) as? [String: Any])
        XCTAssertNotNil(stored.removeValue(forKey: "file"))
        let item = try JSONDecoder().decode(MediaItem.self, from: JSONSerialization.data(withJSONObject: stored))
        XCTAssertNil(item.file)
    }
}
