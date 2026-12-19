package io.github.wangdaoo.band8nav

/**
 * Next maneuver. [arrow] uses only basic arrows (U+2190..U+2199) and a few common symbols,
 * because the Smart Band 8 font has limited glyph coverage.
 */
enum class Maneuver(val arrow: String) {
    UNKNOWN(""),
    CONTINUE("↑"),
    TURN_LEFT("←"),
    TURN_RIGHT("→"),
    TURN_LEFT_SLIGHTLY("↖"),
    TURN_RIGHT_SLIGHTLY("↗"),
    TURN_LEFT_SHARPLY("↙"),
    TURN_RIGHT_SHARPLY("↘"),
    UTURN_LEFT("↓"),
    UTURN_RIGHT("↓"),
    KEEP_LEFT("↖"),
    KEEP_RIGHT("↗"),
    MERGE("↑"),
    ROUNDABOUT_LEFT("○←"),
    ROUNDABOUT_RIGHT("○→"),
    ROUNDABOUT_STRAIGHT("○↑"),
    ROUNDABOUT_UTURN("○↓"),
    FINISH("●"),
}
