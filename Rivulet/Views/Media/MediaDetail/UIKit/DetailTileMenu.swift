// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

// The long-press menus of the detail, season and person pages, built from Home's own entries.

import UIKit

@MainActor
enum DetailTileMenu {
    typealias Play = (_ item: MediaItem, _ sourceID: String?, _ fromBeginning: Bool) -> Void

    /// An episode in its show's or season's list: Home's tile menu, less the Go to entries, which
    /// lead back to the page it opens on.
    static func present(forEpisode episode: MediaItem, from host: UIViewController, sourceFrame: CGRect,
                        play: @escaping Play, moreInfo: @escaping () -> Void) {
        present(for: episode, isPoster: false, from: host, sourceFrame: sourceFrame, play: play, moreInfo: moreInfo)
    }

    /// A poster in a Related, collection or filmography row: the menu it has in its library.
    /// `play` is handed an episode, never a show or season. A collection has no menu: Select opens
    /// it, and pinning it needs the library page it belongs to.
    static func present(forPoster item: MediaItem, from host: UIViewController, sourceFrame: CGRect?,
                        play: @escaping Play, moreInfo: @escaping () -> Void) {
        if item.isMetadataOnly {
            presentCatalogMenu(for: item, from: host, sourceFrame: sourceFrame, moreInfo: moreInfo)
        } else if isPlayable(item) {
            present(for: item, isPoster: true, from: host, sourceFrame: sourceFrame, play: play, moreInfo: moreInfo)
        }
    }

    /// Whether Play means anything on `item`: a title some server holds, not a collection or a person.
    static func isPlayable(_ item: MediaItem) -> Bool {
        guard !item.isMetadataOnly, !item.ref.itemID.isEmpty else { return false }
        return switch item.kind {
        case .movie, .show, .season, .episode: true
        default: false
        }
    }

    private static func present(for item: MediaItem, isPoster: Bool, from host: UIViewController,
                                sourceFrame: CGRect?, play: @escaping Play, moreInfo: @escaping () -> Void) {
        guard host.presentedViewController == nil,
              let provider = MediaProviderRegistry.shared.provider(for: item.ref.providerID) else { return }
        let goToShow: (() -> Void)? = !isPoster ? nil : { [weak host] in
            guard let host, let showRef = item.grandparentRef else { return }
            PreviewCarouselViewController.openShowDetail(showRef, from: host)
        }
        let goToEpisode: (() -> Void)? = !isPoster ? nil : { [weak host] in
            guard let host else { return }
            SeasonDetailViewController.open(focusing: item, from: host, fallback: moreInfo)
        }
        Task { @MainActor [weak host] in
            let refresh = await provider.canRefreshMetadata()
            guard let host, host.presentedViewController == nil else { return }
            var sections = PlexHomeViewController.providerTileMenuSections(
                for: item, provider: provider, isContinueWatching: false, canRefreshMetadata: refresh,
                onWatchFromBeginning: { [weak host] in
                    guard let host else { return }
                    ProviderPlayer.withFirstEpisode(of: item, provider: provider, from: host) { play($0, nil, true) }
                },
                onMoreInfo: moreInfo,
                onGoToEpisode: goToEpisode,
                onGoToShow: goToShow,
                onPlayVersion: { [weak host] in
                    Task { @MainActor in
                        guard let host, let detail = try? await provider.fullDetail(for: item.ref) else { return }
                        VersionPicker.present(for: detail, from: host, sourceFrame: sourceFrame) {
                            play(item, $0.source.id, false)
                        }
                    }
                },
                onAddToPlaylist: { [weak host] in
                    guard let host else { return }
                    PlaylistMenus.presentAddToPlaylist(for: item, from: host, sourceFrame: sourceFrame)
                })
            sections = await PlexHomeViewController.addingServerEntries(to: sections, for: item,
                                                                        provider: provider, from: host)
            if isPoster {
                // Not from here: the title may be the page itself, or one still open behind it.
                sections = withoutDelete(sections)
                // A show shuffles every episode, beside Watch from Beginning, as in its library.
                if item.kind == .show, !sections.isEmpty {
                    sections[0].insert(TileMenuAction(title: "Shuffle", systemImage: "shuffle") { [weak host] in
                        guard let host else { return }
                        ShufflePlayback.shuffle(show: item, from: host)
                    }, at: min(1, sections[0].count))
                }
            }
            present(sections, from: host, sourceFrame: sourceFrame)
        }
    }

    static func withoutDelete(_ sections: [[TileMenuAction]]) -> [[TileMenuAction]] {
        sections.map { $0.filter { $0.title != String(localized: "Delete") } }.filter { !$0.isEmpty }
    }

    /// A title no server holds can only be opened, or kept on the Plex watchlist of a signed-in account.
    private static func presentCatalogMenu(for item: MediaItem, from host: UIViewController, sourceFrame: CGRect?,
                                           moreInfo: @escaping () -> Void) {
        var actions = [TileMenuAction(title: "More Info", systemImage: "info.circle", handler: moreInfo)]
        if PlexAuthManager.shared.accountContentToken != nil, let entry = PlexWatchlistItem(tmdb: item) {
            let service = PlexWatchlistService.shared
            if service.contains(guid: entry.id) {
                actions.append(TileMenuAction(title: "Remove from Watchlist", systemImage: "bookmark.slash") {
                    Task { await service.remove(guid: entry.id) }
                })
            } else {
                actions.append(TileMenuAction(title: "Add to Watchlist", systemImage: "bookmark") {
                    Task { await service.add(guid: entry.id, item: entry) }
                })
            }
        }
        present([actions], from: host, sourceFrame: sourceFrame)
    }

    private static func present(_ sections: [[TileMenuAction]], from host: UIViewController, sourceFrame: CGRect?) {
        guard host.presentedViewController == nil else { return }
        // animated: false; the popup runs its own entrance from the tile.
        host.present(TileMenuPopupViewController(sections: sections, sourceFrame: sourceFrame), animated: false)
    }
}

extension ProviderPlayer {
    /// Watch from Beginning's target: `play` gets a show's or season's first episode, or `item` itself.
    /// A show is never handed to the player, which would have no file to open.
    @MainActor
    static func withFirstEpisode(of item: MediaItem, provider: (any MediaProvider)?, from presenter: UIViewController,
                                 play: @escaping (MediaItem) -> Void) {
        guard item.kind == .show || item.kind == .season else { return play(item) }
        Task { @MainActor [weak presenter] in
            var episode: MediaItem?
            if let provider { episode = await EpisodePicker.firstEpisode(of: item, provider: provider) }
            guard let presenter else { return }
            if let episode { play(episode) } else { presentError(MediaProviderError.notFound, from: presenter) }
        }
    }
}
