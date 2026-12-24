// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//  The library grid's header: title and item count on the left, Search, Shuffle and the Sort, Filter
//  and View (Titles, Folders) menu buttons on the right. Only the buttons take focus.
//  Up from the grid reaches them from every column; Down from a row above, only from over them.

import UIKit

// MARK: - SortOption display name

extension SortOption {
    var displayName: String {
        switch self {
        case .titleAsc:        String(localized: "Title A-Z")
        case .titleDesc:       String(localized: "Title Z-A")
        case .releaseDateDesc: String(localized: "Release Date")
        case .addedAtDesc:     String(localized: "Date Added")
        case .addedAtAsc:      String(localized: "Date Added (Oldest)")
        case .releaseDateAsc:  String(localized: "Release Date (Oldest)")
        case .lastContentAddedDesc: String(localized: "Recently Updated")
        case .ratingDesc:      String(localized: "Rating")
        }
    }
}

// MARK: - LibraryViewMode

/// How a library tab shows its contents, saved per library and profile.
enum LibraryViewMode: String {
    case titles, folders

    // Display name; rawValue is persisted.
    var title: String {
        switch self {
        case .titles: String(localized: "Titles")
        case .folders: String(localized: "Folders")
        }
    }

    var symbol: String {
        switch self {
        case .titles: "square.grid.2x2"
        case .folders: "folder"
        }
    }

    /// The View button's menu; nil when there is nothing to switch to.
    static func menu(_ modes: [LibraryViewMode], current: LibraryViewMode,
                     select: @escaping (LibraryViewMode) -> Void) -> UIMenu? {
        guard modes.count > 1 else { return nil }
        return UIMenu(children: modes.map { mode in
            UIAction(title: mode.title, image: UIImage(systemName: mode.symbol),
                     state: mode == current ? .on : .off) { _ in select(mode) }
        })
    }
}

// MARK: - LibraryFilterMenu

