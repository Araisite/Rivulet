// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import Foundation

/// The file a movie or episode plays by default, as far as a list describes it: enough for the
/// details line under a poster. `MediaSource` is the full description, read on the detail page.
nonisolated struct MediaFileSummary: Hashable, Sendable, Codable {
    /// A `VersionRanking.tier` value; 0 when unknown.
    let tier: Int
    /// Bytes, every part of the file together; nil when the list didn't say.
    let size: Int64?

    /// Nil when there is nothing to show.
    init?(tier: Int, size: Int64?) {
        let size = size.flatMap { $0 > 0 ? $0 : nil }
        guard tier > 0 || size != nil else { return nil }
        self.tier = tier
        self.size = size
    }

    var resolutionText: String? {
        switch tier {
        case 2160: "4K"
        case 1...: "\(tier)p"
        default: nil
        }
    }

    /// "24.3 GB", or whole megabytes under one gigabyte.
    var sizeText: String? { size.map { Self.sizeText($0) } }

    static func sizeText(_ bytes: Int64, locale: Locale = .current) -> String {
        let gigabytes = Double(bytes) / 1_000_000_000
        let inGigabytes = gigabytes >= 0.9995
        let measurement = inGigabytes
            ? Measurement(value: gigabytes, unit: UnitInformationStorage.gigabytes)
            : Measurement(value: max(1, Double(bytes) / 1_000_000), unit: .megabytes)
        return measurement.formatted(.measurement(
            width: .abbreviated, usage: .asProvided,
            numberFormatStyle: .number.precision(.fractionLength(0...(inGigabytes ? 1 : 0)))).locale(locale))
    }
}

extension VersionRanking {
    /// The version that plays by default, for a list row.
    static func fileSummary(_ media: [PlexMedia]?) -> MediaFileSummary? {
        guard let media, let best = pick(.best, ids: media.map { "\($0.id)" }, keys: media.map(key)) else { return nil }
        let sizes = (media[best].Part ?? []).compactMap(\.size)
        return MediaFileSummary(tier: key(media[best]).tier, size: sizes.isEmpty ? nil : Int64(sizes.reduce(0, +)))
    }

    /// `keys` and `sizes` describe the same versions, in the same order.
    static func fileSummary(keys: [Key], sizes: [Int64?]) -> MediaFileSummary? {
        guard let best = rankedIndices(keys).first else { return nil }
        return MediaFileSummary(tier: keys[best].tier, size: sizes[best])
    }
}

extension MediaItem {
    /// The line under a tile's title: "2008 · 4K · 24.3 GB" for a movie, "2008 · 62 episodes" for a show.
    var tileDetails: String? {
        let parts: [String?] = switch kind {
        case .movie: [year.map(String.init), file?.resolutionText, file?.sizeText]
        case .episode: [file?.resolutionText, file?.sizeText]
        case .show: [year.map(String.init), episodeTotalText]
        case .season: [seasonLabel]
        default: [year.map(String.init)]
        }
        let known = parts.compactMap { $0 }
        return known.isEmpty ? nil : known.joined(separator: " · ")
    }

    /// Nil when the server sent only the unwatched count.
    private var episodeTotalText: String? {
        guard let progress = childProgress, progress.unplayedOnly != true, progress.total > 0 else { return nil }
        return String(localized: "\(progress.total) episodes")
    }
}
