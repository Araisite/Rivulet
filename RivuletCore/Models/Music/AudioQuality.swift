// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import Foundation

/// A song file's codec, resolution and bitrate, as Now Playing and the song lists name them.
nonisolated struct AudioQuality: Hashable, Sendable {
    var codec: String?
    /// kbps.
    var bitrate: Int?
    /// Hz.
    var sampleRate: Int?
    var bitDepth: Int?

    /// "FLAC". Nil when unknown, or when a server names several containers instead.
    var codecName: String? {
        guard let codec = codec?.lowercased(), !codec.isEmpty, !codec.contains(",") else { return nil }
        if codec.hasPrefix("pcm") { return "PCM" }
        if codec.hasPrefix("dsd") { return "DSD" }
        if codec.hasPrefix("wma") { return "WMA" }
        switch codec {
        case "opus": return "Opus"
        case "vorbis": return "Vorbis"
        case "wavpack": return "WavPack"
        case "eac3": return "E-AC3"
        case "dca": return "DTS"
        default: return codec.uppercased()
        }
    }

    private var isLossless: Bool {
        guard let codecName else { return false }
        return ["FLAC", "ALAC", "PCM", "WAV", "AIFF", "WavPack", "APE"].contains(codecName)
    }

    /// "FLAC · 24-bit/96 kHz · 2841 kbps", from whatever is known. A lossy file has no bit depth of its own.
    var text: String? {
        let depth = isLossless ? bitDepth.flatMap { $0 > 0 ? "\($0)-bit" : nil } : nil
        let rate = sampleRate.flatMap { $0 > 0 ? String(format: "%g kHz", Double($0) / 1000) : nil }
        let resolution = [depth, rate].compactMap { $0 }.joined(separator: "/")
        let parts = [codecName, resolution.isEmpty ? nil : resolution,
                     bitrate.flatMap { $0 > 0 ? "\($0) kbps" : nil }].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

extension MusicTrack {
    /// What a list knows. Plex and Emby lists leave out the sample rate; `MusicQueue.quality(of:)` has it once a song starts.
    nonisolated var quality: AudioQuality {
        AudioQuality(codec: audioCodec, bitrate: bitrate, sampleRate: sampleRate)
    }
}
