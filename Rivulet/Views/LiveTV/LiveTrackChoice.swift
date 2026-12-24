// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import Foundation

/// The viewer's audio and subtitle picks in one Live TV player, put back after a channel change
/// or a retune. Held in memory only: never a saved preference.
struct LiveTrackChoice: Equatable {
    enum Subtitles: Equatable {
        case off
        case language(String, forced: Bool, hearingImpaired: Bool)
    }

    private(set) var audioLanguage: String?
    private(set) var subtitles: Subtitles?

    /// A track with no language can't be found again, so it clears the pick.
    mutating func pickAudio(language: String?) {
        audioLanguage = TrackLanguage.isKnown(language) ? language : nil
    }

    mutating func pickSubtitlesOff() {
        subtitles = .off
    }

    mutating func pickSubtitles(language: String?, forced: Bool = false, hearingImpaired: Bool = false) {
        if let language, TrackLanguage.isKnown(language) {
            subtitles = .language(language, forced: forced, hearingImpaired: hearingImpaired)
        } else {
            subtitles = nil
        }
    }

    /// The audio track to switch to; nil leaves the stream's own.
    func audioTrackId(in tracks: [MediaTrack], current: Int?) -> Int? {
        guard let audioLanguage else { return nil }
        let matches = tracks.filter { TrackLanguage.matches($0.languageCode ?? $0.language, audioLanguage) }
        guard !matches.contains(where: { $0.id == current }) else { return nil }
        return TrackIntentResolver.resolveAudio(intent: AudioIntent(language: audioLanguage), in: matches)?.id
    }

    /// The subtitle selection to make (`.some(nil)` is off); nil leaves the stream's own.
    func subtitleSelection(in tracks: [MediaTrack]) -> Int?? {
        switch subtitles {
        case nil:
            return nil
        case .off?:
            return .some(nil)
        case let .language(language, forced, hearingImpaired)?:
            let intent = SubtitleIntent.track(language: language, forced: forced,
                                              hearingImpaired: hearingImpaired, codec: nil)
            guard let match = TrackIntentResolver.resolveSubtitle(intent: intent, in: tracks) else { return nil }
            return match.id
        }
    }
}
