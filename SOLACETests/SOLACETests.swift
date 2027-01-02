import XCTest
@testable import SOLACE

final class SOLACETests: XCTestCase {
    private let url = FileManager.default.temporaryDirectory.appending(path: "journal-test.json")

    override func setUp() { try? FileManager.default.removeItem(at: url) }

    func testEntriesSurviveReload() {
        JournalStore(url: url).save(JournalEntry(text: "hello"))
        XCTAssertEqual(JournalStore(url: url).entries.map(\.text), ["hello"])
    }

    func testJournalStaysOutOfBackups() throws {
        let store = JournalStore(url: url)
        store.save(JournalEntry(text: "one"))
        store.save(JournalEntry(text: "two"))
        let values = try URL(fileURLWithPath: url.path).resourceValues(forKeys: [.isExcludedFromBackupKey])
        XCTAssertEqual(values.isExcludedFromBackup, true)
    }

    func testStreakAndOneCheckInPerDay() {
        let store = JournalStore(url: url)
        let now = Date()
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: now)!
        store.checkIn(.sad, on: yesterday)
        XCTAssertEqual(store.streak(today: now), 1)
        store.checkIn(.sad, on: now)
        store.checkIn(.happy, on: now)
        XCTAssertEqual(store.entries.count, 2)
        XCTAssertEqual(store.streak(today: now), 2)
    }

    func testBlobPointsAtTheRightThing() {
        let quiet = Vitals(restingHeart: 60, steps: 1000, calories: 50)
        XCTAssertEqual(Attention.first(quiet, hasMood: true, hour: 16), .steps)
        XCTAssertNil(Attention.first(quiet, hasMood: true, hour: 9))
        XCTAssertEqual(Attention.first(Vitals(), hasMood: false, hour: 20), .mood)
        XCTAssertEqual(Attention.first(Vitals(restingHeart: 110), hasMood: true, hour: 9), .heart)
    }

    func testOverlappingSleepCountsOnce() {
        let t = Date(timeIntervalSince1970: 0)
        let night = [DateInterval(start: t, duration: 3600), DateInterval(start: t.addingTimeInterval(1800), duration: 3600),
                     DateInterval(start: t.addingTimeInterval(7200), duration: 600)]
        XCTAssertEqual(SleepSummary.covered(night), 6000)
    }

    func testCrisisWordsAreCaught() {
        XCTAssertTrue(Friend.soundsLikeCrisis("Some days I want to die"))
        XCTAssertFalse(Friend.soundsLikeCrisis("This exam is killing me"))
    }

    func testEveryTrickStartsAndEndsAtRest() {
        for trick in Trick.allCases {
            XCTAssertEqual(Pose.of(trick, 0), Pose())
            XCTAssertEqual(Pose.of(trick, 1), Pose())
            XCTAssertNotEqual(Pose.of(trick, 0.4), Pose())
        }
    }

    func testBlobHasSomethingToSayForEveryMood() {
        for mood in Mood.allCases.map(Optional.some) + [nil] {
            let talk = BlobTalk.of(mood)
            XCTAssertFalse(talk.taps.isEmpty || talk.idle.isEmpty || talk.tricks.isEmpty)
        }
    }

    func testSimpleReplyReadsWholeWords() {
        XCTAssertEqual(Friend.simpleReply(to: "whatever"), "I'm listening. Tell me a little more?")
        XCTAssertEqual(Friend.simpleReply(to: "I'm not feeling good"), "I'm listening. Tell me a little more?")
        XCTAssertTrue(Friend.simpleReply(to: "so stressed").contains("a lot to carry"))
        XCTAssertTrue(Friend.simpleReply(to: "today was great").contains("leaves wiggle"))
        XCTAssertTrue(Friend.soundsLikeCrisis("I don\u{2019}t want to live"))
    }

    func testTypedSleepCountsOnlyToday() {
        let now = Date()
        let today = now.formatted(.iso8601.year().month().day())
        XCTAssertEqual(SleepSummary.typed("\(today)|4.5", on: now), 4.5)
        XCTAssertNil(SleepSummary.typed("2000-01-01|4.5", on: now))
    }

    func testDeletingEverythingStaysDeleted() {
        let store = JournalStore(url: url)
        store.save(JournalEntry(text: "a", tags: ["peace"]))
        XCTAssertTrue(store.exportText.contains("#peace"))
        store.deleteAll()
        XCTAssertTrue(JournalStore(url: url).entries.isEmpty)
    }
}
