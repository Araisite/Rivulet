// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import Foundation

/// How a detail page shows its file's format, codec, size and bitrate (Settings > Appearance > File Details).
enum FileDetailsStyle: String, CaseIterable {
    case badges, text, off

    static let key = "fileDetailsStyle"
    static var current: FileDetailsStyle {
        UserDefaults.standard.string(forKey: key).flatMap(FileDetailsStyle.init) ?? .badges
    }

    var title: String {
        switch self {
        case .badges: String(localized: "Badges")
        case .text: String(localized: "Text")
        case .off: String(localized: "Off")
        }
    }

    var next: FileDetailsStyle {
        let all = Self.allCases
        return all[(all.firstIndex(of: self)! + 1) % all.count]
    }
}
