import Foundation

/// How active a normal day is, as the conventional multiplier over resting energy.
public enum CalorieActivity: String, CaseIterable, Sendable {
    case sitting, light, active, veryActive

    public var multiplier: Double {
        switch self {
        case .sitting:    return 1.2
        case .light:      return 1.375
        case .active:     return 1.55
        case .veryActive: return 1.725
        }
    }
}

/// A daily calorie target worked out from body profile, activity and a goal weight.
///
/// APPROXIMATE: a population formula, not a measurement and not medical advice. It feeds nothing else in
/// the app; strap-measured calories are never replaced by it.
public struct CaloriePlan: Equatable, Sendable {
    /// Why the target is not a plain step below or above maintenance.
    public enum Limit: Equatable, Sendable {
        /// Under 18: the target stays at maintenance.
        case under18
        /// The goal weight is below a healthy BMI, so no deficit is suggested.
        case goalUnderweight
        /// The usual deficit would fall below resting energy, so the target stops there.
        case restingFloor
    }

    public let restingKcal: Double
    public let maintenanceKcal: Double
    public let targetKcal: Double
    /// Weeks to the goal at this target, nil when the plan holds weight.
    public let weeksToGoal: Double?
    public let limit: Limit?

    public static let deficitKcal = 500.0
    public static let surplusKcal = 250.0
    /// Goals closer than this to the current weight count as "stay here".
    public static let holdBandKg = 0.5
    public static let minHealthyBMI = 18.5

    /// nil when the profile cannot support an estimate. Pass a nil `goalWeightKg` to hold weight.
    /// Resting energy is the same revised Harris-Benedict equation `Calories` uses for strap days.
    public static func make(sex: String, age: Int, heightCm: Double, weightKg: Double,
                            goalWeightKg: Double?, activity: CalorieActivity) -> CaloriePlan? {
        guard age > 0, heightCm > 0, weightKg > 0 else { return nil }
        let resting = Calories.restingKcalPerS(Calories.resolveCoeffs(sex), weightKg: weightKg,
                                               heightCm: heightCm, age: Double(age)) * 86_400.0
        guard resting > 0 else { return nil }
        let maintenance = resting * activity.multiplier

        func hold(_ limit: Limit?) -> CaloriePlan {
            CaloriePlan(restingKcal: resting, maintenanceKcal: maintenance, targetKcal: maintenance,
                        weeksToGoal: nil, limit: limit)
        }
        guard let goal = goalWeightKg, goal > 0, abs(goal - weightKg) >= holdBandKg else { return hold(nil) }
        guard age >= 18 else { return hold(.under18) }

        let losing = goal < weightKg
        let heightM = heightCm / 100.0
        if losing && goal / (heightM * heightM) < minHealthyBMI { return hold(.goalUnderweight) }

        let wanted = losing ? maintenance - deficitKcal : maintenance + surplusKcal
        let target = max(wanted, resting)
        let dailyGap = abs(target - maintenance)
        let weeks = abs(goal - weightKg) * AdaptiveExpenditureEngine.kcalPerKg / dailyGap / 7.0
        return CaloriePlan(restingKcal: resting, maintenanceKcal: maintenance, targetKcal: target,
                           weeksToGoal: weeks, limit: target > wanted ? .restingFloor : nil)
    }
}
