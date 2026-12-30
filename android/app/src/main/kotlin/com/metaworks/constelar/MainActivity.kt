package com.metaworks.constelar

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import com.metaworks.constelar.widget.ConstelarWidget
import com.metaworks.constelar.widget.WidgetStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.time.Duration
import java.time.Instant

class MainActivity : FlutterActivity() {
    // What another app shared (a link, a title), until Flutter asks for it.
    private var pending: Map<String, String?>? = null
    private var channel: MethodChannel? = null

    // Where a tap on the widget asked to go, until Flutter asks for it.
    private var route: String? = null
    private var widget: MethodChannel? = null

    // Whether the phone saves battery, told to Flutter as it changes: the
    // sky calms by itself then.
    private var power: MethodChannel? = null
    private val powerSaver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            power?.invokeMethod("saving", savingBattery())
        }
    }

    private fun savingBattery(): Boolean =
        (getSystemService(Context.POWER_SERVICE) as? PowerManager)?.isPowerSaveMode == true

    override fun onCreate(savedInstanceState: Bundle?) {
        // Not again when Android brings the activity back from history.
        if (savedInstanceState == null && !fromHistory(intent)) {
            pending = sharedIn(intent)
            route = routeIn(intent)
        }
        super.onCreate(savedInstanceState)
        letTheEclipseArrive()
    }

    // The launch screen's eclipse arrives in just under a second, and the app
    // can draw sooner than that: the launch screen stays until it's in its
    // place, where the app's own cover holds it too, so nothing leaps. The app
    // is getting ready under it all the while.
    private fun letTheEclipseArrive() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        splashScreen.setOnExitAnimationListener { splash ->
            val start = splash.iconAnimationStart
            val length = splash.iconAnimationDuration
            val left = if (start == null || length == null) {
                0L
            } else {
                Duration.between(Instant.now(), start.plus(length)).toMillis()
            }
            if (left <= 0L) {
                splash.remove()
            } else {
                splash.postDelayed({ splash.remove() }, left.coerceAtMost(1000L))
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "constelar/share").apply {
            setMethodCallHandler { call, result ->
                if (call.method == "initial") {
                    result.success(pending)
                    pending = null
                } else {
                    result.notImplemented()
                }
            }
        }
        // The home-screen widget: what it shows comes from Flutter; its +1s
        // and the taps on it go there.
        widget = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "constelar/widget").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "route" -> {
                        result.success(route)
                        route = null
                    }
                    "steps" -> result.success(WidgetStore.takeSteps(applicationContext))
                    "update" -> {
                        val data = runCatching { JSONObject(call.arguments as String) }.getOrNull()
                        if (data == null) {
                            result.error("data", "not the widget's JSON", null)
                        } else {
                            WidgetStore.save(applicationContext, data)
                            ConstelarWidget.refresh(applicationContext)
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }
        // What holding the app's icon offers: its words, in the app's
        // language, and the world to go on with come from Flutter.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "constelar/shortcuts")
            .setMethodCallHandler { call, result ->
                if (call.method == "set") {
                    @Suppress("UNCHECKED_CAST")
                    AppShortcuts.set(applicationContext, call.arguments as List<Map<String, String>>)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        power = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "constelar/power").apply {
            setMethodCallHandler { call, result ->
                if (call.method == "saving") result.success(savingBattery()) else result.notImplemented()
            }
        }
        // Only Android itself sends this one.
        applicationContext.registerReceiver(
            powerSaver,
            IntentFilter(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED),
        )
        // A +1 tapped while the app is open: taken in right away.
        ConstelarWidget.onStep = { widget?.invokeMethod("steps", null) }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        ConstelarWidget.onStep = null
        widget = null
        runCatching { applicationContext.unregisterReceiver(powerSaver) }
        power = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    // Shared, or a tap on the widget, while Constelar was open: straight to
    // Flutter.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val shared = sharedIn(intent)
        val to = routeIn(intent)
        if (shared == null && to == null) return
        setIntent(intent)
        if (shared != null) channel?.invokeMethod("shared", shared) ?: run { pending = shared }
        if (to != null) widget?.invokeMethod("open", to) ?: run { route = to }
    }

    private fun sharedIn(intent: Intent?): Map<String, String?>? {
        if (intent?.action != Intent.ACTION_SEND) return null
        val text = intent.getStringExtra(Intent.EXTRA_TEXT) ?: return null
        return mapOf("text" to text, "subject" to intent.getStringExtra(Intent.EXTRA_SUBJECT))
    }

    private fun routeIn(intent: Intent?): String? = intent?.getStringExtra(ConstelarWidget.ROUTE)

    private fun fromHistory(intent: Intent?): Boolean =
        ((intent?.flags ?: 0) and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0
}
