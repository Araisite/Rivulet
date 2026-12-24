// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import SwiftUI

/// Audio and subtitle languages for each Plex library, on iOS and Mac (tvOS has its own Settings pages).
struct LibraryLanguagesView: View {
    @EnvironmentObject private var browse: BrowseStore

    private var libraries: [MediaLibrary] { browse.libraries.filter(TrackIntents.offers) }

    var body: some View {
        Form {
            ForEach(libraries, id: \.self) { library in
                LibraryLanguagesSection(title: browse.labels.title(library.title, providerID: library.providerID),
                                        intents: TrackIntents(providerID: library.providerID, libraryID: library.id))
            }
            Section {} footer: {
                Text("Default follows the Playback settings. A track you pick in the player also changes its library's choice here.")
            }
        }
        .navigationTitle("Languages by Library")
    }
}

private struct LibraryLanguagesSection: View {
    let title: String
    let intents: TrackIntents
    /// Bumped on every write: `TrackIntentStore` is not observable.
    @State private var revision = 0

    var body: some View {
        let _ = revision
        Section(title) {
            Picker("Audio Language", selection: binding(
                get: { intents.ownAudio.map { TrackLanguage.normalize($0.language) } ?? "" },
                set: { intents.ownAudio = $0.isEmpty ? nil : AudioIntent(language: $0) }
            )) {
                Text("Default").tag("")
                ForEach([TrackLanguage.original] + TrackLanguage.sortedChoices, id: \.self) {
                    Text(TrackLanguage.audioSettingName($0)).tag($0)
                }
            }
            Picker("Subtitles", selection: binding(get: { intents.subtitleMode }, set: { intents.setSubtitles(mode: $0) })) {
                Text("Default").tag(SubtitleMode?.none)
                ForEach(SubtitleMode.choices(current: intents.subtitleMode), id: \.self) { Text($0.title).tag(Optional($0)) }
            }
            Picker("Subtitle Language", selection: binding(
                get: { TrackLanguage.normalize(intents.subtitleLanguage) },
                set: { intents.setSubtitles(mode: intents.subtitleMode, language: $0) }
            )) {
                ForEach(TrackLanguage.sortedChoices, id: \.self) { Text(TrackLanguage.displayName($0)).tag($0) }
            }
            .disabled(intents.subtitleMode == nil || intents.subtitleMode == .off)
        }
        .onAppear { revision += 1 }
    }

    private func binding<Value>(get: @escaping () -> Value, set: @escaping (Value) -> Void) -> Binding<Value> {
        Binding(get: get, set: { set($0); revision += 1 })
    }
}
