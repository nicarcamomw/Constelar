package com.metaworks.constelar

import android.os.Looper
import android.os.Process
import android.os.SystemClock
import java.io.File
import kotlin.concurrent.thread

/**
 * What the main thread is at while the app opens, looked at from another one
 * every few milliseconds: only in a measuring build, to know what holds the
 * opening instead of guessing it.
 */
internal object OpeningWatch {
    private const val EVERY = 6L
    private const val LASTS = 4000L

    // What was going on, from when to when since the phone started the app,
    // and how much of it the thread ran or waited for a core to run on.
    private class Spell(val what: String, val from: Long) {
        var to = from
        var ran = 0L
        var waited = 0L
    }

    private val spells = mutableListOf<Spell>()

    fun start() {
        thread(name = "opening", isDaemon = true) { runCatching { watch() } }
    }

    private fun watch() {
        val main = Looper.getMainLooper().thread
        // "ns running, ns waiting for a core, times run"
        val times = File("/proc/self/task/${Process.myPid()}/schedstat")
        fun read(): List<Long> = runCatching {
            times.readText().trim().split(" ").take(2).map { it.toLong() }
        }.getOrDefault(listOf(0L, 0L))
        var last = read()
        while (true) {
            val now = SystemClock.elapsedRealtime() - Process.getStartElapsedRealtime()
            if (now > LASTS) return
            val what = said(main.stackTrace)
            val took = read()
            synchronized(spells) {
                val spell = spells.lastOrNull()?.takeIf { it.what == what }
                    ?: Spell(what, now).also { spells += it }
                spell.to = now
                spell.ran += took[0] - last[0]
                spell.waited += took[1] - last[1]
            }
            last = took
            Thread.sleep(EVERY)
        }
    }

    // The outermost calls say whose work it is, the innermost what it's at.
    // The app's own code (Dart) has no name here: it shows as the queue.
    private fun said(stack: Array<StackTraceElement>): String {
        val calls = stack
            .filterNot { c -> HARNESS.any { c.className.startsWith(it) } }
            .map { "${it.className.substringAfterLast('.')}.${it.methodName}" }
        if (calls.isEmpty()) return "cola"
        return if (calls.size <= 7) {
            calls.reversed().joinToString(" > ")
        } else {
            (calls.takeLast(4).reversed() + "…" + calls.take(3).reversed()).joinToString(" > ")
        }
    }

    fun lines(): List<String> = synchronized(spells) {
        spells.map {
            "${it.from}-${it.to} ms, corrió ${it.ran / 1_000_000}, esperó ${it.waited / 1_000_000}: ${it.what}"
        }
    }

    private val HARNESS = listOf(
        "com.android.internal.os.",
        "java.lang.reflect.",
        "android.app.ActivityThread",
        "android.os.Looper",
        "android.os.Handler",
    )
}
