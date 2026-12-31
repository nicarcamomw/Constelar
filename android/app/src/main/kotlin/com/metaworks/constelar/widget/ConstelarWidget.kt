package com.metaworks.constelar.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import com.metaworks.constelar.R
import org.json.JSONObject
import java.text.NumberFormat
import java.util.Calendar
import kotlin.math.roundToInt

/**
 * Constelar on the home screen: tonight's Moon, the streak, and what's
 * being watched or crossed, with its +1 at hand.
 */
class ConstelarWidget : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        renderAll(context, manager, ids)
        scheduleMidnight(context)
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) {
        renderAll(context, manager, intArrayOf(id))
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            STEP -> step(context, intent)
            MIDNIGHT -> {
                refresh(context)
                scheduleMidnight(context)
            }
        }
    }

    /** +1 on the widget: shown at once, and kept for the app to take in. */
    private fun step(context: Context, intent: Intent) {
        val kind = intent.getStringExtra("kind") ?: return
        val id = intent.getStringExtra("id") ?: return
        val data = WidgetStore.data(context) ?: return
        val row = data.optJSONObject("row") ?: return
        if (row.optString("id") != id) return
        if (kind == "ep") {
            val total = if (row.isNull("total")) null else row.optInt("total")
            val seen = row.optInt("seen")
            if (total != null && seen >= total) return
            row.put("seen", seen + 1)
        } else {
            row.put("hours", row.optDouble("hours") + 1)
        }
        // A step lights the day, as it does in the app.
        val (state, length) = rachaNow(data)
        if (state != RachaState.LIT) {
            data.put("length", if (state == RachaState.AT_RISK) length + 1 else 1)
            data.put("lastLit", WidgetStore.today())
        }
        WidgetStore.save(context, data)
        WidgetStore.addStep(context, kind, id, System.currentTimeMillis())
        refresh(context)
        onStep?.invoke()
    }

    companion object {
        const val STEP = "com.metaworks.constelar.widget.STEP"
        const val MIDNIGHT = "com.metaworks.constelar.widget.MIDNIGHT"

        /**
         * Where a tap asks to go. Not "route": Flutter takes that one as the
         * app's first page, which would open with no Inicio under it.
         */
        const val ROUTE = "com.metaworks.constelar.widget.ROUTE"

        /** Set while the app is open: it takes a step in right away. */
        var onStep: (() -> Unit)? = null

        /** Draws every Constelar widget again, from what's kept. */
        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, ConstelarWidget::class.java))
            if (ids.isNotEmpty()) renderAll(context, manager, ids)
        }

        // One at a time, each from what's kept by then: the app asks from a
        // thread of its own, and an older one can't land over a newer.
        @Synchronized
        private fun renderAll(context: Context, manager: AppWidgetManager, ids: IntArray) {
            val data = WidgetStore.data(context)
            for (id in ids) {
                val views = if (Build.VERSION.SDK_INT >= 31) {
                    // Android picks the layout that fits as the widget is resized.
                    RemoteViews(
                        mapOf(
                            SizeF(100f, 100f) to build(context, data, wide = false),
                            SizeF(220f, 100f) to build(context, data, wide = true),
                        ),
                    )
                } else {
                    val o = manager.getAppWidgetOptions(id)
                    val w = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250)
                    build(context, data, wide = w >= 220)
                }
                manager.updateAppWidget(id, views)
            }
        }

        /** The widget for [data] (null: before the app first sent it). */
        fun build(context: Context, data: JSONObject?, wide: Boolean, now: Long = System.currentTimeMillis()): RemoteViews {
            val v = RemoteViews(context.packageName, if (wide) R.layout.widget_constelar else R.layout.widget_constelar_small)
            val density = context.resources.displayMetrics.density
            val t = data?.optJSONObject("t")
            val south = data?.optBoolean("south") ?: false

            val phase = MoonArt.phase(now)
            v.setImageViewBitmap(R.id.widget_moon, MoonArt.draw(phase, (72 * density).roundToInt(), south))
            val phases = t?.optJSONArray("phases")
            v.setTextViewText(R.id.widget_moon_name, phases?.optString(MoonArt.nameIndex(phase)) ?: "")

            val (state, length) = data?.let { rachaNow(it) } ?: (RachaState.OUT to 0)
            v.setTextViewText(R.id.widget_racha_count, NumberFormat.getIntegerInstance().format(length))
            v.setTextViewText(
                R.id.widget_racha_unit,
                t?.optString(if (length == 1) "day1" else "dayN") ?: "",
            )
            v.setTextViewText(
                R.id.widget_racha_state,
                t?.optString(
                    when (state) {
                        RachaState.LIT -> "lit"
                        RachaState.AT_RISK -> "risk"
                        RachaState.OUT -> "out"
                    },
                ) ?: "",
            )
            v.setInt(
                R.id.widget_flame, "setColorFilter",
                when (state) {
                    RachaState.LIT -> SOL
                    RachaState.AT_RISK -> Color.argb(150, 228, 236, 255)
                    RachaState.OUT -> Color.argb(90, 228, 236, 255)
                },
            )
            v.setTextColor(
                R.id.widget_racha_state,
                if (state == RachaState.LIT) SOL else Color.argb(179, 228, 236, 255),
            )
            v.setOnClickPendingIntent(R.id.widget_root, open(context, "/inicio", 0))

            if (wide) row(context, v, data?.optJSONObject("row"), t, density)
            return v
        }

        private fun row(context: Context, v: RemoteViews, row: JSONObject?, t: JSONObject?, density: Float) {
            if (row == null) {
                v.setViewVisibility(R.id.widget_row, View.GONE)
                v.setViewVisibility(R.id.widget_nothing, View.VISIBLE)
                v.setTextViewText(R.id.widget_nothing, t?.optString("nothing") ?: "")
                return
            }
            v.setViewVisibility(R.id.widget_row, View.VISIBLE)
            v.setViewVisibility(R.id.widget_nothing, View.GONE)
            val episodes = row.optString("kind") == "ep"
            val accent = if (episodes) SOL else SERON
            v.setTextViewText(R.id.widget_title, row.optString("title"))

            val total = if (row.isNull("total")) null else row.optInt("total")
            val seen = row.optInt("seen")
            val detail: String
            if (episodes) {
                detail = if (total != null) {
                    (t?.optString("epOf") ?: "{s} / {t}").replace("{s}", "$seen").replace("{t}", "$total")
                } else {
                    (t?.optString(if (seen == 1) "epOne" else "epOpen") ?: "{s}").replace("{s}", "$seen")
                }
                v.setViewVisibility(R.id.widget_progress, if (total != null && total > 0) View.VISIBLE else View.GONE)
                if (total != null && total > 0) v.setProgressBar(R.id.widget_progress, total, seen.coerceAtMost(total), false)
            } else {
                val h = row.optDouble("hours")
                val n = if (h == Math.floor(h)) "${h.toLong()}" else NumberFormat.getInstance().apply {
                    minimumFractionDigits = 1; maximumFractionDigits = 1
                }.format(h)
                detail = (t?.optString("hours") ?: "{h} h").replace("{h}", n)
                v.setViewVisibility(R.id.widget_progress, View.GONE)
            }
            v.setTextViewText(R.id.widget_detail, detail)

            val poster = row.optString("poster", "").takeIf { it.isNotEmpty() }
                ?.let { roundedPoster(it, (36 * density).roundToInt(), (54 * density).roundToInt(), 8 * density) }
            if (poster != null) {
                v.setImageViewBitmap(R.id.widget_poster, poster)
                v.setViewVisibility(R.id.widget_poster, View.VISIBLE)
                v.setViewVisibility(R.id.widget_poster_empty, View.GONE)
            } else {
                v.setViewVisibility(R.id.widget_poster, View.GONE)
                v.setViewVisibility(R.id.widget_poster_empty, View.VISIBLE)
                v.setInt(R.id.widget_poster_empty, "setColorFilter", accent)
                v.setImageViewResource(
                    R.id.widget_poster_empty,
                    if (episodes) R.drawable.ic_widget_series else R.drawable.ic_widget_world,
                )
            }

            val finished = episodes && total != null && seen >= total
            v.setViewVisibility(R.id.widget_step, if (finished) View.GONE else View.VISIBLE)
            v.setTextViewText(R.id.widget_step, t?.optString(if (episodes) "stepEp" else "stepHour") ?: "+1")
            v.setInt(R.id.widget_step, "setBackgroundResource", if (episodes) R.drawable.widget_step_sol else R.drawable.widget_step_seron)
            v.setOnClickPendingIntent(
                R.id.widget_step,
                PendingIntent.getBroadcast(
                    context, 1,
                    Intent(context, ConstelarWidget::class.java)
                        .setAction(STEP)
                        .putExtra("kind", row.optString("kind"))
                        .putExtra("id", row.optString("id")),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )
            v.setOnClickPendingIntent(R.id.widget_row, open(context, row.optString("route", "/inicio"), 2))
        }

        /** Opens the app at [route]. */
        private fun open(context: Context, route: String, code: Int): PendingIntent? {
            val intent = (context.packageManager.getLaunchIntentForPackage(context.packageName) ?: Intent())
                .setPackage(context.packageName)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra(ROUTE, route)
            return PendingIntent.getActivity(
                context, code, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        /** The cover the app saved, cut to [w]×[h] with round corners. */
        private fun roundedPoster(path: String, w: Int, h: Int, radius: Float): Bitmap? {
            val src = runCatching { BitmapFactory.decodeFile(path) }.getOrNull() ?: return null
            val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val scale = maxOf(w / src.width.toFloat(), h / src.height.toFloat())
            val shader = BitmapShader(src, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP).apply {
                setLocalMatrix(
                    android.graphics.Matrix().apply {
                        setScale(scale, scale)
                        postTranslate((w - src.width * scale) / 2, (h - src.height * scale) / 2)
                    },
                )
            }
            Canvas(out).drawRoundRect(
                RectF(0f, 0f, w.toFloat(), h.toFloat()), radius, radius,
                Paint(Paint.ANTI_ALIAS_FLAG).apply { this.shader = shader },
            )
            return out
        }

        /** Just after midnight the streak and the Moon turn: drawn again then. */
        fun scheduleMidnight(context: Context) {
            val at = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_YEAR, 1)
                set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 1); set(Calendar.SECOND, 0)
            }.timeInMillis
            val pending = PendingIntent.getBroadcast(
                context, 3,
                Intent(context, ConstelarWidget::class.java).setAction(MIDNIGHT),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            // Not exact and not waking the phone: drawn when it's next awake.
            (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager).set(AlarmManager.RTC, at, pending)
        }

        private val SOL = Color.rgb(0xFF, 0xB5, 0x47)
        private val SERON = Color.rgb(0x5B, 0xC2, 0xFF)
    }
}
