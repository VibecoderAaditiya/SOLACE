import XCTest
@testable import SOLACE

final class SOLACETests: XCTestCase {
    private let url = FileManager.default.temporaryDirectory.appending(path: "journal-test.json")

    override func setUp() { try? FileManager.default.removeItem(at: url) }

    func testEntriesSurviveReload() {
        JournalStore(url: url).save(JournalEntry(text: "hello"))
        XCTAssertEqual(JournalStore(url: url).entries.map(\.text), ["hello"])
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
}
