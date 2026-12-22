// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import XCTest
@testable import Rivulet

final class AudioQualityTests: XCTestCase {
    func test_losslessNamesItsDepthAndRate() {
        XCTAssertEqual(AudioQuality(codec: "flac", bitrate: 2841, sampleRate: 96_000, bitDepth: 24).text,
                       "FLAC · 24-bit/96 kHz · 2841 kbps")
        XCTAssertEqual(AudioQuality(codec: "alac", bitrate: nil, sampleRate: 44_100, bitDepth: 16).text,
                       "ALAC · 16-bit/44.1 kHz")
    }

    func test_lossyLeavesOutTheBitDepth() {
        XCTAssertEqual(AudioQuality(codec: "mp3", bitrate: 320, sampleRate: 44_100, bitDepth: 16).text,
                       "MP3 · 44.1 kHz · 320 kbps")
    }

    func test_whatIsUnknownIsLeftOut() {
        XCTAssertEqual(AudioQuality(codec: "flac", bitrate: 912).text, "FLAC · 912 kbps")
        XCTAssertNil(AudioQuality().text)
        XCTAssertNil(AudioQuality(codec: "", bitrate: 0, sampleRate: 0, bitDepth: 0).text)
    }

    func test_codecNames() {
        let names = ["pcm_s16le": "PCM", "wmav2": "WMA", "opus": "Opus", "vorbis": "Vorbis", "dsd_lsbf": "DSD", "aac": "AAC"]
        for (codec, name) in names { XCTAssertEqual(AudioQuality(codec: codec).codecName, name) }
        XCTAssertNil(AudioQuality(codec: "mov,mp4,m4a").codecName)
    }
}
