package io.github.wangdaoo.band8nav

/**
 * Recognises the maneuver arrow that Google Maps draws as the notification's large icon.
 * Same approach as Gadgetbridge: render to 32x32, keep the alpha bit, compare with known masks.
 */
object IconMatcher {
    const val SIZE = 32

    /** ARGB pixels (32*32) -> one Int per row, bit set where the pixel is mostly opaque. */
    fun toRows(argb: IntArray): IntArray {
        require(argb.size == SIZE * SIZE)
        val rows = IntArray(SIZE)
        for (y in 0 until SIZE) {
            var pack = 0
            for (x in 0 until SIZE) {
                val bit = if ((argb[y * SIZE + x] and 0x80000000.toInt()) != 0) 1 else 0
                pack = (pack shl 1) or bit
            }
            rows[y] = pack
        }
        return rows
    }

    /** Closest known icon, or [Maneuver.UNKNOWN] when nothing is within 32 differing pixels. */
    fun match(rows: IntArray): Maneuver {
        var best = Maneuver.UNKNOWN
        var bestDiff = 32
        for ((maneuver, icon) in ManeuverIconTable.known) {
            var diff = 0
            for (j in 0 until SIZE) diff += Integer.bitCount(icon[j] xor rows[j])
            if (diff < bestDiff) {
                bestDiff = diff
                best = maneuver
            }
        }
        return best
    }

    fun toAscii(rows: IntArray): String = buildString {
        for (row in rows) {
            for (x in SIZE - 1 downTo 0) append(if ((row ushr x) and 1 == 1) '#' else '.')
            append('\n')
        }
    }
}
