// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2026 Bain Gurley

import Foundation

/// Whether a Plex library's grid lists its collections among the titles, as the library's own
/// Collections setting asks. Off unless asked for: they have a page of their own
/// (`collections(in:)`), and among the films they read as films. tvOS only: the iOS and Mac grids never list them.
nonisolated enum LibraryCollections {
    static let key = "showLibraryCollections"
    static let inGridDefault = false
    static var inGrid: Bool { UserDefaults.standard.object(forKey: key) as? Bool ?? inGridDefault }
}
