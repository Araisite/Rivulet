// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import UIKit
import XCTest
@testable import Rivulet

/// A show's progress in words, the episodes either side of one, and what Hide Spoilers covers.
@MainActor
final class SeriesProgressTests: XCTestCase {

    private func item(_ id: String, _ kind: MediaKind, season: Int? = nil, number: Int? = nil, parent: String? = nil,
                      played: Bool = false, offset: TimeInterval = 0, progress: ChildProgress? = nil,
                      providerID: String = "stub") -> MediaItem {
        func ref(_ id: String) -> MediaItemRef { MediaItemRef(providerID: providerID, itemID: id) }
        return MediaItem(
            ref: ref(id), kind: kind, title: id, sortTitle: nil, overview: "What happens", year: nil, runtime: 1800,
            parentRef: parent.map(ref), grandparentRef: kind == .episode ? ref("show") : nil,
            episodeNumber: number, seasonNumber: season, childProgress: progress,
            userState: MediaUserState(isPlayed: played, viewOffset: offset, isFavorite: false, lastViewedAt: nil),
            artwork: MediaArtwork(poster: nil, backdrop: nil, thumbnail: nil, logo: nil),
            parentArtwork: nil, grandparentArtwork: nil)
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: Spoilers.key)
        super.tearDown()
    }

    // MARK: - Words

    func test_seriesParts() {
        let seasons = String(localized: "\(2) seasons")
        XCTAssertEqual(SeriesProgress.parts(seasons: 2, progress: ChildProgress(played: 11, total: 24)),
                       [seasons, String(localized: "\(13) episodes left")])
        XCTAssertEqual(SeriesProgress.parts(seasons: 2, progress: ChildProgress(played: 0, total: 24)),
                       [seasons, String(localized: "\(24) episodes")], "untouched")
        XCTAssertEqual(SeriesProgress.parts(seasons: 2, progress: ChildProgress(played: 24, total: 24)),
                       [seasons, String(localized: "\(24) episodes")], "finished")
        XCTAssertEqual(SeriesProgress.parts(seasons: nil, progress: ChildProgress(played: 0, total: 5, unplayedOnly: true)),
                       [String(localized: "\(5) episodes left")], "a server that only counts what is unplayed")
        XCTAssertEqual(SeriesProgress.parts(seasons: 0, progress: nil), [])
    }

    func test_specialsAreNotCountedAsASeason() {
        XCTAssertEqual(SeriesProgress.seasonCount([item("s0", .season, season: 0), item("s1", .season, season: 1),
                                                   item("s2", .season, season: 2)]), 2)
    }

    func test_seasonProgress() {
        func season(_ progress: ChildProgress?, played: Bool = false) -> MediaItem {
            item("s2", .season, season: 2, played: played, progress: progress)
        }
        XCTAssertEqual(SeasonProgress(season(ChildProgress(played: 3, total: 12))), .left(9))
        XCTAssertEqual(SeasonProgress(season(ChildProgress(played: 12, total: 12))), .finished)
        XCTAssertEqual(SeasonProgress(season(nil, played: true)), .finished)
        XCTAssertNil(SeasonProgress(season(nil)))
        XCTAssertNil(SeasonProgress(item("show", .show, progress: ChildProgress(played: 1, total: 2))))
        XCTAssertEqual(season(nil).seasonLabelWithProgress, season(nil).seasonLabel)
        XCTAssertNotEqual(season(ChildProgress(played: 3, total: 12)).seasonLabelWithProgress, season(nil).seasonLabel)
    }

    func test_aPillShowsItsProgressAndKeepsItWhenTheSelectionMoves() {
        let view = ExpandedDetailContainerView(frame: CGRect(x: 0, y: 0, width: 1920, height: 1080))
        view.setSeasonPills(["Season 1", "Season 2", "Season 3"], progress: [.finished, .left(5), nil],
                            seasonRefIDs: ["1", "2", "3"], selectedIndex: 0)
        func pills(in root: UIView) -> [SeasonPillView] {
            root.subviews.flatMap { ($0 as? SeasonPillView).map { [$0] } ?? pills(in: $0) }
        }
        let shown = pills(in: view)
        XCTAssertEqual(shown.map(\.progress), [.finished, .left(5), nil])
        view.selectSeasonPill(1)
        XCTAssertEqual(shown.map(\.progress), [.finished, .left(5), nil])
        let plain = shown[2].systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).width
        XCTAssertGreaterThan(shown[1].systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).width, plain)
    }

    // MARK: - Neighbours

    private func provider() -> StubMediaProvider {
        let stub = StubMediaProvider()
        func episodes(_ season: Int, _ count: Int) -> [MediaItem] {
            (1...count).map { (n: Int) in item("s\(season)e\(n)", .episode, season: season, number: n, parent: "s\(season)") }
        }
        stub.childrenByParent = ["show": [2, 0, 1].map { (n: Int) in item("s\(n)", .season, season: n) },
                                 "s0": episodes(0, 1), "s1": episodes(1, 3).reversed(), "s2": episodes(2, 2)]
        return stub
    }

    func test_neighborsCrossTheEdgeOfASeasonButNotIntoSpecials() async throws {
        let stub = provider()
        func around(_ season: String, _ id: String) async throws -> [String?] {
            let current = try XCTUnwrap(stub.childrenByParent[season]?.first { $0.ref.itemID == id })
            let found = await EpisodePicker.neighbors(of: current, provider: stub)
            return [found.previous?.ref.itemID, found.next?.ref.itemID]
        }
        let middle = try await around("s1", "s1e2"), last = try await around("s1", "s1e3")
        let nextSeason = try await around("s2", "s2e1"), first = try await around("s1", "s1e1")
        let end = try await around("s2", "s2e2"), special = try await around("s0", "s0e1")
        XCTAssertEqual(middle, ["s1e1", "s1e3"])
        XCTAssertEqual(last, ["s1e2", "s2e1"])
        XCTAssertEqual(nextSeason, ["s1e3", "s2e2"])
        XCTAssertEqual(first, [nil, "s1e2"])
        XCTAssertEqual(end, ["s2e1", nil])
        XCTAssertEqual(special, [nil, nil])
    }

    func test_aFailedLookupIsNotTheEndOfTheSeries() async throws {
        let stub = provider()
        func around(_ season: String, _ id: String, failing: String?) async throws -> (ids: [String?], isComplete: Bool) {
            let current = try XCTUnwrap(stub.childrenByParent[season]?.first { $0.ref.itemID == id })
            let found = await EpisodePicker.neighbors(of: current) { ref in
                if ref.itemID == failing { throw URLError(.timedOut) }
                return stub.childrenByParent[ref.itemID] ?? []
            }
            return ([found.previous?.ref.itemID, found.next?.ref.itemID], found.isComplete)
        }
        let ownSeason = try await around("s1", "s1e2", failing: "s1")
        XCTAssertEqual(ownSeason.ids, [nil, nil])
        XCTAssertFalse(ownSeason.isComplete)
        let nextSeason = try await around("s1", "s1e3", failing: "s2")
        XCTAssertEqual(nextSeason.ids, ["s1e2", nil])
        XCTAssertFalse(nextSeason.isComplete)
        let first = try await around("s1", "s1e1", failing: nil)
        let last = try await around("s2", "s2e2", failing: nil)
        XCTAssertTrue(first.isComplete)
        XCTAssertTrue(last.isComplete)
    }

    /// The arrows turn the page itself into the next episode; at the last one that arrow is dead.
    func test_theEpisodePagesArrowsStepInPlace() async throws {
        let id = UUID().uuidString
        let stub = StubMediaProvider(id: id)
        let episodes = (1...3).map { (n: Int) in item("e\(n)", .episode, season: 1, number: n, parent: "s1", providerID: id) }
        stub.childrenByParent = ["s1": episodes, "show": [item("s1", .season, season: 1, providerID: id)]]
        MediaProviderRegistry.shared.register(stub)
        defer { MediaProviderRegistry.shared.unregister(providerID: id) }

        var played: [String] = []
        let page = MediaItemDetailPageViewController(item: episodes[1], seriesTitle: nil,
                                                     onPlay: { item, _ in played.append(item.ref.itemID) })
        page.loadViewIfNeeded()
        func buttons(in root: UIView) -> [FocusableActionButton] {
            root.subviews.flatMap { ($0 as? FocusableActionButton).map { [$0] } ?? buttons(in: $0) }
        }
        func labels(in root: UIView) -> [String] {
            root.subviews.flatMap { [($0 as? UILabel)?.text].compactMap { $0 } + labels(in: $0) }
        }
        func arrow(_ label: String) -> FocusableActionButton? { buttons(in: page.view).first { $0.accessibilityLabel == label } }
        func wait(_ condition: () -> Bool) async throws {
            for _ in 0..<300 where !condition() { try await Task.sleep(for: .milliseconds(10)) }
            XCTAssertTrue(condition())
        }
        let next = String(localized: "Next Episode"), previous = String(localized: "Previous Episode")
        try await wait { arrow(next)?.isEnabled == true && arrow(previous)?.isEnabled == true }
        arrow(next)?.onPrimaryAction?()
        XCTAssertTrue(labels(in: page.view).contains("e3"))
        XCTAssertFalse(labels(in: page.view).contains("e2"))
        // Both stay lit while e3's own neighbours load, so they don't flicker on each step.
        try await wait { arrow(next)?.isEnabled == false }
        XCTAssertEqual(arrow(previous)?.isEnabled, true)
        XCTAssertEqual(arrow(next)?.canBecomeFocused, false)
        buttons(in: page.view).first?.onPrimaryAction?()
        XCTAssertEqual(played, ["e3"], "Play plays the episode on screen")
        arrow(previous)?.onPrimaryAction?()
        XCTAssertTrue(labels(in: page.view).contains("e2"))
    }

    // MARK: - Spoilers

    func test_onlyAnEpisodeNobodyStartedIsASpoiler() {
        let fresh = item("e", .episode, season: 1, number: 1)
        XCTAssertFalse(Spoilers.hides(fresh), "off by default")
        XCTAssertEqual(fresh.spoilerSafeOverview, "What happens")
        UserDefaults.standard.set(true, forKey: Spoilers.key)
        XCTAssertTrue(Spoilers.hides(fresh))
        XCTAssertNil(fresh.spoilerSafeOverview)
        XCTAssertNil(EpisodePicker.episodeDescription(for: fresh, overview: "What happens", on: .show))
        XCTAssertFalse(Spoilers.hides(item("e", .episode, season: 1, number: 1, played: true)))
        XCTAssertFalse(Spoilers.hides(item("e", .episode, season: 1, number: 1, offset: 600)))
        XCTAssertFalse(Spoilers.hides(item("m", .movie)))
        var plex = PlexMetadata()
        plex.type = "episode"
        XCTAssertTrue(Spoilers.hides(plex))
        plex.viewCount = 1
        XCTAssertFalse(Spoilers.hides(plex))
    }

    /// A black and white stripe pattern comes out as an even grey: nothing of it can be read.
    func test_theBlurLeavesNoDetail() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let stripes = UIGraphicsImageRenderer(size: CGSize(width: 640, height: 360), format: format).image { context in
            UIColor.black.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 640, height: 360))
            UIColor.white.setFill()
            for x in stride(from: 0, to: 640, by: 16) { context.fill(CGRect(x: x, y: 0, width: 8, height: 360)) }
        }
        let blurred = try XCTUnwrap(stripes.spoilerBlurred?.cgImage)
        XCTAssertEqual(CGFloat(blurred.width) / CGFloat(blurred.height), 16.0 / 9, accuracy: 0.02)
        let data = try XCTUnwrap(blurred.dataProvider?.data as Data?)
        let row = (100..<(blurred.width - 100)).map { Int(data[blurred.bytesPerRow * (blurred.height / 2) + $0 * 4]) }
        XCTAssertLessThan(try XCTUnwrap(row.max()) - (try XCTUnwrap(row.min())), 60)
    }
}
