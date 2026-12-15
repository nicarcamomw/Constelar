package com.metaworks.constelar.widget

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.sin

/** Today's Moon, drawn with her real shape, the way the app's sky draws her. */
object MoonArt {
    /**
     * Where the Moon is in her month at [millis]: 0 new, 0.5 full, back to
     * 1. The same reckoning as the app (Meeus, the largest terms).
     */
    fun phase(millis: Long): Double {
        val jd = millis / 86_400_000.0 + 2440587.5
        val t = (jd - 2451545.0) / 36525
        fun s(deg: Double) = sin(deg * PI / 180)
        val m = 357.5291092 + 35999.0502909 * t
        val sun = 280.46646 + 36000.76983 * t +
            (1.914602 - 0.004817 * t) * s(m) + (0.019993 - 0.000101 * t) * s(2 * m) + 0.000289 * s(3 * m)
        val l = 218.3164477 + 481267.88123421 * t
        val d = 297.8501921 + 445267.1114034 * t
        val mm = 134.9633964 + 477198.8675055 * t
        val f = 93.2720950 + 483202.0175233 * t
        val moon = l + 6.288774 * s(mm) + 1.274027 * s(2 * d - mm) + 0.658314 * s(2 * d) +
            0.213618 * s(2 * mm) - 0.185116 * s(m) - 0.114332 * s(2 * f) +
            0.058793 * s(2 * d - 2 * mm) + 0.057066 * s(2 * d - m - mm) + 0.053322 * s(2 * d + mm) +
            0.045758 * s(2 * d - m) - 0.040923 * s(m - mm) - 0.034720 * s(d) - 0.030383 * s(m + mm) +
            0.015327 * s(2 * d - 2 * f) - 0.012528 * s(mm + 2 * f) + 0.010980 * s(mm - 2 * f) +
            0.010675 * s(4 * d - mm) + 0.010034 * s(3 * mm)
        val e = ((moon - sun) % 360 + 360) % 360
        return e / 360
    }

    /** Which of the eight names fits [phase]: 0 new, 2 first quarter, 4 full. */
    fun nameIndex(phase: Double): Int = floor(phase * 8 + 0.5).toInt() % 8

    /**
     * The Moon at [phase], [size] pixels square, with a soft halo: lit on
     * the right while she grows (the left, seen from the [south]).
     */
    fun draw(phase: Double, size: Int, south: Boolean): Bitmap {
        val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val c = Canvas(bmp)
        val cx = size / 2f
        val r = size * 0.34f
        val lit = ((1 - cos(2 * PI * phase)) / 2).toFloat()
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)

        // The halo: brighter the more of her is lit.
        paint.shader = RadialGradient(
            cx, cx, size / 2f,
            intArrayOf(Color.argb((70 * (0.35f + 0.65f * lit)).toInt(), 228, 236, 255), Color.TRANSPARENT),
            floatArrayOf(r / (size / 2f), 1f), Shader.TileMode.CLAMP,
        )
        c.drawCircle(cx, cx, size / 2f, paint)
        paint.shader = null

        // Her night side, faintly lit by the Earth.
        paint.color = Color.rgb(28, 36, 66)
        c.drawCircle(cx, cx, r, paint)

        // The lit side: a half disc and the terminator, an ellipse's half.
        val waxing = phase < 0.5
        val k = cos(2 * PI * (if (waxing) phase else 1 - phase)).toFloat()
        val path = Path().apply {
            moveTo(cx, cx - r)
            arcTo(RectF(cx - r, cx - r, cx + r, cx + r), -90f, 180f)
            val rx = abs(k) * r
            arcTo(RectF(cx - rx, cx - r, cx + rx, cx + r), 90f, if (k > 0) -180f else 180f)
            close()
        }
        val mirror = waxing == south
        c.save()
        if (mirror) c.scale(-1f, 1f, cx, cx)
        paint.shader = RadialGradient(
            cx - r * 0.3f, cx - r * 0.35f, r * 1.5f,
            intArrayOf(Color.rgb(250, 247, 238), Color.rgb(214, 222, 242)),
            null, Shader.TileMode.CLAMP,
        )
        c.drawPath(path, paint)
        paint.shader = null

        // A few seas, only where she's lit.
        c.clipPath(path)
        paint.color = Color.argb(34, 70, 84, 120)
        for ((x, y, rr) in listOf(
            Triple(-0.18f, -0.22f, 0.26f), Triple(0.22f, -0.05f, 0.2f),
            Triple(0.05f, 0.3f, 0.17f), Triple(-0.3f, 0.18f, 0.12f),
        )) {
            c.drawCircle(cx + (if (mirror) -x else x) * r, cx + y * r, rr * r, paint)
        }
        c.restore()
        return bmp
    }
}
