package io.github.wangdaoo.band8nav

import android.content.Context
import android.content.SharedPreferences

class Prefs(context: Context) {
    private val sp: SharedPreferences = context.getSharedPreferences("band8nav", Context.MODE_PRIVATE)

    var enabled: Boolean
        get() = sp.getBoolean("enabled", true)
        set(v) = sp.edit().putBoolean("enabled", v).apply()

    var thresholds: List<Int>
        get() = (sp.getStringSet("thresholds", null) ?: DEFAULT_THRESHOLDS.map { it.toString() }.toSet())
            .mapNotNull { it.toIntOrNull() }.sortedDescending()
        set(v) = sp.edit().putStringSet("thresholds", v.map { it.toString() }.toSet()).apply()

    var alertOnNewStep: Boolean
        get() = sp.getBoolean("alert_new_step", true)
        set(v) = sp.edit().putBoolean("alert_new_step", v).apply()

    var showArrows: Boolean
        get() = sp.getBoolean("arrows", true)
        set(v) = sp.edit().putBoolean("arrows", v).apply()

    var showEta: Boolean
        get() = sp.getBoolean("eta", false)
        set(v) = sp.edit().putBoolean("eta", v).apply()

    var lastSeen: String
        get() = sp.getString("last_seen", "") ?: ""
        set(v) = sp.edit().putString("last_seen", v).apply()

    var unknownIcon: String
        get() = sp.getString("unknown_icon", "") ?: ""
        set(v) = sp.edit().putString("unknown_icon", v).apply()

    companion object {
        val THRESHOLD_CHOICES = listOf(1000, 500, 300, 200, 100, 50)
        val DEFAULT_THRESHOLDS = listOf(500, 200, 50)
    }
}
