package io.github.wangdaoo.band8nav

import android.app.Notification
import android.graphics.Bitmap
import android.graphics.Canvas
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import java.text.DateFormat
import java.util.Date

/** Reads Google Maps' ongoing turn-by-turn notification and mirrors it for the band. */
class MapsListenerService : NotificationListenerService() {
    private lateinit var prefs: Prefs
    private lateinit var notifier: BandNotifier
    private val planner = AlertPlanner()
    private var navKey: String? = null

    override fun onCreate() {
        super.onCreate()
        prefs = Prefs(this)
        notifier = BandNotifier(this)
        notifier.ensureChannel()
    }

    override fun onListenerConnected() {
        connected = true
    }

    override fun onListenerDisconnected() {
        connected = false
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        if (sbn.packageName !in SOURCES) return
        val n = sbn.notification ?: return
        if (!isNavigation(n)) return
        if (!prefs.enabled) return

        val extras = n.extras
        val iconManeuver = recognizeIcon(n)
        val info = NavParser.parse(
            extras.getCharSequence(Notification.EXTRA_TITLE),
            extras.getCharSequence(Notification.EXTRA_TEXT),
            extras.getCharSequence(Notification.EXTRA_SUB_TEXT),
            iconManeuver,
        ) ?: return

        navKey = sbn.key
        prefs.lastSeen = "${DateFormat.getTimeInstance().format(Date())}\n" +
            "${info.maneuver} · ${info.distanceText ?: "-"} · ${info.instruction}" +
            (info.eta?.let { "\n$it" } ?: "")

        planner.thresholds = prefs.thresholds
        planner.alertOnNewStep = prefs.alertOnNewStep
        if (planner.onUpdate(info.stepKey, info.meters)) {
            notifier.post(info, prefs)
        }
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification) {
        if (sbn.packageName !in SOURCES || sbn.key != navKey) return
        navKey = null
        planner.reset()
        notifier.cancel()
    }

    private fun isNavigation(n: Notification): Boolean {
        val ongoing = (n.flags and Notification.FLAG_ONGOING_EVENT) != 0
        if (!ongoing) return false
        if (n.category == Notification.CATEGORY_NAVIGATION) return true
        if (n.channelId?.contains("nav", ignoreCase = true) == true) return true
        val sub = n.extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString() ?: return false
        return sub.count { it == '·' } >= 2
    }

    private fun recognizeIcon(n: Notification): Maneuver {
        return try {
            val drawable = n.getLargeIcon()?.loadDrawable(this) ?: return Maneuver.UNKNOWN
            val size = IconMatcher.SIZE
            val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            drawable.setBounds(0, 0, size, size)
            drawable.draw(Canvas(bmp))
            val px = IntArray(size * size)
            bmp.getPixels(px, 0, size, 0, 0, size, size)
            bmp.recycle()
            val rows = IconMatcher.toRows(px)
            val m = IconMatcher.match(rows)
            if (m == Maneuver.UNKNOWN) prefs.unknownIcon = IconMatcher.toAscii(rows)
            m
        } catch (e: Exception) {
            Log.w(TAG, "icon", e)
            Maneuver.UNKNOWN
        }
    }

    companion object {
        private const val TAG = "Band8Nav"
        val SOURCES = setOf("com.google.android.apps.maps")

        @Volatile
        var connected = false
            private set
    }
}