/// The Filter button's menu: Genre, Decade, Quality and Codec submenus (All first), an Unwatched Only toggle,
/// an In Progress one for a TV library on a server that can list them,
/// where the page offers it (Favorites) a Watched Only one, and Clear Filters while any is on.
enum LibraryFilterMenu {
    /// The Filter button's label while a filter is on, e.g. "Action · 1990s · Unwatched"; nil when none is.
    static func summary(_ filter: LibraryFilter) -> String? {
        var parts: [String] = []
        if let genre = filter.genre { parts.append(genre.name) }
        if let decade = filter.decade { parts.append(LibraryFilter.decadeTitle(decade)) }
        if let quality = filter.quality { parts.append(quality.title) }
        if let codec = filter.codec.flatMap(VersionPicker.standardCodecName) { parts.append(codec) }
        if filter.unwatchedOnly { parts.append(String(localized: "Unwatched")) }
        if filter.inProgressOnly { parts.append(String(localized: "In Progress")) }
        if filter.watchedOnly { parts.append(String(localized: "Watched")) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    static func menu(_ filter: LibraryFilter, options: LibraryFilterOptions,
                     change: @escaping (LibraryFilter) -> Void) -> UIMenu {
        var children: [UIMenuElement] = []
        if !options.genres.isEmpty {
            let all = UIAction(title: String(localized: "All"), state: filter.genre == nil ? .on : .off) { _ in
                var next = filter; next.genre = nil; change(next)
            }
            let genres = options.genres.map { genre in
                UIAction(title: genre.name, state: filter.genre == genre ? .on : .off) { _ in
                    var next = filter; next.genre = genre; change(next)
                }
            }
            children.append(UIMenu(title: String(localized: "Genre"), children: [all] + genres))
        }
        if !options.decades.isEmpty {
            let all = UIAction(title: String(localized: "All"), state: filter.decade == nil ? .on : .off) { _ in
                var next = filter; next.decade = nil; change(next)
            }
            let decades = options.decades.map { decade in
                UIAction(title: LibraryFilter.decadeTitle(decade), state: filter.decade == decade ? .on : .off) { _ in
                    var next = filter; next.decade = decade; change(next)
                }
            }
            children.append(UIMenu(title: String(localized: "Decade"), children: [all] + decades))
        }
        if !options.qualities.isEmpty {
            let all = UIAction(title: String(localized: "All"), state: filter.quality == nil ? .on : .off) { _ in
                var next = filter; next.quality = nil; change(next)
            }
            let qualities = options.qualities.map { quality in
                UIAction(title: quality.title, state: filter.quality == quality ? .on : .off) { _ in
                    var next = filter; next.quality = quality; change(next)
                }
            }
            children.append(UIMenu(title: String(localized: "Quality"), children: [all] + qualities))
        }
        if !options.codecs.isEmpty {
            let all = UIAction(title: String(localized: "All"), state: filter.codec == nil ? .on : .off) { _ in
                var next = filter; next.codec = nil; change(next)
            }
            let codecs = options.codecs.map { codec in
                UIAction(title: VersionPicker.standardCodecName(codec) ?? codec, state: filter.codec == codec ? .on : .off) { _ in
                    var next = filter; next.codec = codec; change(next)
                }
            }
            children.append(UIMenu(title: String(localized: "Codec"), children: [all] + codecs))
        }
        children.append(UIAction(title: String(localized: "Unwatched Only"), state: filter.unwatchedOnly ? .on : .off) { _ in
            var next = filter; next.watched = filter.unwatchedOnly ? .all : .unwatched; change(next)
        })
        if options.offersInProgress {
            children.append(UIAction(title: String(localized: "In Progress"), state: filter.inProgressOnly ? .on : .off) { _ in
                var next = filter; next.watched = filter.inProgressOnly ? .all : .inProgress; change(next)
            })
        }
        if options.offersWatched {
            children.append(UIAction(title: String(localized: "Watched Only"), state: filter.watchedOnly ? .on : .off) { _ in
                var next = filter; next.watched = filter.watchedOnly ? .all : .watched; change(next)
            })
        }
        if filter != filter.cleared {
            let clear = UIAction(title: String(localized: "Clear Filters"), image: UIImage(systemName: "xmark")) { _ in
                change(filter.cleared)
            }
            children.append(UIMenu(options: .displayInline, children: [clear]))
        }
        return UIMenu(children: children)
    }
}

// MARK: - SortButton

/// A focusable glass pill with an SF Symbol and a label, on the hero's pill
/// metrics (66 tall, 29 pt label) so it matches every other button.
/// A UIButton so it can carry a `menu`, which Select then opens.
final class SortButton: UIButton {

    private static let iconConfig = UIImage.SymbolConfiguration(pointSize: 22, weight: .semibold)

    // MARK: - Subviews

    private let iconView: UIImageView = {
        let iv = UIImageView()
        iv.tintColor = .white
        iv.contentMode = .scaleAspectFit
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    private let sortLabel: UILabel = {
        let lb = UILabel()
        lb.font = HeroPillButton.titleFont
        lb.textColor = .white
        lb.translatesAutoresizingMaskIntoConstraints = false
        return lb
    }()

    private let bgView: UIView = {
        let v = UIView()
        v.backgroundColor = UIColor.white.withAlphaComponent(0.2)
        v.layer.cornerRadius = HeroPillButton.buttonHeight / 2
        v.layer.cornerCurve = .continuous
        v.isUserInteractionEnabled = false
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    private let glassView: UIVisualEffectView = {
        let v = UIVisualEffectView(effect: UIGlassEffect(style: .regular))
        v.layer.cornerRadius = HeroPillButton.buttonHeight / 2
        v.layer.cornerCurve = .continuous
        v.clipsToBounds = true
        v.isUserInteractionEnabled = false
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    /// Whether a focus move may land here; nil always allows it.
    var isReachable: (() -> Bool)?

    // MARK: - Init

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private func setup() {
        for v in [bgView, glassView, iconView, sortLabel] as [UIView] { addSubview(v) }
        let pad = HeroPillButton.sidePadding

        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: HeroPillButton.buttonHeight),
            bgView.topAnchor.constraint(equalTo: topAnchor),
            bgView.bottomAnchor.constraint(equalTo: bottomAnchor),
            bgView.leadingAnchor.constraint(equalTo: leadingAnchor),
            bgView.trailingAnchor.constraint(equalTo: trailingAnchor),
            glassView.topAnchor.constraint(equalTo: topAnchor),
            glassView.bottomAnchor.constraint(equalTo: bottomAnchor),
            glassView.leadingAnchor.constraint(equalTo: leadingAnchor),
            glassView.trailingAnchor.constraint(equalTo: trailingAnchor),

            iconView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: pad),
            iconView.centerYAnchor.constraint(equalTo: centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 24),
            iconView.heightAnchor.constraint(equalToConstant: 24),

            sortLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: HeroPillButton.iconGap),
            sortLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -pad),
            sortLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
            // Several filters or a long search cut off here, before they push out the library's name.
            sortLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 360),
        ])
    }

    // MARK: - Configure

    /// The View button: shows `current` and opens `menu`; hidden without one.
    func configure(view current: LibraryViewMode, menu: UIMenu?) {
        configure(sortName: current.title, symbol: current.symbol, menu: menu)
    }

    /// A button that opens `menu`; hidden without one.
    func configure(sortName: String, symbol: String, menu: UIMenu?) {
        configure(sortName: sortName, symbol: symbol)
        self.menu = menu
        showsMenuAsPrimaryAction = true
        isHidden = menu == nil
    }

    func configure(sortName: String, symbol: String = "arrow.up.arrow.down") {
        sortLabel.text = sortName
        iconView.image = UIImage(systemName: symbol, withConfiguration: Self.iconConfig)
    }

    // MARK: - Focus

    override var canBecomeFocused: Bool { isReachable?() ?? true }

    override func didUpdateFocus(in context: UIFocusUpdateContext, with coordinator: UIFocusAnimationCoordinator) {
        let focused = context.nextFocusedView === self
        coordinator.addCoordinatedAnimations { [weak self] in
            guard let self else { return }
            let scale = HeroPillButton.focusScale
            self.transform = focused ? CGAffineTransform(scaleX: scale, y: scale) : .identity
            self.bgView.backgroundColor = focused ? .white : UIColor.white.withAlphaComponent(0.2)
            self.glassView.alpha = focused ? 0 : 1
            self.iconView.tintColor = focused ? .black : .white
            self.sortLabel.textColor = focused ? .black : .white
        }
    }
}

