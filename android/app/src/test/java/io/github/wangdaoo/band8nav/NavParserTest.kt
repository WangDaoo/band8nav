package io.github.wangdaoo.band8nav

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class NavParserTest {
    @Test
    fun parsesDistances() {
        assertEquals(200, NavParser.parseMeters("200 m"))
        assertEquals(1200, NavParser.parseMeters("1,2 km"))
        assertEquals(1500, NavParser.parseMeters("1.5 km"))
        assertEquals(483, NavParser.parseMeters("0.3 mi"))
        assertEquals(91, NavParser.parseMeters("100 yd"))
        assertEquals(30, NavParser.parseMeters("In 100 ft"))
        assertNull(NavParser.parseMeters("Nguyễn Trãi"))
        // "min" must not be read as miles, "Mai" must not be read as meters
        assertNull(NavParser.parseMeters("12 min"))
        assertNull(NavParser.parseMeters("Hoàng Mai"))
    }

    @Test
    fun parsesGoogleMapsLayout() {
        val info = NavParser.parse("250\u00A0m", "Nguyễn Trãi", "12 phút · 4,2 km · 10:42 ETA")
        assertNotNull(info)
        info!!
        assertEquals("250 m", info.distanceText)
        assertEquals(250, info.meters)
        assertEquals("Nguyễn Trãi", info.instruction)
        assertEquals("12 phút · 4,2 km · 10:42 ETA", info.eta)
    }

    @Test
    fun acceptsSwappedLayout() {
        val info = NavParser.parse("Rẽ trái vào Láng Hạ", "150 m", null)!!
        assertEquals(150, info.meters)
        assertEquals("Rẽ trái vào Láng Hạ", info.instruction)
        assertEquals(Maneuver.TURN_LEFT, info.maneuver)
        assertNull(info.eta)
    }

    @Test
    fun iconWinsOverText() {
        val info = NavParser.parse("200 m", "Rẽ trái vào Láng Hạ", null, Maneuver.TURN_RIGHT)!!
        assertEquals(Maneuver.TURN_RIGHT, info.maneuver)
    }

    @Test
    fun maneuverFromVietnameseAndEnglish() {
        assertEquals(Maneuver.TURN_RIGHT, NavParser.maneuverFromText("Rẽ phải vào Trường Chinh"))
        assertEquals(Maneuver.TURN_LEFT_SLIGHTLY, NavParser.maneuverFromText("Chếch sang trái"))
        assertEquals(Maneuver.UTURN_LEFT, NavParser.maneuverFromText("Quay đầu tại Lê Duẩn"))
        assertEquals(Maneuver.ROUNDABOUT_STRAIGHT, NavParser.maneuverFromText("Tại vòng xuyến, đi lối ra thứ 2"))
        assertEquals(Maneuver.FINISH, NavParser.maneuverFromText("Đến nơi"))
        assertEquals(Maneuver.TURN_LEFT, NavParser.maneuverFromText("Turn left onto High St"))
        assertEquals(Maneuver.KEEP_RIGHT, NavParser.maneuverFromText("Keep right at the fork"))
        assertEquals(Maneuver.UNKNOWN, NavParser.maneuverFromText("Nguyễn Trãi"))
    }

    @Test
    fun rejectsEmpty() {
        assertNull(NavParser.parse("", null, null))
        assertFalse(NavParser.looksLikeDistance("Nguyễn Trãi"))
        assertTrue(NavParser.looksLikeDistance("50 m"))
    }
}
