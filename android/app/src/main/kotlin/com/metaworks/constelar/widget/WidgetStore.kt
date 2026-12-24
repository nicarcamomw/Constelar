package com.metaworks.constelar.widget

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.util.Locale

/**
 * What the widget shows, as the app last sent it, plus the steps taken on
 * the widget (+1 episode, +1 hour) that the app hasn't taken in yet.
 */
object WidgetStore {
    private const val PREFS = "constelar_widget"
    private const val DATA = "data"
    private const val STEPS = "steps"

    fun data(context: Context): JSONObject? =
        prefs(context).getString(DATA, null)?.let { runCatching { JSONObject(it) }.getOrNull() }

    fun save(context: Context, data: JSONObject) {
        prefs(context).edit().putString(DATA, data.toString()).apply()
    }

    /** A step taken on the widget: kept until the app takes it in. */
    fun addStep(context: Context, kind: String, id: String, at: Long) {
        val steps = JSONArray(prefs(context).getString(STEPS, "[]"))
        steps.put(JSONObject().put("kind", kind).put("id", id).put("at", at))
        prefs(context).edit().putString(STEPS, steps.toString()).apply()
    }

    /** The steps not taken in yet, handed over once. */
    fun takeSteps(context: Context): String {
        val p = prefs(context)
        val steps = p.getString(STEPS, "[]") ?: "[]"
        p.edit().remove(STEPS).apply()
        return steps
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** "2026-12-15": a day, the way the app writes it, whatever the phone's own digits. */
    fun dayKey(c: Calendar): String =
        "%04d-%02d-%02d".format(Locale.ROOT, c.get(Calendar.YEAR), c.get(Calendar.MONTH) + 1, c.get(Calendar.DAY_OF_MONTH))

    fun today(): String = dayKey(Calendar.getInstance())

    fun yesterday(): String = dayKey(Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -1) })
}

/** The streak as it stands right now: today lit, still alive, or out. */
enum class RachaState { LIT, AT_RISK, OUT }

fun rachaNow(data: JSONObject): Pair<RachaState, Int> {
    val last = data.optString("lastLit", "")
    val length = data.optInt("length", 0)
    return when {
        length > 0 && last == WidgetStore.today() -> RachaState.LIT to length
        length > 0 && last == WidgetStore.yesterday() -> RachaState.AT_RISK to length
        else -> RachaState.OUT to 0
    }
}
