// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//  The switch at the top of a library: Recommended (hero and rows), Browse (every title) or
//  Collections, which only a library that has some offers.
//  Keep the view exactly the capsule's size: focus occlusion is geometric.

import UIKit

/// Which page a library tab shows, saved per library and profile. iOS and Mac have the same ones.
enum LibraryPage: String, CaseIterable {
    case recommended, browse, collections

    // Display name; rawValue is persisted.
    var title: String {
        switch self {
        case .recommended: String(localized: "Recommended")
        case .browse: String(localized: "Browse")
        case .collections: String(localized: "Collections")
        }
    }
}

final class LibraryPageSwitchView: UIView {
    var onSelect: ((LibraryPage) -> Void)?

    var page: LibraryPage {
        didSet { updateSegments() }
    }

    var offersCollections: Bool {
        didSet { if offersCollections != oldValue { layoutSegments() } }
    }

    private let segments = LibraryPage.allCases.map { Segment(page: $0) }
    private let stack = UIStackView()

    init(page: LibraryPage, offersCollections: Bool) {
        self.page = page
        self.offersCollections = offersCollections
        super.init(frame: .zero)

        let glass = UIVisualEffectView(effect: UIGlassEffect(style: .regular))
        glass.layer.cornerRadius = ShellPillMetrics.height / 2
        glass.layer.cornerCurve = .continuous
        glass.clipsToBounds = true
        glass.isUserInteractionEnabled = false
        for view in [glass, stack] as [UIView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
            NSLayoutConstraint.activate([
                view.topAnchor.constraint(equalTo: topAnchor),
                view.bottomAnchor.constraint(equalTo: bottomAnchor),
                view.leadingAnchor.constraint(equalTo: leadingAnchor),
                view.trailingAnchor.constraint(equalTo: trailingAnchor),
            ])
        }
        heightAnchor.constraint(equalToConstant: ShellPillMetrics.height).isActive = true

        for segment in segments {
            segment.addAction(UIAction { [weak self, page = segment.page] _ in self?.onSelect?(page) },
                              for: .primaryActionTriggered)
        }
        layoutSegments()
        updateSegments()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// Taken out of the stack rather than hidden: a stack's zero width for a hidden view fights the
    /// segment's own padding.
    private func layoutSegments() {
        for segment in segments {
            if segment.page == .collections, !offersCollections {
                segment.removeFromSuperview()
            } else if segment.superview == nil {
                stack.addArrangedSubview(segment)
            }
        }
    }

    /// The pages on show, in order (tests).
    var shownPages: [LibraryPage] { stack.arrangedSubviews.compactMap { ($0 as? Segment)?.page } }

    private func updateSegments() {
        for segment in segments { segment.isCurrent = segment.page == page }
    }

    /// Focus arrives on the page being shown.
    override var preferredFocusEnvironments: [UIFocusEnvironment] {
        segments.filter(\.isCurrent)
    }

    // MARK: - Segment

    private final class Segment: UIButton {
        let page: LibraryPage

        var isCurrent = false {
            didSet {
                accessibilityTraits = isCurrent ? [.button, .selected] : .button
                render(focused: isFocused)
            }
        }

        private let fill = UIView()
        private let label = UILabel()

        init(page: LibraryPage) {
            self.page = page
            super.init(frame: .zero)
            accessibilityLabel = page.title
            fill.layer.cornerRadius = ShellPillMetrics.height / 2
            fill.layer.cornerCurve = .continuous
            fill.isUserInteractionEnabled = false
            label.text = page.title
            label.font = HeroPillButton.titleFont
            for view in [fill, label] as [UIView] {
                view.translatesAutoresizingMaskIntoConstraints = false
                addSubview(view)
            }
            NSLayoutConstraint.activate([
                fill.topAnchor.constraint(equalTo: topAnchor),
                fill.bottomAnchor.constraint(equalTo: bottomAnchor),
                fill.leadingAnchor.constraint(equalTo: leadingAnchor),
                fill.trailingAnchor.constraint(equalTo: trailingAnchor),
                label.centerYAnchor.constraint(equalTo: centerYAnchor),
                label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: HeroPillButton.sidePadding),
                label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -HeroPillButton.sidePadding),
            ])
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }

        override var canBecomeFocused: Bool { true }

        override func didUpdateFocus(in context: UIFocusUpdateContext, with coordinator: UIFocusAnimationCoordinator) {
            super.didUpdateFocus(in: context, with: coordinator)
            let focused = context.nextFocusedView === self
            coordinator.addCoordinatedAnimations { [weak self] in self?.render(focused: focused) }
        }

        private func render(focused: Bool) {
            fill.backgroundColor = focused ? .white : UIColor.white.withAlphaComponent(isCurrent ? 0.2 : 0)
            label.textColor = focused ? .black : UIColor.white.withAlphaComponent(isCurrent ? 1 : 0.7)
        }
    }
}
