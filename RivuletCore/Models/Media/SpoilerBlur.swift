// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import SwiftUI

extension View {
    /// Blurs an episode's still while Hide Spoilers covers it. `width` is the picture's, in points.
    func spoilerBlur(_ item: MediaItem, width: CGFloat) -> some View {
        modifier(SpoilerBlur(item: item, width: width))
    }
}

private struct SpoilerBlur: ViewModifier {
    let item: MediaItem
    let width: CGFloat
    @AppStorage(Spoilers.key) private var hidden = false

    func body(content: Content) -> some View {
        if Spoilers.hides(item, when: hidden) {
            content.blur(radius: width * 0.08, opaque: true).clipped()
        } else {
            content
        }
    }
}
