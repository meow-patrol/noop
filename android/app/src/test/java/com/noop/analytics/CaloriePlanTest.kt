package com.noop.analytics

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Same cases and expected numbers as the Swift `CaloriePlanTests`. */
class CaloriePlanTest {
    private fun plan(
        goal: Double?,
        sex: String = "male",
        age: Int = 30,
        height: Double = 180.0,
        weight: Double = 80.0,
        activity: CalorieActivity = CalorieActivity.ACTIVE,
        pace: CaloriePace = CaloriePace.STEADY,
        style: EatingStyle = EatingStyle.BALANCED,
    ): CaloriePlan = CaloriePlan.make(sex, age, height, weight, goal, activity, pace, style)!!

    private fun numbers(p: CaloriePlan) =
        listOf(p.maintenanceKcal, p.targetKcal, p.macros.protein, p.macros.carbs, p.macros.fat)

    /** Expected values printed by the original calculator. Order: maintenance, target, protein, carbs, fat. */
    @Test
    fun matchesTheReferenceCalculator() {
        assertEquals(listOf(2759, 2760, 128, 355, 92), numbers(plan(null)))
        assertEquals(listOf(2759, 2485, 128, 307, 83), numbers(plan(75.0, pace = CaloriePace.GENTLE)))
        assertEquals(listOf(2759, 2205, 176, 238, 61), numbers(plan(75.0, style = EatingStyle.HIGH_PROTEIN)))
        assertEquals(
            listOf(2759, 2070, 160, 103, 113),
            numbers(plan(75.0, pace = CaloriePace.FAST, style = EatingStyle.LOW_CARB)),
        )
        assertEquals(listOf(2759, 3035, 144, 387, 101), numbers(plan(85.0)))
        assertEquals(
            listOf(2759, 3175, 128, 507, 71),
            numbers(plan(85.0, pace = CaloriePace.FAST, style = EatingStyle.HIGH_CARB)),
        )
        fun woman(goal: Double?, activity: CalorieActivity, pace: CaloriePace, style: EatingStyle) =
            numbers(plan(goal, "female", 45, 165.0, 68.5, activity, pace, style))
        assertEquals(
            listOf(1829, 1465, 123, 30, 95),
            woman(60.0, CalorieActivity.LIGHT, CaloriePace.STEADY, EatingStyle.KETO),
        )
        assertEquals(
            listOf(1829, 1920, 55, 281, 64),
            woman(72.0, CalorieActivity.LIGHT, CaloriePace.GENTLE, EatingStyle.LOW_PROTEIN),
        )
        assertEquals(
            listOf(2527, 2525, 110, 395, 56),
            woman(null, CalorieActivity.ATHLETE, CaloriePace.STEADY, EatingStyle.HIGH_CARB),
        )
    }

    @Test
    fun weeklyChangeAndWeeksToGoal() {
        val p = plan(75.0, style = EatingStyle.HIGH_PROTEIN)
        assertEquals(-0.503636, p.weeklyChangeKg, 0.00001)
        assertEquals(9.927798, p.weeksToGoal!!, 0.00001)
        val hold = plan(80.2)
        assertEquals(0.0, hold.weeklyChangeKg, 0.0)
        assertNull(hold.weeksToGoal)
    }

    @Test
    fun targetStopsAtTheMinimumIntake() {
        val p = plan(75.0, activity = CalorieActivity.SITTING, pace = CaloriePace.FAST)
        assertEquals(listOf(2136, 1780, 128, 184, 59), numbers(p))
        assertEquals(CaloriePlan.Limit.MINIMUM_INTAKE, p.limit)
        val small = plan(45.0, "female", 80, 150.0, 50.0, CalorieActivity.SITTING)
        assertEquals(1052, small.maintenanceKcal)
        assertTrue(small.targetKcal <= 1052)
    }

    @Test
    fun under18AndUnderweightGoalsHoldWeight() {
        val minor = plan(75.0, age = 17)
        assertEquals(CaloriePlan.Limit.UNDER_18, minor.limit)
        assertEquals(0.0, minor.weeklyChangeKg, 0.0)
        val low = plan(55.0)
        assertEquals(CaloriePlan.Limit.GOAL_UNDERWEIGHT, low.limit)
        assertEquals(2760, low.targetKcal)
    }

    @Test
    fun missingProfileGivesNoPlan() {
        assertNull(
            CaloriePlan.make(
                "male", 30, 0.0, 80.0, null, CalorieActivity.ACTIVE, CaloriePace.STEADY, EatingStyle.BALANCED,
            ),
        )
    }
}
