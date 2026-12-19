package io.github.wangdaoo.band8nav

import org.junit.Assert.assertEquals
import org.junit.Test

class AlertPlannerTest {
    private fun run(planner: AlertPlanner, vararg updates: Pair<String, Int?>): List<Boolean> =
        updates.map { (k, m) -> planner.onUpdate(k, m) }

    @Test
    fun alertsOnNewStepAndThresholds() {
        val p = AlertPlanner(listOf(500, 200, 50), alertOnNewStep = true)
        val out = run(
            p,
            "A" to 800, "A" to 700, "A" to 499, "A" to 450, "A" to 199, "A" to 120, "A" to 49, "A" to 10,
        )
        assertEquals(listOf(true, false, true, false, true, false, true, false), out)
    }

    @Test
    fun skipsThresholdsAlreadyPassedWhenStepStarts() {
        val p = AlertPlanner(listOf(500, 200, 50), alertOnNewStep = false)
        // step starts at 180 m: alert once (inside a threshold), then only at 50 m
        val out = run(p, "B" to 180, "B" to 150, "B" to 40, "B" to 5)
        assertEquals(listOf(true, false, true, false), out)
    }

    @Test
    fun noNewStepAlertWhenDisabledAndFar() {
        val p = AlertPlanner(listOf(200), alertOnNewStep = false)
        assertEquals(listOf(false, false, true), run(p, "C" to 900, "C" to 400, "C" to 190))
    }

    @Test
    fun sameTextButDistanceJumpsIsANewStep() {
        val p = AlertPlanner(listOf(500, 200, 50), alertOnNewStep = true)
        val out = run(p, "D" to 300, "D" to 40, "D" to 900)
        assertEquals(listOf(true, true, true), out)
    }

    @Test
    fun noDistanceAlertsOncePerStep() {
        val p = AlertPlanner(listOf(200), alertOnNewStep = true)
        assertEquals(listOf(true, false, false, true), run(p, "E" to null, "E" to null, "E" to null, "F" to null))
    }

    @Test
    fun resetStartsOver() {
        val p = AlertPlanner(listOf(200), alertOnNewStep = true)
        run(p, "G" to 100)
        p.reset()
        assertEquals(true, p.onUpdate("G", 100))
    }
}
