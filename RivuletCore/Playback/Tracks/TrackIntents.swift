// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import Foundation

/// The audio and subtitle choices a title plays by: its library's own (Settings > Playback >
/// Languages by Library) where it has them, else the profile's (`TrackIntentStore`). A pick in the
/// player goes back where the choice came from, so one made in Anime leaves Movies alone.
///
/// Plex libraries only: a Jellyfin or Emby item doesn't say which library it is in.
struct TrackIntents: Equatable {
    /// `<server machine id>/<section id>`; nil when the title's library isn't known.
    let library: String?

    /// The profile's choices alone.
    static let profile = TrackIntents(library: nil)

    init(library: String?) { self.library = library }

    /// `providerID` nil is the selected Plex server, whose provider id can change between launches.
    init(providerID: String?, libraryID: String?) {
        guard let libraryID, !libraryID.isEmpty else { self.init(library: nil); return }
        let machineID: String?
        if providerID == nil || providerID == MediaProviderRegistry.shared.plexProvider?.id {
            machineID = PlexAuthManager.shared.selectedServerMachineID
        } else {
            machineID = providerID.flatMap { $0.hasPrefix("plex:") ? String($0.dropFirst("plex:".count)) : nil }
        }
        self.init(library: machineID.map { "\($0)/\(libraryID)" })
    }

    init(item: PlexMetadata, providerID: String? = nil) {
        self.init(providerID: item.serverID.map { "plex:\($0)" } ?? providerID,
                  libraryID: item.librarySectionID.map(String.init))
    }

    init(playback: ProviderPlayback) {
        self.init(providerID: playback.item.ref.providerID,
                  libraryID: playback.detail.item.libraryID ?? playback.item.libraryID)
    }

    /// The libraries that can have their own languages: a Plex server's movies and shows.
    static func offers(_ library: MediaLibrary) -> Bool {
        library.providerID.hasPrefix("plex:") && [.movies, .shows, .mixed].contains(library.kind)
    }

    // MARK: The library's own

    static let keyPrefix = "trackIntent.library."
    private func key(_ name: String) -> String? { library.map { "\(Self.keyPrefix)\($0).\(name)" } }

    var ownAudio: AudioIntent? {
        get { key("audio").flatMap { TrackIntentStore.stored($0) } }
        nonmutating set { if let key = key("audio") { TrackIntentStore.store(newValue, key) } }
    }

    var ownSubtitles: SubtitleIntent? {
        get { key("subtitle").flatMap { TrackIntentStore.stored($0) } }
        nonmutating set { if let key = key("subtitle") { TrackIntentStore.store(newValue, key) } }
    }

    /// The Foreign Audio a pick displaced here (`TrackIntentStore.subtitleResume`).
    private var ownResume: SubtitleIntent? {
        get { key("subtitleResume").flatMap { TrackIntentStore.stored($0) } }
        nonmutating set { if let key = key("subtitleResume") { TrackIntentStore.store(newValue, key) } }
    }

    // MARK: What playback resolves against

    var audioIntent: AudioIntent? { ownAudio ?? TrackIntentStore.audioIntent }
    var effectiveAudioIntent: AudioIntent { ownAudio ?? TrackIntentStore.effectiveAudioIntent }
    var subtitleIntent: SubtitleIntent? { ownSubtitles ?? TrackIntentStore.subtitleIntent }
    var effectiveSubtitleIntent: SubtitleIntent {
        TrackIntentStore.effectiveSubtitleIntent(stored: subtitleIntent,
                                                 captionsAlwaysOn: SystemMediaAccessibility.captionsAlwaysOn)
    }

    // MARK: Player picks

    func savePick(audio track: MediaTrack) {
        if ownAudio != nil { ownAudio = AudioIntent(from: track) } else { TrackIntentStore.audioIntent = AudioIntent(from: track) }
    }

    func savePick(_ track: MediaTrack?, audioLanguage: String?) {
        guard let own = ownSubtitles else {
            return TrackIntentStore.savePick(track, audioLanguage: audioLanguage)
        }
        let saved = SubtitleIntent.afterPick(track, replacing: own, resuming: ownResume, audioLanguage: audioLanguage)
        ownSubtitles = saved.intent
        ownResume = saved.resume
    }

    // MARK: Settings

    /// The subtitle language Settings shows for the library.
    var subtitleLanguage: String { ownSubtitles?.language ?? TrackIntentStore.subtitleLanguage }

    var subtitleMode: SubtitleMode? { ownSubtitles.map(SubtitleMode.init) }

    /// nil goes back to the profile's choice. A language keeps the mode, and a mode the language.
    func setSubtitles(mode: SubtitleMode?, language: String? = nil) {
        ownResume = nil
        ownSubtitles = mode.map {
            SubtitleIntent(mode: $0, language: language ?? subtitleLanguage,
                           hearingImpaired: TrackIntentStore.subtitleSDH, codec: ownSubtitles?.codec)
        }
    }

    /// "Japanese · French": the audio, then the subtitles. "Default" when the library has neither.
    var summary: String {
        let fallback = String(localized: "Default")
        guard ownAudio != nil || ownSubtitles != nil else { return fallback }
        let audio = ownAudio.map { TrackLanguage.audioSettingName(TrackLanguage.normalize($0.language)) } ?? fallback
        let subtitles = ownSubtitles.map {
            $0 == .off ? SubtitleMode.off.title : TrackLanguage.displayName(TrackLanguage.normalize(subtitleLanguage))
        } ?? fallback
        return "\(audio) · \(subtitles)"
    }
}
