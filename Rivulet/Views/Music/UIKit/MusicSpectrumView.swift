// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import UIKit

/// Now Playing's spectrum. It draws only while a song plays on screen, and falls flat on a pause.
@MainActor
final class MusicSpectrumView: UIView {
    override class var layerClass: AnyClass { CAShapeLayer.self }

    var isPlaying = false { didSet { if isPlaying != oldValue { start() } } }

    private var bars = MusicSpectrumBars()
    private var link: CADisplayLink?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        (layer as! CAShapeLayer).fillColor = UIColor(white: 1, alpha: 0.5).cgColor
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        window == nil ? stop() : start()
    }

    private func start() {
        guard link == nil, isPlaying, window != nil, MusicSpectrum.isOn, !UIAccessibility.isReduceMotionEnabled else { return }
        // A weak proxy: the link retains its target.
        let link = CADisplayLink(target: LinkProxy(self), selector: #selector(LinkProxy.tick(_:)))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    private func stop() {
        link?.invalidate()
        link = nil
    }

    fileprivate func step(_ link: CADisplayLink) {
        bars.follow(isPlaying ? MusicSpectrum.shared.levels() : nil, after: min(0.1, link.targetTimestamp - link.timestamp))
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        (layer as! CAShapeLayer).path = bars.path(in: bounds)
        CATransaction.commit()
        if !isPlaying, bars.isFlat { stop() }
    }

    private final class LinkProxy: NSObject {
        private weak var owner: MusicSpectrumView?
        init(_ owner: MusicSpectrumView) { self.owner = owner }
        @objc func tick(_ link: CADisplayLink) {
            guard let owner else { return link.invalidate() }
            owner.step(link)
        }
    }
}
