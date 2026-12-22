// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import Accelerate
import AVFoundation
import MediaToolbox
import os

/// The playing song's spectrum, for Now Playing's bars. An audio tap copies the sound on its way out
/// and never changes it; the bars are computed when a view asks, so nothing runs while none is on screen.
nonisolated final class MusicSpectrum: @unchecked Sendable {
    static let shared = MusicSpectrum()
    /// Settings > Music > Visualizer. Off leaves the sound untapped, from the next song loaded.
    static let settingKey = "musicVisualizer"
    static var isOn: Bool { UserDefaults.standard.object(forKey: settingKey) as? Bool ?? true }
    static let bandCount = 32
    private static let size = 2048

    private struct Ring {
        var samples = [Float](repeating: 0, count: MusicSpectrum.size)
        var head = 0
        var rate: Double = 44_100
        /// When sound last came through, in `ProcessInfo.systemUptime`.
        var heardAt: TimeInterval = -.infinity
    }

    private let ring = OSAllocatedUnfairLock(initialState: Ring())
    private let fft = vDSP.FFT(log2n: vDSP_Length(11), radix: .radix2, ofType: DSPSplitComplex.self)!
    private let window = vDSP.window(ofType: Float.self, usingSequence: .hanningDenormalized,
                                     count: MusicSpectrum.size, isHalfWindow: false)

    // MARK: - Tap

    /// One tap serves a whole queue player. A tap per item costs the gapless hand-off 0.3 s (measured), and
    /// so does tapping an item that has begun to load: attach it before the item joins the queue.
    static func makeTap() -> MTAudioProcessingTap? {
        var callbacks = MTAudioProcessingTapCallbacks(
            version: kMTAudioProcessingTapCallbacksVersion_0, clientInfo: nil, init: nil, finalize: nil,
            prepare: { _, _, format in
                let rate = format.pointee.mSampleRate
                MusicSpectrum.shared.ring.withLock { $0.rate = rate }
            },
            unprepare: nil,
            process: { tap, frames, _, buffers, framesOut, flagsOut in
                guard MTAudioProcessingTapGetSourceAudio(tap, frames, buffers, flagsOut, nil, framesOut) == noErr else { return }
                MusicSpectrum.shared.hear(UnsafeMutableAudioBufferListPointer(buffers), frames: framesOut.pointee)
            })
        var tap: MTAudioProcessingTap?
        MTAudioProcessingTapCreate(kCFAllocatorDefault, &callbacks, kMTAudioProcessingTapCreationFlag_PostEffects, &tap)
        return tap
    }

    /// Taps `item`'s sound. False for anything but mono and stereo: a tap decodes surround and Atmos,
    /// which would cost them their own output.
    @MainActor static func attach(_ tap: MTAudioProcessingTap, to item: AVPlayerItem) async -> Bool {
        guard let track = try? await item.asset.loadTracks(withMediaType: .audio).first,
              let format = try? await track.load(.formatDescriptions).first,
              let channels = CMAudioFormatDescriptionGetStreamBasicDescription(format)?.pointee.mChannelsPerFrame,
              (1...2).contains(channels) else { return false }
        let parameters = AVMutableAudioMixInputParameters(track: track)
        parameters.audioTapProcessor = tap
        let mix = AVMutableAudioMix()
        mix.inputParameters = [parameters]
        item.audioMix = mix
        return true
    }

    /// On the audio thread: copies one channel, and skips a buffer rather than wait for a reader.
    private func hear(_ buffers: UnsafeMutableAudioBufferListPointer, frames: CMItemCount) {
        guard frames > 0, let first = buffers.first, let data = first.mData?.assumingMemoryBound(to: Float.self) else { return }
        let stride = Int(max(1, first.mNumberChannels))
        let count = min(Int(frames), Int(first.mDataByteSize) / MemoryLayout<Float>.size / stride)
        nonisolated(unsafe) let samples = data
        _ = ring.withLockIfAvailable { ring in
            for index in 0..<count {
                ring.samples[ring.head] = samples[index * stride]
                ring.head = (ring.head + 1) % MusicSpectrum.size
            }
            ring.heardAt = ProcessInfo.processInfo.systemUptime
        }
    }

    // MARK: - Bands

    /// Each band's level now, 0 to 1, low notes first. Nil when no tapped sound is playing.
    func levels() -> [Float]? {
        let (samples, rate, heardAt) = ring.withLock { ring in
            (Array(ring.samples[ring.head...] + ring.samples[..<ring.head]), ring.rate, ring.heardAt)
        }
        guard ProcessInfo.processInfo.systemUptime - heardAt < 0.5 else { return nil }
        return levels(of: samples, rate: rate)
    }

    func levels(of samples: [Float], rate: Double) -> [Float] {
        let half = Self.size / 2
        let windowed = vDSP.multiply(samples, window)
        var real = [Float](repeating: 0, count: half), imaginary = real, power = real
        real.withUnsafeMutableBufferPointer { real in
            imaginary.withUnsafeMutableBufferPointer { imaginary in
                var split = DSPSplitComplex(realp: real.baseAddress!, imagp: imaginary.baseAddress!)
                windowed.withUnsafeBytes {
                    vDSP_ctoz($0.bindMemory(to: DSPComplex.self).baseAddress!, 2, &split, 1, vDSP_Length(half))
                }
                fft.forward(input: split, output: &split)
                split.imagp[0] = 0 // the packed Nyquist bin
                vDSP.squareMagnitudes(split, result: &power)
            }
        }
        // Bands widen with pitch, as hearing does: 40 Hz to 16 kHz.
        let (low, high) = (40.0, min(16_000, rate / 2))
        let perBin = rate / Double(Self.size)
        return (0..<Self.bandCount).map { band in
            func edge(_ index: Int) -> Int { Int((low * pow(high / low, Double(index) / Double(Self.bandCount)) / perBin).rounded()) }
            let from = min(max(1, edge(band)), half - 1)
            let peak = power[from..<min(half, max(from + 1, edge(band + 1)))].max() ?? 0
            // A full-scale tone reads 0 dB. Music falls about 3 dB an octave, so high bands are lifted.
            let decibels = 10 * log10(max(peak, 1e-12)) - 20 * log10(Float(half))
            let tilt = 18 * Float(band) / Float(Self.bandCount)
            // The curve spreads loud levels apart, or loud music stands every bar near the top.
            return pow(min(1, max(0, (decibels + tilt + 60) / 55)), 1.7)
        }
    }
}

