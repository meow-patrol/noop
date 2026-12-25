import Foundation

/// How active a normal day is, as the conventional multiplier over resting energy.
public enum CalorieActivity: String, CaseIterable, Sendable {
    case sitting, light, active, veryActive, athlete

    public var multiplier: Double {
        switch self {
        case .sitting:    return 1.2
        case .light:      return 1.375
        case .active:     return 1.55
        case .veryActive: return 1.725
        case .athlete:    return 1.9
        }
    }
}

/// How quickly to move towards the goal weight, as a share of maintenance calories.
public enum CaloriePace: String, CaseIterable, Sendable {
    case gentle, steady, fast

    public var lossShare: Double {
        switch self {
        case .gentle: return 0.1
        case .steady: return 0.2
        case .fast:   return 0.25
        }
    }

    public var gainShare: Double {
        switch self {
        case .gentle: return 0.05
        case .steady: return 0.1
        case .fast:   return 0.15
        }
    }
}

/// Protein, carbs and fat for a day, in whole grams.
public struct MacroTargets: Equatable, Sendable {
    public let protein: Int
    public let carbs: Int
    public let fat: Int
}

/// A way of eating. Protein is set from body weight first; then either fat is a share of calories or carbs
/// are capped, and the calories left over go to the remaining macro.
public enum EatingStyle: String, CaseIterable, Sendable {
    case balanced, highProtein, highCarb, lowCarb, keto, lowProtein

    /// Grams per kg of body weight. Kotlin twin: `EatingStyle.proteinPerKg`.
    private func proteinPerKg(gaining: Bool) -> Double {
        switch self {
        case .balanced:    return gaining ? 1.8 : 1.6
        case .highProtein: return 2.2
        case .highCarb:    return 1.6
        case .lowCarb:     return 2.0
        case .keto:        return 1.8
        case .lowProtein:  return 0.8
        }
    }

    /// The day's grams for a calorie target. Kotlin twin: `EatingStyle.macros`.
    public func macros(kcal: Double, weightKg: Double, gaining: Bool) -> MacroTargets {
        let protein = (proteinPerKg(gaining: gaining) * weightKg).rounded()
        let left = max(0, kcal - protein * 4)
        let carbKcal: Double
        switch self {
        case .lowCarb:                 carbKcal = min(left, kcal * 0.2)
        case .keto:                    carbKcal = min(left, 30 * 4)
        case .highProtein:             carbKcal = left - min(left, kcal * 0.25)
        case .highCarb:                carbKcal = left - min(left, kcal * 0.2)
        case .balanced, .lowProtein:   carbKcal = left - min(left, kcal * 0.3)
        }
        return MacroTargets(protein: Int(protein), carbs: Int((carbKcal / 4).rounded()),
                            fat: Int(((left - carbKcal) / 9).rounded()))
    }
}

/// Daily calorie and macro targets worked out from body profile, activity and a goal weight.
///
/// APPROXIMATE: a population formula (Mifflin-St Jeor plus an activity factor), not a measurement and not
/// medical advice. It feeds nothing else in the app; strap-measured calories are never replaced by it.
public struct CaloriePlan: Equatable, Sendable {
    /// Why the target is not the plain step below or above maintenance.
    public enum Limit: Equatable, Sendable {
        /// Under 18: the target stays at maintenance.
        case under18
        /// The goal weight is below a healthy BMI, so no deficit is suggested.
        case goalUnderweight
        /// The chosen pace would fall below the least this plan suggests eating, so the target stops there.
        case minimumIntake
    }

    public let restingKcal: Double
    /// Whole calories that hold the current weight.
    public let maintenanceKcal: Int
    /// The day's target, to the nearest 5 kcal.
    public let targetKcal: Int
    public let macros: MacroTargets
    /// Expected change per week in kg, negative when losing. Zero when the plan holds weight.
    public let weeklyChangeKg: Double
    /// Weeks to the goal at this target, nil when the plan holds weight.
    public let weeksToGoal: Double?
    public let limit: Limit?

    /// Goals closer than this to the current weight count as "stay here".
    public static let holdBandKg = 0.5
    public static let minHealthyBMI = 18.5

    /// Mifflin-St Jeor resting energy, kcal per day. A sex other than male or female takes the midpoint.
    /// Kotlin twin: `CaloriePlan.restingKcal`.
    static func restingKcal(sex: String, age: Int, heightCm: Double, weightKg: Double) -> Double {
        let base = 10 * weightKg + 6.25 * heightCm - 5 * Double(age)
        switch sex.lowercased() {
        case "male":   return base + 5
        case "female": return base - 161
        default:       return base - 78
        }
    }

    /// The least this plan suggests eating. Kotlin twin: `CaloriePlan.minimumKcal`.
    private static func minimumKcal(sex: String) -> Double {
        switch sex.lowercased() {
        case "male":   return 1500
        case "female": return 1200
        default:       return 1350
        }
    }

    /// nil when the profile cannot support an estimate. Pass a nil `goalWeightKg` to hold weight.
    /// Kotlin twin: `CaloriePlan.make`.
    public static func make(sex: String, age: Int, heightCm: Double, weightKg: Double, goalWeightKg: Double?,
                            activity: CalorieActivity, pace: CaloriePace, style: EatingStyle) -> CaloriePlan? {
        guard age > 0, heightCm > 0, weightKg > 0 else { return nil }
        let resting = restingKcal(sex: sex, age: age, heightCm: heightCm, weightKg: weightKg)
        guard resting > 0 else { return nil }
        let maintenance = (resting * activity.multiplier).rounded()

        /// Rounds the target and works out macros and pace from it. Kotlin twin: `CaloriePlan.plan`.
        func plan(kcal: Double, goal: Double?, limit: Limit?) -> CaloriePlan {
            let target = (kcal / 5).rounded() * 5
            let weekly = goal == nil ? 0 : (target - maintenance) * 7 / AdaptiveExpenditureEngine.kcalPerKg
            let weeks = goal.flatMap { weekly == 0 ? nil : abs(($0 - weightKg) / weekly) }
            return CaloriePlan(restingKcal: resting, maintenanceKcal: Int(maintenance), targetKcal: Int(target),
                               macros: style.macros(kcal: kcal, weightKg: weightKg,
                                                    gaining: goal.map { $0 > weightKg } ?? false),
                               weeklyChangeKg: weekly, weeksToGoal: weeks, limit: limit)
        }

        guard let goal = goalWeightKg, goal > 0, abs(goal - weightKg) >= holdBandKg else {
            return plan(kcal: maintenance, goal: nil, limit: nil)
        }
        guard age >= 18 else { return plan(kcal: maintenance, goal: nil, limit: .under18) }
        if goal > weightKg {
            return plan(kcal: (maintenance * (1 + pace.gainShare)).rounded(), goal: goal, limit: nil)
        }
        let heightM = heightCm / 100
        guard goal / (heightM * heightM) >= minHealthyBMI else {
            return plan(kcal: maintenance, goal: nil, limit: .goalUnderweight)
        }
        // The floor is capped at maintenance so that losing weight never suggests eating more than it.
        let floor = min(maintenance, max(resting, minimumKcal(sex: sex)))
        let wanted = maintenance * (1 - pace.lossShare)
        return plan(kcal: max(wanted, floor).rounded(), goal: goal, limit: wanted < floor ? .minimumIntake : nil)
    }
}
