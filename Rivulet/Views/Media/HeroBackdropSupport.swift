// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//
//  HeroBackdropSupport.swift
//  Rivulet
//
//  Shared hero/backdrop resolution and full-size crossfade rendering for
//  preview/detail/loading surfaces. Artwork URLs come from whatever type
//  the caller adapts into a `HeroBackdropRequest` — see the extensions
//  at the bottom of this file.
//

import SwiftUI
import UIKit

struct HeroBackdropRequest: Hashable {
    let cacheKey: String
    let backdropURL: URL?
    let thumbnailURL: URL?
    let logoURL: URL?
}

/// The art and poster of a player's loading screen. The player never waits for them: `deliver` hands
/// over what memory holds at once, and the rest when it lands.
@MainActor
struct PlayerLoadingImages {
    private let backdropURL: URL?
    private let thumbnailURL: URL?
    private let art: Task<UIImage?, Never>
    private let thumb: Task<UIImage?, Never>

    /// Starts the fetches, so a caller that still has a stream to prepare begins with these.
    init(for request: HeroBackdropRequest) {
        let backdropURL = request.backdropURL ?? request.thumbnailURL
        let thumbnailURL = request.thumbnailURL
        self.backdropURL = backdropURL
        self.thumbnailURL = thumbnailURL
        art = Task {
            guard let backdropURL else { return nil }
            if let held = ImageCacheManager.shared.cachedImage(for: backdropURL, quality: .full) { return held }
            // Away from home the original would share the link with Auto's speed measurement; a sized copy barely does.
            let isHome = StreamingQuality.isHome(serverURL: backdropURL.absoluteString)
            return await ImageCacheManager.shared.image(for: backdropURL, quality: isHome ? .full : .thumb)
        }
        thumb = Task {
            guard let thumbnailURL else { return nil }
            return await ImageCacheManager.shared.image(for: thumbnailURL)
        }
    }

    func deliver(to viewModel: UniversalPlayerViewModel) {
        let cache = ImageCacheManager.shared
        viewModel.setLoadingImages(
            art: backdropURL.flatMap { cache.cachedImage(for: $0, quality: .full) ?? cache.cachedImage(for: $0) },
            thumb: thumbnailURL.flatMap { cache.cachedImage(for: $0) })
        Task { [weak viewModel, art] in
            let image = await art.value
            viewModel?.setLoadingImages(art: image)
        }
        Task { [weak viewModel, thumb] in
            let image = await thumb.value
            viewModel?.setLoadingImages(thumb: image)
        }
    }
}

struct HeroBackdropImage<Placeholder: View>: View {
    let url: URL?
    var animationDuration: Double = 0.22
    @ViewBuilder let placeholder: () -> Placeholder

    @State private var currentURL: URL?
    @State private var currentImage: UIImage?
    @State private var previousImage: UIImage?
    @State private var revealOpacity: Double = 1
    @State private var clearPreviousTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            if let previousImage {
                imageView(previousImage)
                    .opacity(1 - revealOpacity)
            }

            if let currentImage {
                imageView(currentImage)
                    .opacity(revealOpacity)
            } else if previousImage == nil {
                placeholder()
            }
        }
        .task(id: url) {
            await loadImage(for: url)
        }
        .onDisappear {
            clearPreviousTask?.cancel()
        }
    }

    private func imageView(_ image: UIImage) -> some View {
        Image(uiImage: image)
            .resizable()
            .aspectRatio(contentMode: .fill)
    }

    @MainActor
    private func loadImage(for url: URL?) async {
        guard url != currentURL else { return }

        clearPreviousTask?.cancel()

        guard let url else {
            currentURL = nil
            currentImage = nil
            previousImage = nil
            revealOpacity = 1
            return
        }

        let image = await ImageCacheManager.shared.imageFullSize(for: url)
        guard !Task.isCancelled, currentURL != url else { return }

        guard let image else {
            if currentImage == nil {
                currentURL = url
            }
            return
        }

        if let currentImage {
            previousImage = currentImage
        }

        currentURL = url
        currentImage = image
        revealOpacity = previousImage == nil ? 1 : 0

        guard previousImage != nil else { return }

        withAnimation(.easeInOut(duration: animationDuration)) {
            revealOpacity = 1
        }

        clearPreviousTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(animationDuration * 1_000_000_000))
            guard !Task.isCancelled else { return }

            await MainActor.run {
                previousImage = nil
            }
        }
    }
}

extension PlexMetadata {
    /// Builds a `HeroBackdropRequest` from this item's Plex artwork.
    ///
    /// For episodes/seasons, the clearLogo isn't carried on the item itself —
    /// callers that want the show's logo should pass `logoPathOverride` after
    /// fetching the parent show's metadata.
    func heroBackdropRequest(
        serverURL: String,
        authToken: String,
        logoPathOverride: String? = nil
    ) -> HeroBackdropRequest {
        let hidden = Spoilers.hides(self)
        let backdropPath = hidden ? Spoilers.standInArtPath(for: self) : bestArt
        let thumbnailPath = hidden ? Spoilers.standInPosterPath(for: self) : thumb ?? bestThumb
        let logoPath = logoPathOverride ?? clearLogoPath

        let backdropURL = backdropPath.flatMap {
            URL(string: "\(serverURL)\($0)?X-Plex-Token=\(authToken)")
        }
        let thumbnailURL = thumbnailPath.flatMap {
            URL(string: "\(serverURL)\($0)?X-Plex-Token=\(authToken)")
        }
        let logoURL = logoPath.flatMap {
            URL(string: "\(serverURL)\($0)?X-Plex-Token=\(authToken)")
        }

        return HeroBackdropRequest(
            cacheKey: ratingKey ?? "\(type ?? "item"):\(title ?? "unknown")",
            backdropURL: backdropURL,
            thumbnailURL: thumbnailURL,
            logoURL: logoURL
        )
    }
}

// MARK: - MediaItem adapter

extension MediaItem {
    /// Counterpart to `PlexMetadata.heroBackdropRequest(...)`; artwork URLs are already absolute.
    /// Episodes and seasons fall back to the grandparent's backdrop.
    func heroBackdropRequest() -> HeroBackdropRequest {
        let hidden = Spoilers.hides(self)
        let backdrop = hidden ? Spoilers.standInArt(for: self) : artwork.backdrop ?? grandparentArtwork?.backdrop
        let thumbnail = hidden ? Spoilers.standInPoster(for: self) : artwork.thumbnail ?? artwork.poster
        return HeroBackdropRequest(
            cacheKey: ref.itemID,
            backdropURL: backdrop,
            thumbnailURL: thumbnail,
            logoURL: artwork.logo
        )
    }
}
