package io.github.wangdaoo.band8nav

import java.text.Normalizer
import java.util.Locale
import kotlin.math.roundToInt

/** Parses the text of a Google Maps turn-by-turn notification. Pure Kotlin, unit tested. */
object NavParser {
    private val DISTANCE = Regex("""(\d+(?:[.,]\d+)?)\s*(km|mi|ft|yd|m)(?![\p{L}])""", RegexOption.IGNORE_CASE)

    fun clean(s: CharSequence?): String =
        s?.toString()
            ?.replace('\u00A0', ' ')
            ?.replace('\u202F', ' ')
            ?.replace(Regex("\\s+"), " ")
            ?.trim()
            ?: ""

    /** "200 m" -> 200, "1,2 km" -> 1200, "0.3 mi" -> 483. Null when there is no distance. */
    fun parseMeters(s: String): Int? {
        val m = DISTANCE.find(s) ?: return null
        val value = m.groupValues[1].replace(',', '.').toDoubleOrNull() ?: return null
        val factor = when (m.groupValues[2].lowercase(Locale.ROOT)) {
            "km" -> 1000.0
            "mi" -> 1609.344
            "ft" -> 0.3048
            "yd" -> 0.9144
            else -> 1.0
        }
        return (value * factor).roundToInt()
    }

    /** A short line that is (almost) only a distance, like "200 m" or "In 200 m". */
    fun looksLikeDistance(s: String): Boolean = s.isNotEmpty() && s.length <= 16 && DISTANCE.containsMatchIn(s)

    /**
     * Google Maps puts the distance in the title, the street/instruction in the text and
     * "13 min · 4.6 km · 11:55 ETA" in the sub text. Newer "Live Updates" layouts may swap
     * title and text, so both orders are accepted.
     */
    fun parse(
        title: CharSequence?,
        text: CharSequence?,
        subText: CharSequence?,
        iconManeuver: Maneuver = Maneuver.UNKNOWN,
    ): NavInfo? {
        val t = clean(title)
        val x = clean(text)
        val s = clean(subText)

        val distanceText: String?
        val instruction: String
        when {
            looksLikeDistance(t) -> { distanceText = t; instruction = x }
            looksLikeDistance(x) -> { distanceText = x; instruction = t }
            else -> {
                distanceText = DISTANCE.find(t)?.value ?: DISTANCE.find(x)?.value
                instruction = listOf(t, x).filter { it.isNotEmpty() }.joinToString(" · ")
            }
        }
        if (instruction.isEmpty() && distanceText == null) return null

        val eta = s.split('·').map { it.trim() }.filter { it.isNotEmpty() }
            .takeIf { it.isNotEmpty() }?.joinToString(" · ")
        val maneuver = if (iconManeuver != Maneuver.UNKNOWN) iconManeuver else maneuverFromText("$t $x")
        return NavInfo(distanceText, distanceText?.let(::parseMeters), instruction, eta, maneuver)
    }

    private val TEXT_RULES: List<Pair<Maneuver, List<String>>> = listOf(
        Maneuver.FINISH to listOf("đến nơi", "điểm đến", "đã đến", "arrive", "destination"),
        Maneuver.ROUNDABOUT_STRAIGHT to listOf("vòng xuyến", "bùng binh", "roundabout", "rotary", "traffic circle"),
        Maneuver.UTURN_LEFT to listOf("quay đầu", "u-turn", "u turn", "uturn", "make a u"),
        Maneuver.KEEP_LEFT to listOf("giữ bên trái", "đi bên trái", "giữ làn trái", "keep left", "stay left"),
        Maneuver.KEEP_RIGHT to listOf("giữ bên phải", "đi bên phải", "giữ làn phải", "keep right", "stay right"),
        Maneuver.TURN_LEFT_SLIGHTLY to listOf("chếch sang trái", "chếch trái", "rẽ nhẹ sang trái", "rẽ nhẹ trái", "slight left", "bear left"),
        Maneuver.TURN_RIGHT_SLIGHTLY to listOf("chếch sang phải", "chếch phải", "rẽ nhẹ sang phải", "rẽ nhẹ phải", "slight right", "bear right"),
        Maneuver.TURN_LEFT_SHARPLY to listOf("rẽ gắt sang trái", "rẽ gắt trái", "ngoặt trái", "sharp left"),
        Maneuver.TURN_RIGHT_SHARPLY to listOf("rẽ gắt sang phải", "rẽ gắt phải", "ngoặt phải", "sharp right"),
        Maneuver.TURN_LEFT to listOf("rẽ trái", "rẽ sang trái", "quẹo trái", "turn left", "left onto", "left on "),
        Maneuver.TURN_RIGHT to listOf("rẽ phải", "rẽ sang phải", "quẹo phải", "turn right", "right onto", "right on "),
        Maneuver.MERGE to listOf("nhập vào", "nhập làn", "merge"),
        Maneuver.CONTINUE to listOf("đi thẳng", "tiếp tục", "continue", "straight", "head "),
    )

    /** Best-effort maneuver from the words of the instruction (Vietnamese and English). */
    fun maneuverFromText(text: String): Maneuver {
        val s = Normalizer.normalize(text, Normalizer.Form.NFC).lowercase(Locale.ROOT) + " "
        for ((maneuver, words) in TEXT_RULES) {
            if (words.any { s.contains(it) }) return maneuver
        }
        return Maneuver.UNKNOWN
    }
}
