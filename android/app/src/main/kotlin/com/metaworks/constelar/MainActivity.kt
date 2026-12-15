package com.metaworks.constelar

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // What another app shared (a link, a title), until Flutter asks for it.
    private var pending: Map<String, String?>? = null
    private var channel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Not again when Android brings the activity back from history.
        if (savedInstanceState == null) pending = sharedIn(intent)
        super.onCreate(savedInstanceState)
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
    }

    // Shared while Constelar was open: straight to Flutter.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val shared = sharedIn(intent) ?: return
        setIntent(intent)
        channel?.invokeMethod("shared", shared) ?: run { pending = shared }
    }

    private fun sharedIn(intent: Intent?): Map<String, String?>? {
        if (intent?.action != Intent.ACTION_SEND) return null
        val text = intent.getStringExtra(Intent.EXTRA_TEXT) ?: return null
        return mapOf("text" to text, "subject" to intent.getStringExtra(Intent.EXTRA_SUBJECT))
    }
}
