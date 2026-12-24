// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2026 Bain Gurley

import SwiftUI

/// A collection's titles, in the collection's own order.
struct IOSCollectionPage: View {
    let collection: MediaItem
    @EnvironmentObject private var browse: BrowseStore
    @State private var members: [MediaItem]?
    @State private var error: String?

    var body: some View {
        Group {
            if let members, !members.isEmpty {
                ScrollView { IOSPlexPosterGrid(items: members, loadMore: nil).padding(.vertical) }
            } else if members != nil {
                ContentUnavailableView("No Items", systemImage: "square.stack")
            } else if let error {
                IOSPlexErrorView(title: "Couldn't Load Collection", message: error) { await load() }
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle(collection.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: browse.watchStateRevision) { await load() }
    }

    private func load() async {
        do {
            members = try await browse.provider(for: collection.ref).members(of: collection.ref)
            error = nil
        } catch let error where isCancellationError(error) {
            return
        } catch {
            self.error = error.localizedDescription
        }
    }
}
