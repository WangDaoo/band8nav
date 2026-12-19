package io.github.wangdaoo.band8nav

/** One parsed state of the navigation notification. */
data class NavInfo(
    /** Distance as shown by the navigation app, e.g. "200 m" or "1,2 km". */
    val distanceText: String?,
    /** [distanceText] in meters, if it could be parsed. */
    val meters: Int?,
    /** Street / instruction line, e.g. "Nguyễn Trãi" or "Turn left onto High St". */
    val instruction: String,
    /** Remaining time · distance · arrival line, if present. */
    val eta: String?,
    val maneuver: Maneuver,
) {
    /** Identifies the step (the next maneuver); changes when the app moves on to the next one. */
    val stepKey: String get() = "$maneuver|$instruction"
}