// MARK: - MediaLibrarySortControl

/// Full-width UICollectionViewCell hosting the library title, item count and the
/// Shuffle, Sort, Filter and View buttons. The CELL is not focusable; only the buttons are.
final class MediaLibrarySortControl: UICollectionViewCell {

    static let reuseID = "library.sortHeader"

    // MARK: - Subviews

    private let titleLabel: UILabel = {
        let lb = UILabel()
        // The folder and photo library pages' title size.
        lb.font = .systemFont(ofSize: 48, weight: .bold)
        lb.textColor = .white
        // A long name gives way to the buttons, never the reverse.
        lb.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        lb.translatesAutoresizingMaskIntoConstraints = false
        return lb
    }()

    private let countLabel: UILabel = {
        let lb = UILabel()
        lb.font = .systemFont(ofSize: 29)
        lb.textColor = UIColor.white.withAlphaComponent(0.6)
        lb.translatesAutoresizingMaskIntoConstraints = false
        return lb
    }()

    private let sortButton: SortButton = {
        let b = SortButton()
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }()

    /// Genre, Decade and Unwatched; its label names what is on.
    private let filterButton: SortButton = {
        let b = SortButton()
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }()

    /// The View menu: Titles, Folders.
    private let viewButton: SortButton = {
        let b = SortButton()
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }()

    /// Plays the library shuffled; shows beside Sort when the page has a handler.
    private let shuffleButton: SortButton = {
        let b = SortButton()
        b.translatesAutoresizingMaskIntoConstraints = false
        b.configure(sortName: String(localized: "Shuffle"), symbol: "shuffle")
        return b
    }()
    private var onShuffle: (() -> Void)?

    /// Searches this library's titles. While a search is on it names it and opens a menu to change or clear it.
    private let searchButton: SortButton = {
        let b = SortButton()
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }()
    private var onSearch: (() -> Void)?

    /// Right to left. View stays pinned to the edge, so it never moves under focus when others hide.
    private var buttons: [SortButton] { [viewButton, filterButton, sortButton, shuffleButton, searchButton] }
    /// The visible buttons in a row from the trailing edge, and the title and guide stopping short of them.
    /// Not a UIStackView: its hiding constraint (width 0, required) fights SortButton's required
    /// internal padding and logs a conflict each toggle.
    private var buttonRow: [NSLayoutConstraint] = []

    /// The header leads the page (Browse, Favorites): nothing above it to pass on the way, so any move reaches it.
    private var leadsPage = false
    /// Focus is in a row under the header. Up from a column left of the buttons then lands on Sort
    /// instead of passing the header by. Off otherwise, or Left from the first button would meet the guide.
    var isFocusBeneath = false {
        didSet { updateLeadingGuide() }
    }
    private let leadingGuide = UIFocusGuide()

    /// Off with no button to send focus to (the Collections page).
    private func updateLeadingGuide() {
        leadingGuide.isEnabled = isFocusBeneath && buttons.contains { !$0.isHidden }
    }

    // MARK: - Init

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
        for button in buttons {
            button.isReachable = { [weak self] in self?.buttonsReachable() ?? true }
        }
        shuffleButton.addAction(UIAction { [weak self] _ in self?.onShuffle?() }, for: .primaryActionTriggered)
        searchButton.addAction(UIAction { [weak self] _ in
            guard let self, !self.searchButton.showsMenuAsPrimaryAction else { return }
            self.onSearch?()
        }, for: .primaryActionTriggered)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Layout

