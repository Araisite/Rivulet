// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import Foundation

/// The last good link measurement per server and network, shared by every play, so Auto does not
/// read 4 MB again for each title. Only successful probes are kept.
nonisolated final class ThroughputCache: @unchecked Sendable {
    static let shared = ThroughputCache()
    /// How long a measurement stands.
    static let lifetime: TimeInterval = 600

    typealias Reading = (kbps: Int, at: Date)

    /// The same server over another network, or on a network that counts as away, is another link.
    nonisolated struct Key: Hashable, Sendable {
        let host: String
        let network: String
        let isAwayPath: Bool

        init(host: String, network: String, isAwayPath: Bool) {
            self.host = host
            self.network = network
            self.isAwayPath = isAwayPath
        }

        /// Any URL on the server, over the network in use now; nil without a host.
        init?(serverURL: String) {
            guard let parts = URLComponents(string: serverURL), let host = parts.host, !host.isEmpty else { return nil }
            self.init(host: "\(host.lowercased()):\(parts.port.map(String.init) ?? parts.scheme ?? "")",
                      network: NetworkPathMonitor.shared.interfaceKind,
                      isAwayPath: NetworkPathMonitor.shared.isAwayPath)
        }
    }

    private let lock = NSLock()
    private var readings: [Key: Reading] = [:]

    func reading(for key: Key, now: Date = Date()) -> Reading? {
        lock.lock(); defer { lock.unlock() }
        guard let reading = readings[key], now.timeIntervalSince(reading.at) < Self.lifetime else { return nil }
        return reading
    }

    func store(_ reading: Reading, for key: Key) {
        lock.lock(); defer { lock.unlock() }
        readings[key] = reading
    }

    func forget(_ key: Key) {
        lock.lock(); defer { lock.unlock() }
        readings[key] = nil
    }
}
