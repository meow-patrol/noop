import XCTest
@testable import StrandAnalytics

final class CaloriePlanTests: XCTestCase {
    private func plan(sex: String = "male", age: Int = 30, height: Double = 180, weight: Double = 80,
                      goal: Double?, activity: CalorieActivity = .active, pace: CaloriePace = .steady,
                      style: EatingStyle = .balanced) throws -> CaloriePlan {
        try XCTUnwrap(CaloriePlan.make(sex: sex, age: age, heightCm: height, weightKg: weight, goalWeightKg: goal,
                                       activity: activity, pace: pace, style: style))
    }

    private func numbers(_ p: CaloriePlan) -> [Int] {
        [p.maintenanceKcal, p.targetKcal, p.macros.protein, p.macros.carbs, p.macros.fat]
    }

    /// Expected values printed by the original calculator this plan reproduces.
    /// Order: maintenance, target, protein, carbs, fat.
    func testMatchesTheReferenceCalculator() throws {
        XCTAssertEqual(numbers(try plan(goal: nil)), [2759, 2760, 128, 355, 92])
        XCTAssertEqual(numbers(try plan(goal: 75, pace: .gentle)), [2759, 2485, 128, 307, 83])
        XCTAssertEqual(numbers(try plan(goal: 75, style: .highProtein)), [2759, 2205, 176, 238, 61])
        XCTAssertEqual(numbers(try plan(goal: 75, pace: .fast, style: .lowCarb)), [2759, 2070, 160, 103, 113])
        XCTAssertEqual(numbers(try plan(goal: 85)), [2759, 3035, 144, 387, 101])
        XCTAssertEqual(numbers(try plan(goal: 85, pace: .fast, style: .highCarb)), [2759, 3175, 128, 507, 71])
        func woman(_ goal: Double?, _ activity: CalorieActivity, _ pace: CaloriePace,
                   _ style: EatingStyle) throws -> [Int] {
            numbers(try plan(sex: "female", age: 45, height: 165, weight: 68.5, goal: goal,
                             activity: activity, pace: pace, style: style))
        }
        XCTAssertEqual(try woman(60, .light, .steady, .keto), [1829, 1465, 123, 30, 95])
        XCTAssertEqual(try woman(72, .light, .gentle, .lowProtein), [1829, 1920, 55, 281, 64])
        XCTAssertEqual(try woman(nil, .athlete, .steady, .highCarb), [2527, 2525, 110, 395, 56])
    }

    func testWeeklyChangeAndWeeksToGoal() throws {
        let p = try plan(goal: 75, style: .highProtein)
        XCTAssertEqual(p.weeklyChangeKg, -0.503636, accuracy: 0.00001)
        XCTAssertEqual(try XCTUnwrap(p.weeksToGoal), 9.927798, accuracy: 0.00001)
        let hold = try plan(goal: 80.2)
        XCTAssertEqual(hold.weeklyChangeKg, 0)
        XCTAssertNil(hold.weeksToGoal)
    }

    func testTargetStopsAtTheMinimumIntake() throws {
        let p = try plan(goal: 75, activity: .sitting, pace: .fast)
        XCTAssertEqual(numbers(p), [2136, 1780, 128, 184, 59])
        XCTAssertEqual(p.limit, .minimumIntake)
        // A minimum above maintenance never turns a loss goal into a surplus.
        let small = try plan(sex: "female", age: 80, height: 150, weight: 50, goal: 45, activity: .sitting)
        XCTAssertEqual(small.maintenanceKcal, 1052)
        XCTAssertLessThanOrEqual(small.targetKcal, 1052)
    }

    func testUnder18AndUnderweightGoalsHoldWeight() throws {
        let minor = try plan(age: 17, goal: 75)
        XCTAssertEqual(minor.limit, .under18)
        XCTAssertEqual(minor.weeklyChangeKg, 0)
        let low = try plan(goal: 55)
        XCTAssertEqual(low.limit, .goalUnderweight)
        XCTAssertEqual(low.targetKcal, 2760)
    }

    func testMissingProfileGivesNoPlan() {
        XCTAssertNil(CaloriePlan.make(sex: "male", age: 30, heightCm: 0, weightKg: 80, goalWeightKg: nil,
                                      activity: .active, pace: .steady, style: .balanced))
    }
}