    private func setup() {
        // Cell must NOT be focusable; only the buttons are.
        contentView.addSubview(titleLabel)
        contentView.addSubview(countLabel)
        for button in buttons {
            contentView.addSubview(button)
            button.centerYAnchor.constraint(equalTo: contentView.centerYAnchor).isActive = true
            button.widthAnchor.constraint(greaterThanOrEqualToConstant: 160).isActive = true
        }
        contentView.addLayoutGuide(leadingGuide)
        leadingGuide.isEnabled = false

        NSLayoutConstraint.activate([
            leadingGuide.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            leadingGuide.topAnchor.constraint(equalTo: contentView.topAnchor),
            leadingGuide.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),

            // Title: left-aligned, vertically centered on the top text cluster.
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 20),

            // Count: just below the title, same left edge.
            countLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            countLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            countLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -20),
        ])
        layoutButtonRow()
    }

    /// A hidden button parks where the next visible one sits, so it takes no room.
    private func layoutButtonRow() {
        NSLayoutConstraint.deactivate(buttonRow)
        buttonRow = []
        var edge = contentView.trailingAnchor
        var gap: CGFloat = 0
        for button in buttons {
            buttonRow.append(button.trailingAnchor.constraint(equalTo: edge, constant: -gap))
            guard !button.isHidden else { continue }
            edge = button.leadingAnchor
            gap = 16
        }
        buttonRow.append(titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: edge, constant: -gap))
        buttonRow.append(leadingGuide.trailingAnchor.constraint(equalTo: edge, constant: -gap))
        NSLayoutConstraint.activate(buttonRow)
        leadingGuide.preferredFocusEnvironments = [sortButton.isHidden ? viewButton : sortButton]
    }

    // MARK: - Configure

    /// On the Collections page the count reads "N collections" and every button hides, which also
    /// takes them out of the focus graph.
    /// A nil count (the request failed) leaves the line blank, a space so the header keeps its height.
    func configure(title: String, count: Int?, sortName: String, sortMenu: UIMenu,
                   showsCollections: Bool, viewMenu: UIMenu?, filterMenu: UIMenu? = nil, filterSummary: String? = nil,
                   leadsPage: Bool = false, onShuffle: (() -> Void)? = nil,
                   search: String? = nil, onSearch: (() -> Void)? = nil, onClearSearch: (() -> Void)? = nil) {
        titleLabel.text = title
        countLabel.text = count.map {
            showsCollections ? String(localized: "\($0) collections") : String(localized: "\($0) items")
        } ?? " "
        sortButton.configure(sortName: sortName)
        sortButton.menu = sortMenu
        sortButton.showsMenuAsPrimaryAction = true
        sortButton.isHidden = showsCollections
        filterButton.configure(sortName: filterSummary ?? String(localized: "Filter"),
                               symbol: "line.3.horizontal.decrease", menu: filterMenu)
        self.onShuffle = onShuffle
        shuffleButton.isHidden = sortButton.isHidden || onShuffle == nil
        viewButton.configure(view: .titles, menu: showsCollections ? nil : viewMenu)
        self.onSearch = onSearch
        searchButton.configure(sortName: search ?? String(localized: "Search"), symbol: "magnifyingglass")
        searchButton.menu = search == nil ? nil : UIMenu(children: [
            UIAction(title: String(localized: "New Search"), image: UIImage(systemName: "magnifyingglass")) { _ in onSearch?() },
            UIAction(title: String(localized: "Clear Search"), image: UIImage(systemName: "xmark")) { _ in onClearSearch?() }
        ])
        searchButton.showsMenuAsPrimaryAction = search != nil
        searchButton.isHidden = sortButton.isHidden || onSearch == nil
        self.leadsPage = leadsPage
        layoutButtonRow()
        updateLeadingGuide()
    }

    // MARK: - Focus

    override var canBecomeFocused: Bool { false }

    /// Reachable from inside the header, from anywhere beneath it, or from a view above whose column
    /// overlaps the buttons.
    private func buttonsReachable() -> Bool {
        guard !leadsPage, let window,
              let focused = UIFocusSystem.focusSystem(for: self)?.focusedItem as? UIView else { return true }
        if focused.isDescendant(of: self) { return true }
        let from = focused.convert(focused.bounds, to: window)
        if from.minY >= convert(bounds, to: window).maxY { return true }
        let left = buttons.filter { !$0.isHidden }.map { $0.convert($0.bounds, to: window).minX }.min()
        guard let left else { return false }
        return from.maxX > left
    }

    // Forward focus to the buttons (so the engine moves there on Up/Down into
    // this section rather than skipping past it entirely). A hidden sort button
    // is not focusable, so a programmatic request falls through to the View button.
    override var preferredFocusEnvironments: [UIFocusEnvironment] {
        [sortButton, viewButton, filterButton, shuffleButton, searchButton]
    }
}
