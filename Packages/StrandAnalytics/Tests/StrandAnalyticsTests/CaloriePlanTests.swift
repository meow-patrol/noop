import XCTest
@testable import StrandAnalytics

final class CaloriePlanTests: XCTestCase {
    private func plan(age: Int = 30, weight: Double = 80, goal: Double?,
                      activity: CalorieActivity = .active) throws -> CaloriePlan {
        try XCTUnwrap(CaloriePlan.make(sex: "male", age: age, heightCm: 180, weightKg: weight,
                                       goalWeightKg: goal, activity: activity))
    }

    func testNoGoalHoldsAtMaintenance() throws {
        let p = try plan(goal: nil)
        XCTAssertEqual(p.restingKcal, 1853.632, accuracy: 0.001)
        XCTAssertEqual(p.maintenanceKcal, 2873.1296, accuracy: 0.001)
        XCTAssertEqual(p.targetKcal, p.maintenanceKcal)
        XCTAssertNil(p.weeksToGoal)
        XCTAssertNil(p.limit)
    }

    func testLosingTakesTheDeficitAndCountsWeeks() throws {
        let p = try plan(goal: 75)
        XCTAssertEqual(p.targetKcal, 2373.1296, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(p.weeksToGoal), 11, accuracy: 0.001)
    }

    func testGainingAddsTheSurplus() throws {
        let p = try plan(goal: 82)
        XCTAssertEqual(p.targetKcal, 3123.1296, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(p.weeksToGoal), 8.8, accuracy: 0.001)
    }

    func testTargetNeverDropsBelowResting() throws {
        let p = try plan(goal: 75, activity: .sitting)
        XCTAssertEqual(p.targetKcal, p.restingKcal, accuracy: 0.001)
        XCTAssertEqual(p.limit, .restingFloor)
        XCTAssertGreaterThan(try XCTUnwrap(p.weeksToGoal), 11)
    }

    func testUnder18AndUnderweightGoalsHoldWeight() throws {
        let minor = try plan(age: 17, goal: 75)
        XCTAssertEqual(minor.limit, .under18)
        XCTAssertEqual(minor.targetKcal, minor.maintenanceKcal)
        let low = try plan(goal: 55)
        XCTAssertEqual(low.limit, .goalUnderweight)
        XCTAssertEqual(low.targetKcal, low.maintenanceKcal)
    }

    func testMissingProfileGivesNoPlan() {
        XCTAssertNil(CaloriePlan.make(sex: "male", age: 30, heightCm: 0, weightKg: 80,
                                      goalWeightKg: nil, activity: .active))
    }
}
