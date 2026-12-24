// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//  Hide Spoilers: an episode nobody has started keeps its picture blurred and its summary hidden.
//  Off by default. Titles stay: they are how an episode is found.

import CoreGraphics
import CoreImage
import Foundation

enum Spoilers {
    static let key = "hideSpoilers"

    /// Stands in for a hidden summary on the episode's own page.
    static var hiddenSummary: String { String(localized: "Summary hidden until you start watching.") }

    static var areHidden: Bool { UserDefaults.standard.bool(forKey: key) }

    /// An episode with no play and no resume point. Everything else is never a spoiler.
    /// A SwiftUI view passes the setting it observes, so it redraws when that changes.
    static func hides(_ item: MediaItem, when hidden: Bool = areHidden) -> Bool {
        hidden && item.kind == .episode && !item.isWatched && !item.isInProgress
    }

    static func hides(_ item: PlexMetadata) -> Bool {
        areHidden && item.type == "episode" && !item.isWatched && !item.isInProgress
    }

    /// The picture with nothing left but its colors: shrunk to 480 px wide, then blurred by a twentieth of that.
    static func blurred(_ image: CGImage) -> CGImage? {
        guard image.width > 0, image.height > 0 else { return nil }
        let scale = 480 / CGFloat(image.width)
        let small = CIImage(cgImage: image).transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let frame = CGRect(x: 0, y: 0, width: 480, height: max(1, (CGFloat(image.height) * scale).rounded(.down)))
        // Clamped first, or the edges fade to black.
        let soft = small.clampedToExtent().applyingGaussianBlur(sigma: 24)
        return blurContext.createCGImage(soft, from: frame)
    }

    private static let blurContext = CIContext(options: [.cacheIntermediates: false])
}

extension MediaItem {
    /// The summary, unless Hide Spoilers covers it.
    var spoilerSafeOverview: String? { Spoilers.hides(self) ? nil : overview }
}

/// What to draw for a hidden episode: the show's picture, else the season's, or nothing.
/// Never the episode's own backdrop either: a server may hand out a frame of the episode there.
extension Spoilers {
    static func standInArt(for item: MediaItem) -> URL? {
        item.grandparentArtwork?.backdrop ?? standInPoster(for: item)
    }

    static func standInPoster(for item: MediaItem) -> URL? {
        item.grandparentArtwork?.poster ?? item.parentArtwork?.poster
    }

    static func standInArtPath(for item: PlexMetadata) -> String? {
        item.grandparentArt ?? standInPosterPath(for: item)
    }

    static func standInPosterPath(for item: PlexMetadata) -> String? {
        item.grandparentThumb ?? item.parentThumb
    }
}
