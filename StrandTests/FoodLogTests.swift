import XCTest
@testable import Strand

final class FoodLogTests: XCTestCase {
    func testTypedNumbers() {
        XCTAssertEqual(FoodLog.number(" 72,5 "), 72.5)
        XCTAssertEqual(FoodLog.number("72.5"), 72.5)
        XCTAssertNil(FoodLog.number("abc"))
        XCTAssertNil(FoodLog.number("-5"))
        XCTAssertEqual(FoodLog.kcal("350"), 350)
        XCTAssertNil(FoodLog.kcal("0"))
        XCTAssertNil(FoodLog.kcal("99999"))
    }

    func testEntriesRoundTripPerDay() throws {
        let suite = "FoodLogTests"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let entries = [FoodEntry(name: "Eggs", kcal: 180), FoodEntry(name: "", kcal: 320)]
        FoodLog.save(entries, day: "2026-12-24", defaults: defaults)
        XCTAssertEqual(FoodLog.entries(day: "2026-12-24", defaults: defaults).map(\.kcal), [180, 320])
        XCTAssertEqual(FoodLog.total(entries), 500)
        XCTAssertTrue(FoodLog.entries(day: "2026-12-25", defaults: defaults).isEmpty)
    }
}
