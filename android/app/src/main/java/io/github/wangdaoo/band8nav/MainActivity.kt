package io.github.wangdaoo.band8nav

import android.Manifest
import android.app.Activity
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.view.View
import android.widget.Button
import android.widget.CheckBox
import android.widget.LinearLayout
import android.widget.Switch
import android.widget.TextView
import android.widget.Toast

class MainActivity : Activity() {
    private lateinit var prefs: Prefs
    private val handler = Handler(Looper.getMainLooper())

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)
        prefs = Prefs(this)
        BandNotifier(this).ensureChannel()

        findViewById<Button>(R.id.btn_listener).setOnClickListener {
            startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
        }
        findViewById<Button>(R.id.btn_post).setOnClickListener {
            if (Build.VERSION.SDK_INT >= 33) {
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
            }
        }
        findViewById<Button>(R.id.btn_battery).setOnClickListener {
            try {
                startActivity(
                    Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:$packageName"))
                )
            } catch (e: Exception) {
                startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
            }
        }
        findViewById<Button>(R.id.btn_app_info).setOnClickListener {
            startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
        }
        findViewById<Button>(R.id.btn_mifitness).setOnClickListener { openCompanion() }
        findViewById<Button>(R.id.btn_test).setOnClickListener { sendTest() }

        bindSwitch(R.id.sw_enabled, prefs.enabled) { prefs.enabled = it }
        bindSwitch(R.id.sw_new_step, prefs.alertOnNewStep) { prefs.alertOnNewStep = it }
        bindSwitch(R.id.sw_arrows, prefs.showArrows) { prefs.showArrows = it }
        bindSwitch(R.id.sw_eta, prefs.showEta) { prefs.showEta = it }

        addProbeButtons()

        val box = findViewById<LinearLayout>(R.id.thresholds)
        val selected = prefs.thresholds.toSet()
        for (t in Prefs.THRESHOLD_CHOICES) {
            box.addView(CheckBox(this).apply {
                text = if (t >= 1000) "${t / 1000} km" else "$t m"
                isChecked = t in selected
                setOnCheckedChangeListener { _, checked ->
                    val now = prefs.thresholds.toMutableSet()
                    if (checked) now += t else now -= t
                    prefs.thresholds = now.toList()
                }
            })
        }
    }

    override fun onResume() {
        super.onResume()
        refresh()
    }

    private fun refresh() {
        val listenerOk = isListenerEnabled()
        val postOk = Build.VERSION.SDK_INT < 33 ||
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        val batteryOk = getSystemService(PowerManager::class.java).isIgnoringBatteryOptimizations(packageName)

        if (listenerOk) {
            // Ask Android to (re)bind the listener in case it was killed.
            NotificationListenerService.requestRebind(ComponentName(this, MapsListenerService::class.java))
        }

        status(R.id.st_listener, listenerOk)
        status(R.id.st_post, postOk)
        status(R.id.st_battery, batteryOk)
        findViewById<Button>(R.id.btn_listener).visibility = if (listenerOk) View.GONE else View.VISIBLE
        findViewById<Button>(R.id.btn_post).visibility = if (postOk) View.GONE else View.VISIBLE
        findViewById<Button>(R.id.btn_battery).visibility = if (batteryOk) View.GONE else View.VISIBLE

        val last = prefs.lastSeen
        findViewById<TextView>(R.id.last_seen).text =
            if (last.isEmpty()) getString(R.string.last_seen_none) else last
        val unknown = prefs.unknownIcon
        findViewById<TextView>(R.id.unknown_icon).apply {
            visibility = if (unknown.isEmpty()) View.GONE else View.VISIBLE
            text = getString(R.string.unknown_icon, unknown)
        }
    }

    private fun status(id: Int, ok: Boolean) {
        findViewById<TextView>(id).apply {
            text = getString(if (ok) R.string.ok else R.string.missing)
            setTextColor(if (ok) 0xFF2E7D32.toInt() else 0xFFC62828.toInt())
        }
    }

    private fun bindSwitch(id: Int, value: Boolean, save: (Boolean) -> Unit) {
        findViewById<Switch>(id).apply {
            isChecked = value
            setOnCheckedChangeListener { _, checked -> save(checked) }
        }
    }

    private fun isListenerEnabled(): Boolean {
        val flat = Settings.Secure.getString(contentResolver, "enabled_notification_listeners") ?: return false
        return flat.split(':').any { ComponentName.unflattenFromString(it)?.packageName == packageName }
    }

    private fun openCompanion() {
        for (pkg in COMPANIONS) {
            val intent = packageManager.getLaunchIntentForPackage(pkg)
            if (intent != null) {
                startActivity(intent)
                return
            }
        }
        Toast.makeText(this, R.string.no_companion, Toast.LENGTH_LONG).show()
    }

    /** Sends three sample turns, 5 seconds apart, so the user can check the band receives them. */
    private fun sendTest() {
        val notifier = BandNotifier(this)
        val samples = listOf(
            NavInfo("500 m", 500, getString(R.string.test_street_1), "12 min · 4,2 km · 10:42", Maneuver.TURN_RIGHT),
            NavInfo("200 m", 200, getString(R.string.test_street_1), "11 min · 3,9 km · 10:42", Maneuver.TURN_RIGHT),
            NavInfo("50 m", 50, getString(R.string.test_street_2), "10 min · 3,7 km · 10:42", Maneuver.ROUNDABOUT_LEFT),
        )
        samples.forEachIndexed { i, info ->
            handler.postDelayed({ notifier.post(info, prefs) }, i * 5000L)
        }
        Toast.makeText(this, R.string.test_sent, Toast.LENGTH_LONG).show()
    }

    /** One button per character sample; the notification title (T1, T2…) identifies it in a photo. */
    private fun addProbeButtons() {
        val notifier = BandNotifier(this)
        val names = resources.getStringArray(R.array.probe_names)
        val box = findViewById<LinearLayout>(R.id.probes)
        PROBE_SAMPLES.forEachIndexed { i, sample ->
            val code = "T${i + 1}"
            box.addView(Button(this).apply {
                text = getString(R.string.probe_send, code, names[i])
                isAllCaps = false
                setOnClickListener { notifier.post(code, sample.body) }
            })
        }
    }

    companion object {
        /** Mi Fitness (global / China) and Gadgetbridge. */
        val COMPANIONS = listOf(
            "com.mi.health",
            "com.xiaomi.wearable",
            "nodomain.freeyourgadget.gadgetbridge",
        )
    }
}
