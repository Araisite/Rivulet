// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import XCTest
@testable import Rivulet

/// The TMDB id the ratings Worker is asked by: the title's own, else TMDB find by IMDb id.
final class RatingsTMDBFallbackTests: XCTestCase {

    private actor Calls {
        var made: [[String: String]] = []
        func add(_ ids: [String: String]) { made.append(ids) }
    }

    func test_ownTMDBID_skipsTheLookup() async {
        let calls = Calls()
        let id = await RatingsClient.tmdbID(["tmdb": "603", "imdb": "tt0133093"], kind: .movie) { ids, _ in
            await calls.add(ids); return "1"
        }
        XCTAssertEqual(id, "603")
        let made = await calls.made
        XCTAssertTrue(made.isEmpty)
    }

    func test_imdbOnlyMovie_findsTheTMDBID() async {
        let id = await RatingsClient.tmdbID(["imdb": "tt0133093"], kind: .movie) { ids, kind in
            ids["imdb"] == "tt0133093" && kind == .movie ? "603" : nil
        }
        XCTAssertEqual(id, "603")
    }

    func test_noIMDbOrTMDB_asksNothing() async {
        let calls = Calls()
        let movie = await RatingsClient.tmdbID(["tvdb": "1"], kind: .movie) { ids, _ in await calls.add(ids); return "1" }
        let none = await RatingsClient.tmdbID([:], kind: .show) { ids, _ in await calls.add(ids); return "1" }
        XCTAssertNil(movie)
        XCTAssertNil(none)
        let made = await calls.made
        XCTAssertTrue(made.isEmpty)
    }

    func test_showWithTVDBOnly_isLookedUp() async {
        let id = await RatingsClient.tmdbID(["tvdb": "81189"], kind: .show) { _, _ in "1396" }
        XCTAssertEqual(id, "1396")
    }

    func test_lookupMissOrJunk_givesNil() async {
        let miss = await RatingsClient.tmdbID(["imdb": "tt1"], kind: .movie) { _, _ in nil }
        let junk = await RatingsClient.tmdbID(["imdb": "tt1"], kind: .movie) { _, _ in "tt1" }
        let badOwn = await RatingsClient.tmdbID(["tmdb": "abc"], kind: .movie) { _, _ in nil }
        XCTAssertNil(miss)
        XCTAssertNil(junk)
        XCTAssertNil(badOwn)
    }

    // MARK: Score

    private final class WorkerStub: URLProtocol {
        nonisolated(unsafe) static var status = 200
        static let body = Data(#"{"ratings":[{"source":"imdb","value":8.7}]}"#.utf8)
        override class func canInit(with request: URLRequest) -> Bool { true }
        override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
        override func startLoading() {
            let response = HTTPURLResponse(url: request.url!, statusCode: Self.status, httpVersion: nil, headerFields: nil)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Self.status == 200 ? Self.body : Data())
            client?.urlProtocolDidFinishLoading(self)
        }
        override func stopLoading() {}
    }

    private func scores(workerStatus: Int, tmdb: Double?) async -> [MediaRating] {
        WorkerStub.status = workerStatus
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [WorkerStub.self]
        let client = RatingsClient(session: URLSession(configuration: config), tmdbScore: { id, _ in id == "603" ? tmdb : nil })
        let detail = MediaItemDetail(
            item: MediaItem(
                ref: MediaItemRef(providerID: "plex:a", itemID: "1"), kind: .movie, title: "The Matrix", sortTitle: nil,
                overview: nil, year: 1999, runtime: nil, parentRef: nil, grandparentRef: nil, episodeNumber: nil,
                seasonNumber: nil, childProgress: nil, userState: MediaUserState(isPlayed: false, viewOffset: 0, isFavorite: false, lastViewedAt: nil),
                artwork: MediaArtwork(poster: nil, backdrop: nil, thumbnail: nil, logo: nil),
                parentArtwork: nil, grandparentArtwork: nil, externalIDs: ["tmdb": "603"]),
            tagline: nil, genres: [], studios: [], cast: [], directors: [], writers: [], chapters: [],
            mediaSources: [], trailerURL: nil, contentRating: nil, nextEpisode: nil, collections: [], externalIDs: ["tmdb": "603"])
        return await client.ratings(for: detail)
    }

    /// A self-build can't attest, so the Worker refuses it: TMDB's own score stands in.
    func test_refusedWorker_givesTheTMDBScore() async {
        let refused = await scores(workerStatus: 401, tmdb: 8.2)
        XCTAssertEqual(refused.map(\.source), [.tmdb])
        XCTAssertEqual(refused.first?.value, 8.2)
        let nothing = await scores(workerStatus: 401, tmdb: nil)
        XCTAssertTrue(nothing.isEmpty)
    }

    func test_answeringWorker_isUsedAlone() async {
        let answered = await scores(workerStatus: 200, tmdb: 8.2)
        XCTAssertEqual(answered.map(\.source), [.imdb])
    }
}