/// Bars that follow the sound: up at once, down slowly.
nonisolated struct MusicSpectrumBars {
    private(set) var levels = [Float](repeating: 0, count: MusicSpectrum.bandCount)
    var isFlat: Bool { levels.allSatisfy { $0 < 0.01 } }

    mutating func follow(_ target: [Float]?, after seconds: TimeInterval) {
        let up = Float(1 - exp(-seconds / 0.04)), down = Float(1 - exp(-seconds / 0.2))
        for index in levels.indices {
            let goal = target?[index] ?? 0
            levels[index] += (goal - levels[index]) * (goal > levels[index] ? up : down)
        }
    }

    /// Rounded bars standing on the bottom edge. A silent band draws nothing.
    func path(in rect: CGRect) -> CGPath {
        let pitch = rect.width / CGFloat(levels.count), width = pitch * 0.55
        let path = CGMutablePath()
        for (index, level) in levels.enumerated() where level >= 0.01 {
            let height = min(rect.height, max(width, CGFloat(level) * rect.height))
            path.addRoundedRect(in: CGRect(x: rect.minX + (CGFloat(index) + 0.5) * pitch - width / 2, y: rect.maxY - height,
                                           width: width, height: height), cornerWidth: width / 2, cornerHeight: width / 2)
        }
        return path
    }
}
