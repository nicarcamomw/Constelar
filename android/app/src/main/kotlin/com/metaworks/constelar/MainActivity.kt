package com.metaworks.constelar

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.os.Process
import android.os.SystemClock
import android.view.View
import com.metaworks.constelar.widget.ConstelarWidget
import com.metaworks.constelar.widget.WidgetStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.time.Duration
import java.time.Instant
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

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
        if (BuildConfig.MEDIR) OpeningWatch.start()
        val from = SystemClock.elapsedRealtime()
        super.onCreate(savedInstanceState)
        before = listOf(from - Process.getStartElapsedRealtime(), SystemClock.elapsedRealtime() - from)
        keepTheEclipse()
    }

    // The launch screen's eclipse, over the app until it lets go of it: the
    // phone draws it apart, so it goes on twinkling, never stumbling, while
    // the app gets ready under it. The app is told since when it lives and
    // where it is, draws the same one at the same moment, and says so; then
    // this one goes, and nothing is seen to change.
    private var launch: MethodChannel? = null

    // How long the phone took to start the app, and Flutter to get ready,
    // in milliseconds: only a measuring build asks.
    private var before = listOf(0L, 0L)
    private var letGo: ((then: () -> Unit) -> Unit)? = null

    // Let go of before the phone had even put it over the app.
    private var opened = false

    private fun keepTheEclipse() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        splashScreen.setOnExitAnimationListener { splash ->
            val icon = splash.iconView
            val app = launch
            if (icon == null || icon.width == 0) {
                // Opened without its picture: the app draws its arrival.
                splash.remove()
                app?.invokeMethod("shown", null)
                return@setOnExitAnimationListener
            }
            var going = false
            fun go(ms: Long, then: () -> Unit) {
                if (going) return then()
                going = true
                letGo = null
                splash.animate().alpha(0f).setDuration(ms).withEndAction {
                    splash.remove()
                    then()
                }.start()
            }
            if (opened) {
                go(SOFTLY) {}
                return@setOnExitAnimationListener
            }
            letGo = { then -> go(SAME, then) }
            val ms = splash.iconAnimationStart
                ?.let { Duration.between(it, Instant.now()).toMillis() }
                ?.coerceAtLeast(0L)
                ?: ARRIVED
            // Nobody to tell it (the login comes first): gone once arrived.
            val alone = Runnable { go(SOFTLY) {} }
            fun byItself() {
                splash.postDelayed(alone, (ARRIVED - ms).coerceAtLeast(0L))
            }
            if (app == null) {
                byItself()
                return@setOnExitAnimationListener
            }
            // Never for good, whatever happens to the app.
            splash.postDelayed(alone, LONGEST)
            val at = IntArray(2)
            icon.getLocationInWindow(at)
            val content = IntArray(2)
            findViewById<View>(android.R.id.content).getLocationInWindow(content)
            app.invokeMethod(
                "shown",
                mapOf(
                    "ms" to ms,
                    "x" to at[0] - content[0] + icon.width / 2.0,
                    "y" to at[1] - content[1] + icon.height / 2.0,
                    "width" to icon.width,
                ),
                object : MethodChannel.Result {
                    override fun success(result: Any?) = Unit
                    override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) = byItself()
                    override fun notImplemented() = byItself()
                },
            )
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
        launch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "constelar/launch").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "stays" -> result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.S)
                    "before" ->
                        result.success(before + (SystemClock.elapsedRealtime() - Process.getStartElapsedRealtime()))
                    "opening" -> result.success(if (BuildConfig.MEDIR) OpeningWatch.lines() else null)
                    "letGo" -> {
                        opened = true
                        letGo?.invoke { result.success(null) } ?: result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
        // Which apps offer something for a text selected, looked up off this
        // thread (lib/core/app_binding.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "constelar/texts")
            .setMethodCallHandler { call, result ->
                if (call.method == "query") {
                    aside.execute {
                        val found = runCatching { textActions() }
                        runOnUiThread {
                            found.fold(
                                { result.success(it) },
                                { result.error("texts", it.message, null) },
                            )
                        }
                    }
                } else {
                    result.notImplemented()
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
                            aside.execute { runCatching { ConstelarWidget.refresh(applicationContext) } }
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
                    val items = call.arguments as List<Map<String, String>>
                    aside.execute { runCatching { AppShortcuts.set(applicationContext, items) } }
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

    // By id and name, as Flutter's own ProcessTextPlugin gives them.
    private fun textActions(): Map<String, String> {
        val intent = Intent(Intent.ACTION_PROCESS_TEXT).setType("text/plain")
        val apps = packageManager
        val infos = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            apps.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            apps.queryIntentActivities(intent, 0)
        }
        return infos.associate { it.activityInfo.name to it.loadLabel(apps).toString() }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        ConstelarWidget.onStep = null
        widget = null
        launch = null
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

    private companion object {
        // When the eclipse is all in its place, in milliseconds
        // (EclipseMark.settled), and the most it waits for the app.
        const val ARRIVED = 1000L
        const val LONGEST = 6000L

        // How it goes: over the same picture, drawn by the app, or by itself
        // over something else.
        const val SAME = 120L
        const val SOFTLY = 420L

        // What the phone is told that takes a while (the widget drawn, the
        // icon's shortcuts), one after another: this thread is the one that
        // draws the app.
        val aside: ExecutorService = Executors.newSingleThreadExecutor()
    }
}
