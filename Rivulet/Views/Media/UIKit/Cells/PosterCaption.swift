// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

// The lines under a tile (Settings → Titles Under Posters, Year Under Posters), shared by the
// poster, watchlist and Continue Watching cells.

import UIKit

@MainActor
final class PosterCaption {
    /// What a poster shows under it. A line that is off, or that the item has nothing for, is nil.
    struct Lines: Equatable {
        var title: String?
        var year: String?
    }

    private let label = UILabel()
    /// Under the title, or in its place: a label with no text has no height.
    private let yearLabel = UILabel()
    /// The tile's vertical centring; lifted by half the caption so the artwork keeps its row position.
    private let tileCenterY: NSLayoutConstraint

    /// Pins the label under `host` (the focused tile's extent), `inset` inside `leading` and `trailing`.
    init(in contentView: UIView, under host: UIView,
         leading: NSLayoutXAxisAnchor, trailing: NSLayoutXAxisAnchor, inset: CGFloat = 0,
         tileCenterY: NSLayoutConstraint) {
        self.tileCenterY = tileCenterY
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 24, weight: .medium)
        label.lineBreakMode = .byTruncatingTail
        // A cut-off title scrolls while its tile holds focus, as the Apple TV app's do.
        label.enablesMarqueeWhenAncestorFocused = true
        label.isHidden = true
        contentView.addSubview(label)
        yearLabel.translatesAutoresizingMaskIntoConstraints = false
        yearLabel.font = .systemFont(ofSize: 22, weight: .regular)
        yearLabel.isHidden = true
        contentView.addSubview(yearLabel)
        setFocused(false)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: host.bottomAnchor, constant: 4),
            label.leadingAnchor.constraint(equalTo: leading, constant: inset),
            label.trailingAnchor.constraint(equalTo: trailing, constant: -inset),
            yearLabel.topAnchor.constraint(equalTo: label.bottomAnchor),
            yearLabel.leadingAnchor.constraint(equalTo: label.leadingAnchor),
            yearLabel.trailingAnchor.constraint(equalTo: label.trailingAnchor)
        ])
    }

    /// `space` is what the row added to its height for the caption: the tile is lifted by half of it.
    func set(_ lines: Lines?, space: CGFloat) {
        label.text = lines?.title
        label.isHidden = (lines?.title ?? "").isEmpty
        yearLabel.text = lines?.year
        yearLabel.isHidden = lines?.year == nil
        tileCenterY.constant = -space / 2
    }

    /// A poster's lines; nil: the cell has no caption row.
    func set(_ lines: Lines?) {
        set(lines, space: lines == nil ? 0 : MediaRowMetrics.posterCaptionSpace)
    }

    func setFocused(_ focused: Bool) {
        label.textColor = UIColor.white.withAlphaComponent(focused ? 1 : 0.6)
        yearLabel.textColor = UIColor.white.withAlphaComponent(focused ? 0.7 : 0.45)
    }

    /// The lines the settings ask for, nil when they are both off. Every tile of a row gets a value,
    /// a year or not, so the artwork stays level.
    static func lines(title: String, year: Int?) -> Lines? {
        lines(title: title, year: year, titles: MediaRowMetrics.showsPosterTitles, years: MediaRowMetrics.showsPosterYears)
    }

    static func lines(title: String, year: Int?, titles: Bool, years: Bool) -> Lines? {
        guard titles || years else { return nil }
        return Lines(title: titles ? title : nil, year: years ? year.map(String.init) : nil)
    }

    /// An episode has no year line: its poster is the show's, and the year would be the episode's.
    static func lines(for item: MediaItem) -> Lines? {
        lines(title: text(for: item), year: item.kind == .episode ? nil : item.year)
    }

    /// A poster's caption: an episode names itself (the art is its show's), a season its show.
    static func text(for item: MediaItem) -> String {
        switch item.kind {
        case .episode:
            guard let season = item.seasonNumber, let episode = item.episodeNumber else { return item.title }
            return String(localized: "S\(season) E\(episode) · \(item.title)")
        case .season: return item.seriesTitle ?? item.title
        default: return item.title
        }
    }
}
