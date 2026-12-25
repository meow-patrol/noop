package com.noop.analytics

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/** How active a normal day is, as the conventional multiplier over resting energy. */
enum class CalorieActivity {
    SITTING, LIGHT, ACTIVE, VERY_ACTIVE, ATHLETE;

    val multiplier: Double
        get() = when (this) {
            SITTING -> 1.2
            LIGHT -> 1.375
            ACTIVE -> 1.55
            VERY_ACTIVE -> 1.725
            ATHLETE -> 1.9
        }
}

/** How quickly to move towards the goal weight, as a share of maintenance calories. */
enum class CaloriePace {
    GENTLE, STEADY, FAST;

    val lossShare: Double
        get() = when (this) {
            GENTLE -> 0.1
            STEADY -> 0.2
            FAST -> 0.25
        }

    val gainShare: Double
        get() = when (this) {
            GENTLE -> 0.05
            STEADY -> 0.1
            FAST -> 0.15
        }
}

/** Protein, carbs and fat for a day, in whole grams. */
data class MacroTargets(val protein: Int, val carbs: Int, val fat: Int)

/**
 * A way of eating. Protein is set from body weight first; then either fat is a share of calories or carbs
 * are capped, and the calories left over go to the remaining macro.
 */
enum class EatingStyle {
    BALANCED, HIGH_PROTEIN, HIGH_CARB, LOW_CARB, KETO, LOW_PROTEIN;

    private fun proteinPerKg(gaining: Boolean): Double = when (this) {
        BALANCED -> if (gaining) 1.8 else 1.6
        HIGH_PROTEIN -> 2.2
        HIGH_CARB -> 1.6
        LOW_CARB -> 2.0
        KETO -> 1.8
        LOW_PROTEIN -> 0.8
    }

    fun macros(kcal: Double, weightKg: Double, gaining: Boolean): MacroTargets {
        val protein = (proteinPerKg(gaining) * weightKg).roundToInt()
        val left = max(0.0, kcal - protein * 4)
        val carbKcal = when (this) {
            LOW_CARB -> min(left, kcal * 0.2)
            KETO -> min(left, 30.0 * 4)
            HIGH_PROTEIN -> left - min(left, kcal * 0.25)
            HIGH_CARB -> left - min(left, kcal * 0.2)
            BALANCED, LOW_PROTEIN -> left - min(left, kcal * 0.3)
        }
        return MacroTargets(protein, (carbKcal / 4).roundToInt(), ((left - carbKcal) / 9).roundToInt())
    }
}

/**
 * Daily calorie and macro targets worked out from body profile, activity and a goal weight.
 *
 * APPROXIMATE: a population formula (Mifflin-St Jeor plus an activity factor), not a measurement and not
 * medical advice. It feeds nothing else in the app; strap-measured calories are never replaced by it.
 * Twin of Swift `CaloriePlan`.
 */
data class CaloriePlan(
    val restingKcal: Double,
    /** Whole calories that hold the current weight. */
    val maintenanceKcal: Int,
    /** The day's target, to the nearest 5 kcal. */
    val targetKcal: Int,
    val macros: MacroTargets,
    /** Expected change per week in kg, negative when losing. Zero when the plan holds weight. */
    val weeklyChangeKg: Double,
    /** Weeks to the goal at this target, null when the plan holds weight. */
    val weeksToGoal: Double?,
    val limit: Limit?,
) {
    /**
     * Why the target is not the plain step below or above maintenance: under 18 (stays at maintenance), a
     * goal below a healthy BMI (no deficit suggested), or a pace that would fall below the minimum intake.
     */
    enum class Limit { UNDER_18, GOAL_UNDERWEIGHT, MINIMUM_INTAKE }

    companion object {
        /** Goals closer than this to the current weight count as "stay here". */
        const val HOLD_BAND_KG = 0.5
        const val MIN_HEALTHY_BMI = 18.5

        /** Mifflin-St Jeor resting energy, kcal per day. A sex other than male or female takes the midpoint. */
        internal fun restingKcal(sex: String, age: Int, heightCm: Double, weightKg: Double): Double {
            val base = 10 * weightKg + 6.25 * heightCm - 5.0 * age
            return when (sex.lowercase()) {
                "male" -> base + 5
                "female" -> base - 161
                else -> base - 78
            }
        }

        private fun minimumKcal(sex: String): Double = when (sex.lowercase()) {
            "male" -> 1500.0
            "female" -> 1200.0
            else -> 1350.0
        }

        /** null when the profile cannot support an estimate. Pass a null [goalWeightKg] to hold weight. */
        fun make(
            sex: String,
            age: Int,
            heightCm: Double,
            weightKg: Double,
            goalWeightKg: Double?,
            activity: CalorieActivity,
            pace: CaloriePace,
            style: EatingStyle,
        ): CaloriePlan? {
            if (age <= 0 || heightCm <= 0 || weightKg <= 0) return null
            val resting = restingKcal(sex, age, heightCm, weightKg)
            if (resting <= 0) return null
            val maintenance = (resting * activity.multiplier).roundToInt()

            fun plan(kcal: Double, goal: Double?, limit: Limit?): CaloriePlan {
                val target = (kcal / 5).roundToInt() * 5
                val weekly =
                    if (goal == null) 0.0 else (target - maintenance) * 7 / AdaptiveExpenditureEngine.KCAL_PER_KG
                val weeks = if (goal == null || weekly == 0.0) null else abs((goal - weightKg) / weekly)
                val macros = style.macros(kcal, weightKg, gaining = goal != null && goal > weightKg)
                return CaloriePlan(resting, maintenance, target, macros, weekly, weeks, limit)
            }

            val hold = maintenance.toDouble()
            if (goalWeightKg == null || goalWeightKg <= 0 || abs(goalWeightKg - weightKg) < HOLD_BAND_KG) {
                return plan(hold, null, null)
            }
            if (age < 18) return plan(hold, null, Limit.UNDER_18)
            if (goalWeightKg > weightKg) {
                return plan((maintenance * (1 + pace.gainShare)).roundToInt().toDouble(), goalWeightKg, null)
            }
            val heightM = heightCm / 100
            if (goalWeightKg / (heightM * heightM) < MIN_HEALTHY_BMI) return plan(hold, null, Limit.GOAL_UNDERWEIGHT)

            // The floor is capped at maintenance so that losing weight never suggests eating more than it.
            val floor = min(hold, max(resting, minimumKcal(sex)))
            val wanted = maintenance * (1 - pace.lossShare)
            return plan(
                max(wanted, floor).roundToInt().toDouble(), goalWeightKg,
                if (wanted < floor) Limit.MINIMUM_INTAKE else null,
            )
        }
    }
}
