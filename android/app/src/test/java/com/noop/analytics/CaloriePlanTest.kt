package com.noop.analytics

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Same cases and expected numbers as the Swift `CaloriePlanTests`. */
class CaloriePlanTest {
    private fun plan(
        goal: Double?,
        age: Int = 30,
        activity: CalorieActivity = CalorieActivity.ACTIVE,
    ): CaloriePlan = CaloriePlan.make("male", age, 180.0, 80.0, goal, activity)!!

    @Test
    fun noGoalHoldsAtMaintenance() {
        val p = plan(null)
        assertEquals(1853.632, p.restingKcal, 0.001)
        assertEquals(2873.1296, p.maintenanceKcal, 0.001)
        assertEquals(p.maintenanceKcal, p.targetKcal, 0.0)
        assertNull(p.weeksToGoal)
        assertNull(p.limit)
    }

    @Test
    fun losingTakesTheDeficitAndCountsWeeks() {
        val p = plan(75.0)
        assertEquals(2373.1296, p.targetKcal, 0.001)
        assertEquals(11.0, p.weeksToGoal!!, 0.001)
    }

    @Test
    fun gainingAddsTheSurplus() {
        val p = plan(82.0)
        assertEquals(3123.1296, p.targetKcal, 0.001)
        assertEquals(8.8, p.weeksToGoal!!, 0.001)
    }

    @Test
    fun targetNeverDropsBelowResting() {
        val p = plan(75.0, activity = CalorieActivity.SITTING)
        assertEquals(p.restingKcal, p.targetKcal, 0.001)
        assertEquals(CaloriePlan.Limit.RESTING_FLOOR, p.limit)
        assertTrue(p.weeksToGoal!! > 11)
    }

    @Test
    fun under18AndUnderweightGoalsHoldWeight() {
        val minor = plan(75.0, age = 17)
        assertEquals(CaloriePlan.Limit.UNDER_18, minor.limit)
        assertEquals(minor.maintenanceKcal, minor.targetKcal, 0.0)
        val low = plan(55.0)
        assertEquals(CaloriePlan.Limit.GOAL_UNDERWEIGHT, low.limit)
        assertEquals(low.maintenanceKcal, low.targetKcal, 0.0)
    }

    @Test
    fun missingProfileGivesNoPlan() {
        assertNull(CaloriePlan.make("male", 30, 0.0, 80.0, null, CalorieActivity.ACTIVE))
    }
}
