// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2026 Bain Gurley

import XCTest
@testable import Rivulet

/// The first sign-in picks the account's profile before a server is chosen, so it can't be entered.
/// The host still has to hear of it: library settings are saved per profile.
@MainActor
final class FirstProfileSelectionTests: XCTestCase {
    func test_aProfileTakenWithoutEntryIsSavedAndAnnounced() {
        let manager = PlexUserProfileManager.shared, defaults = UserDefaults.standard
        let keys = ["selectedPlexUserId", "selectedPlexUserUUID", "selectedPlexUserName"]
        let saved = keys.map { defaults.object(forKey: $0) }
        let user = manager.selectedUser, hook = PlexUserProfileManager.onInitialProfileSelected
        defer {
            zip(keys, saved).forEach { defaults.set($1, forKey: $0) }
            manager.selectedUser = user
            PlexUserProfileManager.onInitialProfileSelected = hook
        }
        var announced: Int?
        PlexUserProfileManager.onInitialProfileSelected = { announced = manager.selectedUser?.id }

        manager.selectWithoutEntry(PlexHomeUser(id: 41, uuid: "u", title: "Owner"))

        XCTAssertEqual(announced, 41, "told once the profile is in place")
        XCTAssertEqual(defaults.integer(forKey: "selectedPlexUserId"), 41)
    }
}
