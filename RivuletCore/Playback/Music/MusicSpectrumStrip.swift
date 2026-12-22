// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import SwiftUI

/// The playing song's spectrum on iPhone, iPad and Mac. tvOS draws its own in `MusicSpectrumView`.
struct MusicSpectrumStrip: View {
    let isPlaying: Bool
    @AppStorage(MusicSpectrum.settingKey) private var isOn = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var follower = Follower()

    private final class Follower {
        var bars = MusicSpectrumBars()
        var last: Date?

        func step(to date: Date) {
            bars.follow(MusicSpectrum.shared.levels(), after: last.map { min(0.1, date.timeIntervalSince($0)) } ?? 0)
            last = date
        }
    }

    var body: some View {
        if isOn, !reduceMotion {
            TimelineView(.animation(minimumInterval: 1 / 60, paused: !isPlaying)) { timeline in
                Canvas { context, size in
                    follower.step(to: timeline.date)
                    context.fill(Path(follower.bars.path(in: CGRect(origin: .zero, size: size))), with: .foreground)
                }
            }
            .opacity(isPlaying ? 1 : 0)
            .animation(.easeOut(duration: 0.3), value: isPlaying)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}
