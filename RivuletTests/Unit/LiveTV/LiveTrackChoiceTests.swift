import XCTest
@testable import Rivulet

@MainActor
final class LiveTrackChoiceTests: XCTestCase {
    private func track(_ id: Int, _ language: String?, forced: Bool = false) -> MediaTrack {
        MediaTrack(id: id, name: "Track \(id)", languageCode: language, isForced: forced)
    }

    func test_noPick_leavesStreamAlone() {
        let choice = LiveTrackChoice()
        XCTAssertNil(choice.audioTrackId(in: [track(1, "fre")], current: nil))
        XCTAssertNil(choice.subtitleSelection(in: [track(2, "fre")]))
    }

    func test_audioPick_findsSameLanguageUnderAnotherCode() {
        var choice = LiveTrackChoice()
        choice.pickAudio(language: "fr")
        XCTAssertEqual(choice.audioTrackId(in: [track(1, "eng"), track(2, "fre")], current: 1), 2)
    }

    func test_audioPick_keepsCurrentTrackInThatLanguage_andIgnoresNoMatch() {
        var choice = LiveTrackChoice()
        choice.pickAudio(language: "eng")
        XCTAssertNil(choice.audioTrackId(in: [track(1, "eng"), track(2, "eng")], current: 2))
        XCTAssertNil(choice.audioTrackId(in: [track(3, "deu")], current: 3))
    }

    func test_subtitlesOff_isASelection() {
        var choice = LiveTrackChoice()
        choice.pickSubtitlesOff()
        XCTAssertEqual(choice.subtitleSelection(in: [track(1, "eng")]), .some(nil))
    }

    func test_subtitleLanguage_prefersFullTrack_andIgnoresNoMatch() {
        var choice = LiveTrackChoice()
        choice.pickSubtitles(language: "fra")
        XCTAssertEqual(choice.subtitleSelection(in: [track(1, "fre", forced: true), track(2, "fre")]), .some(2))
        XCTAssertNil(choice.subtitleSelection(in: [track(3, "eng")]))
    }

    func test_pickWithoutLanguage_clearsThePick() {
        var choice = LiveTrackChoice()
        choice.pickAudio(language: "eng")
        choice.pickAudio(language: "und")
        choice.pickSubtitlesOff()
        choice.pickSubtitles(language: nil)
        XCTAssertNil(choice.audioLanguage)
        XCTAssertNil(choice.subtitles)
    }
}
