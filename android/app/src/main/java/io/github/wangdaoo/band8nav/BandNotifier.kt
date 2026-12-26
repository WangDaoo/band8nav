package io.github.wangdaoo.band8nav

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent

/**
 * Posts the short turn notification that Mi Fitness (or Gadgetbridge) forwards to the band.
 * Each alert is a new, non-ongoing notification so the band shows it and vibrates;
 * the previous one is removed so only the latest instruction stays.
 */
class BandNotifier(private val context: Context) {
    private val nm = context.getSystemService(NotificationManager::class.java)

    fun ensureChannel() {
        val channel = NotificationChannel(
            CHANNEL_ID,
            context.getString(R.string.channel_name),
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply {
            description = context.getString(R.string.channel_desc)
            // Quiet on the phone: the band vibrates when it receives the notification.
            setSound(null, null)
            enableVibration(false)
            setShowBadge(false)
        }
        nm.createNotificationChannel(channel)
    }

    fun title(info: NavInfo, prefs: Prefs): String {
        val label = label(info.maneuver)
        val parts = mutableListOf<String>()
        val head = buildString {
            if (prefs.showArrows && info.maneuver.arrow.isNotEmpty()) append(info.maneuver.arrow)
            if (label.isNotEmpty()) {
                if (isNotEmpty()) append(' ')
                append(label)
            }
        }
        if (head.isNotEmpty()) parts += head
        info.distanceText?.let { parts += it }
        if (parts.isEmpty()) parts += info.instruction
        return parts.joinToString(" · ")
    }

    fun body(info: NavInfo, prefs: Prefs): String = buildString {
        append(info.instruction)
        if (prefs.showEta && !info.eta.isNullOrEmpty()) {
            if (isNotEmpty()) append('\n')
            append(info.eta)
        }
    }

    fun post(info: NavInfo, prefs: Prefs) = post(title(info, prefs), body(info, prefs))

    fun post(title: String, body: String) {
        ensureChannel()
        val open = PendingIntent.getActivity(
            context, 0,
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val n = Notification.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_nav)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setContentIntent(open)
            .setAutoCancel(true)
            .setOnlyAlertOnce(false)
            .setShowWhen(true)
            .setTimeoutAfter(TIMEOUT_MS)
            .build()
        synchronized(lock) {
            lastId?.let { nm.cancel(it) }
            val id = BASE_ID + (seq++ % 64)
            nm.notify(id, n)
            lastId = id
        }
    }

    fun cancel() {
        synchronized(lock) {
            lastId?.let { nm.cancel(it) }
            lastId = null
        }
    }

    private fun label(m: Maneuver): String {
        if (m == Maneuver.UNKNOWN) return ""
        return context.getString(labelRes(m))
    }

    private fun labelRes(m: Maneuver): Int =
        when (m) {
            Maneuver.UNKNOWN -> throw IllegalArgumentException()
            Maneuver.CONTINUE -> R.string.m_continue
            Maneuver.TURN_LEFT -> R.string.m_left
            Maneuver.TURN_RIGHT -> R.string.m_right
            Maneuver.TURN_LEFT_SLIGHTLY -> R.string.m_slight_left
            Maneuver.TURN_RIGHT_SLIGHTLY -> R.string.m_slight_right
            Maneuver.TURN_LEFT_SHARPLY -> R.string.m_sharp_left
            Maneuver.TURN_RIGHT_SHARPLY -> R.string.m_sharp_right
            Maneuver.UTURN_LEFT, Maneuver.UTURN_RIGHT -> R.string.m_uturn
            Maneuver.KEEP_LEFT -> R.string.m_keep_left
            Maneuver.KEEP_RIGHT -> R.string.m_keep_right
            Maneuver.MERGE -> R.string.m_merge
            Maneuver.ROUNDABOUT_LEFT -> R.string.m_roundabout_left
            Maneuver.ROUNDABOUT_RIGHT -> R.string.m_roundabout_right
            Maneuver.ROUNDABOUT_STRAIGHT -> R.string.m_roundabout_straight
            Maneuver.ROUNDABOUT_UTURN -> R.string.m_roundabout_uturn
            Maneuver.FINISH -> R.string.m_finish
        }

    companion object {
        const val CHANNEL_ID = "band_nav"
        private const val BASE_ID = 1000
        private const val TIMEOUT_MS = 120_000L
        private val lock = Any()
        private var seq = 0
        private var lastId: Int? = null
    }
}
