package com.noop.analytics

import kotlin.math.abs
import kotlin.math.max

/** How active a normal day is, as the conventional multiplier over resting energy. */
enum class CalorieActivity(val multiplier: Double) {
    SITTING(1.2), LIGHT(1.375), ACTIVE(1.55), VERY_ACTIVE(1.725)
}

/**
 * A daily calorie target worked out from body profile, activity and a goal weight.
 *
 * APPROXIMATE: a population formula, not a measurement and not medical advice. It feeds nothing else in
 * the app; strap-measured calories are never replaced by it. Twin of Swift `CaloriePlan`.
 */
data class CaloriePlan(
    val restingKcal: Double,
    val maintenanceKcal: Double,
    val targetKcal: Double,
    /** Weeks to the goal at this target, null when the plan holds weight. */
    val weeksToGoal: Double?,
    val limit: Limit?,
) {
    /**
     * Why the target is not a plain step below or above maintenance: under 18 (stays at maintenance), a
     * goal below a healthy BMI (no deficit suggested), or a deficit that would fall below resting energy.
     */
    enum class Limit { UNDER_18, GOAL_UNDERWEIGHT, RESTING_FLOOR }

    companion object {
        const val DEFICIT_KCAL = 500.0
        const val SURPLUS_KCAL = 250.0

        /** Goals closer than this to the current weight count as "stay here". */
        const val HOLD_BAND_KG = 0.5
        const val MIN_HEALTHY_BMI = 18.5

        /**
         * null when the profile cannot support an estimate. Pass a null [goalWeightKg] to hold weight.
         * Resting energy is the same revised Harris-Benedict equation [Calories] uses for strap days.
         */
        fun make(
            sex: String,
            age: Int,
            heightCm: Double,
            weightKg: Double,
            goalWeightKg: Double?,
            activity: CalorieActivity,
        ): CaloriePlan? {
            if (age <= 0 || heightCm <= 0 || weightKg <= 0) return null
            val resting = Calories.restingKcalPerS(
                Calories.resolveCoeffs(sex), weightKg = weightKg, heightCm = heightCm, age = age.toDouble(),
            ) * 86_400.0
            if (resting <= 0) return null
            val maintenance = resting * activity.multiplier

            if (goalWeightKg == null || goalWeightKg <= 0 || abs(goalWeightKg - weightKg) < HOLD_BAND_KG) {
                return CaloriePlan(resting, maintenance, maintenance, null, null)
            }
            if (age < 18) return CaloriePlan(resting, maintenance, maintenance, null, Limit.UNDER_18)

            val losing = goalWeightKg < weightKg
            val heightM = heightCm / 100.0
            if (losing && goalWeightKg / (heightM * heightM) < MIN_HEALTHY_BMI) {
                return CaloriePlan(resting, maintenance, maintenance, null, Limit.GOAL_UNDERWEIGHT)
            }

            val wanted = if (losing) maintenance - DEFICIT_KCAL else maintenance + SURPLUS_KCAL
            val target = max(wanted, resting)
            val dailyGap = abs(target - maintenance)
            val weeks = abs(goalWeightKg - weightKg) * AdaptiveExpenditureEngine.KCAL_PER_KG / dailyGap / 7.0
            return CaloriePlan(
                resting, maintenance, target, weeks, if (target > wanted) Limit.RESTING_FLOOR else null,
            )
        }
    }
}
