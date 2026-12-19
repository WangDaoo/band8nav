package io.github.wangdaoo.band8nav

import org.junit.Assert.assertEquals
import org.junit.Test

class IconMatcherTest {
    @Test
    fun matchesEveryKnownIconExactly() {
        for ((maneuver, rows) in ManeuverIconTable.known) {
            assertEquals(maneuver, IconMatcher.match(rows))
        }
    }

    @Test
    fun toleratesAFewPixels() {
        val (maneuver, rows) = ManeuverIconTable.known.first { it.first == Maneuver.TURN_LEFT }
        val noisy = rows.copyOf()
        noisy[0] = noisy[0] xor 0b111
        noisy[31] = noisy[31] xor 0b1
        assertEquals(maneuver, IconMatcher.match(noisy))
    }

    @Test
    fun emptyIconIsUnknown() {
        assertEquals(Maneuver.UNKNOWN, IconMatcher.match(IntArray(32)))
    }

    @Test
    fun rowsFromPixels() {
        val px = IntArray(32 * 32)
        px[0] = 0xFF000000.toInt()      // top-left opaque
        px[31] = 0x80FFFFFF.toInt()     // top-right, alpha high bit set
        px[32] = 0x7FFFFFFF             // second row first pixel, alpha < 0x80
        val rows = IconMatcher.toRows(px)
        assertEquals(Int.MIN_VALUE or 1, rows[0])
        assertEquals(0, rows[1])
    }
}
