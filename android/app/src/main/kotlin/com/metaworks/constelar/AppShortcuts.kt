package com.metaworks.constelar

import android.content.Context
import android.content.Intent
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.drawable.Icon
import android.os.Build
import com.metaworks.constelar.widget.ConstelarWidget

/**
 * The app's icon, held: where to go straight from it. Set from Flutter, not
 * from an XML, so they speak the app's own language and one can name the
 * world being played (and they work in the test build, whose id differs).
 */
object AppShortcuts {
    fun set(context: Context, items: List<Map<String, String>>) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N_MR1) return
        val manager = context.getSystemService(ShortcutManager::class.java) ?: return
        val shortcuts = items.mapIndexedNotNull { rank, item ->
            val id = item["id"] ?: return@mapIndexedNotNull null
            val label = item["label"] ?: return@mapIndexedNotNull null
            val route = item["route"] ?: return@mapIndexedNotNull null
            val icon = when (id) {
                "seguir" -> R.drawable.ic_shortcut_play
                "hoy" -> R.drawable.ic_shortcut_tonight
                else -> R.drawable.ic_shortcut_search
            }
            ShortcutInfo.Builder(context, id)
                .setShortLabel(label)
                .setLongLabel(item["long"] ?: label)
                .setIcon(Icon.createWithResource(context, icon))
                .setRank(rank)
                .setIntent(
                    Intent(context, MainActivity::class.java)
                        .setAction(Intent.ACTION_VIEW)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                        .putExtra(ConstelarWidget.ROUTE, route),
                )
                .build()
        }
        // Refused when asked too often in the background: the ones there stay.
        runCatching { manager.dynamicShortcuts = shortcuts }
    }
}
