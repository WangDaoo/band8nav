package io.github.wangdaoo.band8nav

/**
 * Decides when to send a notification to the band. Every notification makes the band vibrate,
 * so we only send when a new step starts and when the distance crosses one of the thresholds.
 */
class AlertPlanner(
    var thresholds: List<Int> = listOf(500, 200, 50),
    var alertOnNewStep: Boolean = true,
) {
    private var stepKey: String? = null
    private var lastMeters: Int? = null
    private val fired = mutableSetOf<Int>()
    private var firedNow = false

    fun reset() {
        stepKey = null
        lastMeters = null
        fired.clear()
        firedNow = false
    }

    /** @return true when this update should be sent to the band. */
    fun onUpdate(key: String, meters: Int?): Boolean {
        val previous = lastMeters
        val isNewStep = key != stepKey ||
            // same wording but the distance jumped up: it is the next step on a road with the same name
            (meters != null && previous != null && meters - previous > 300)
        lastMeters = meters

        if (isNewStep) {
            stepKey = key
            fired.clear()
            firedNow = false
            if (meters == null) {
                firedNow = true
                return true
            }
            val inside = thresholds.filter { meters <= it }
            fired += inside
            return alertOnNewStep || inside.isNotEmpty()
        }

        if (meters == null) {
            // "Now" / no distance: send once per step
            if (firedNow) return false
            firedNow = true
            return true
        }
        val crossed = thresholds.filter { meters <= it && it !in fired }
        if (crossed.isEmpty()) return false
        fired += thresholds.filter { meters <= it }
        return true
    }
}
