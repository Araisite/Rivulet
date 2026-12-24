// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//
//  PlayerBufferingIndicator.swift
//  Rivulet
//
//  The spinner over a picture that has stalled. Shared by the film and Live TV players.
//

import UIKit

/// Centre it over the video and call `setBuffering` with every state change. It waits
/// out short dips itself, sizes itself, and is hidden whenever it is not spinning, so
/// it never covers a focusable view.
final class PlayerBufferingIndicator: UIView {
    /// How long a stall lasts before the spinner shows.
    static let defaultDelay: TimeInterval = 0.7

    private let spinner = UIActivityIndicatorView(style: .large)
    private let delay: TimeInterval
    private var showTimer: Timer?
    /// What the last `setBuffering` asked for.
    private(set) var isBuffering = false

    init(delay: TimeInterval = PlayerBufferingIndicator.defaultDelay) {
        self.delay = delay
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        isHidden = true
        alpha = 0
        spinner.color = .white
        spinner.hidesWhenStopped = false
        // Readable over a bright frame without a plate behind it.
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.5
        layer.shadowRadius = 12
        layer.shadowOffset = .zero
        spinner.translatesAutoresizingMaskIntoConstraints = false
        addSubview(spinner)
        NSLayoutConstraint.activate([
            spinner.topAnchor.constraint(equalTo: topAnchor),
            spinner.bottomAnchor.constraint(equalTo: bottomAnchor),
            spinner.leadingAnchor.constraint(equalTo: leadingAnchor),
            spinner.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var canBecomeFocused: Bool { false }

    /// Safe to repeat: a second `true` does not restart the wait.
    func setBuffering(_ buffering: Bool) {
        guard buffering != isBuffering else { return }
        isBuffering = buffering
        showTimer?.invalidate()
        showTimer = nil
        if buffering {
            showTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
                Task { @MainActor in self?.show() }
            }
        } else {
            hide()
        }
    }

    private func show() {
        guard isBuffering else { return }
        isHidden = false
        spinner.startAnimating()
        UIView.animate(withDuration: 0.2, delay: 0, options: .beginFromCurrentState) { self.alpha = 1 }
    }

    /// At once: the picture is moving again.
    private func hide() {
        layer.removeAllAnimations()
        alpha = 0
        isHidden = true
        spinner.stopAnimating()
    }
}
