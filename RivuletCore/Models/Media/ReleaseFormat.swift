// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import Foundation

/// Where a file came from ("Remux", "WEB-DL"), read from its name: no server reports it.
nonisolated enum ReleaseFormat {
    /// The first match wins, so "BluRay.REMUX" is a remux.
    private static let patterns: [(name: String, pattern: String)] = [
        ("Remux", #"(?:bd|br|uhd)?[ ._-]?remux"#),
        ("4KLight", #"4k[ ._-]?light"#),
        ("HDLight", #"m?hd[ ._-]?light"#),
        ("WEB-DL", #"web[ ._-]?dl"#),
        ("WEBRip", #"web[ ._-]?rip"#),
        ("BDRip", #"(?:bd|br)[ ._-]?rip"#),
        ("Blu-ray", #"blu[ ._-]?ray|bdmv|bd(?:25|50|66|100)"#),
        ("HDTV", #"(?:hd|uhd|pd)tv(?:[ ._-]?rip)?"#),
        ("DVDRip", #"dvd[ ._-]?rip"#),
        ("DVD", #"dvd(?:5|9)?"#),
        ("CAM", #"(?:hd)?cam[ ._-]?rip|hd[ ._-]?cam|telesync|hd[ ._-]?ts"#),
        // Alone, "web" can be part of a title ("Charlotte's Web"), so it counts only after the resolution.
        ("WEB", #"(?<=(?:2160|1080|720|480)p[ ._-])(?:[a-z0-9]+[ ._-])?web"#)
    ]

    /// `path` may be a full path or a bare name; only the last component is read.
    static func name(in path: String?) -> String? {
        guard let file = path?.split(whereSeparator: { "/\\".contains($0) }).last else { return nil }
        return patterns.first {
            file.range(of: "(?<![A-Za-z0-9])(?:\($0.pattern))(?![A-Za-z0-9])",
                       options: [.regularExpression, .caseInsensitive]) != nil
        }?.name
    }
}
