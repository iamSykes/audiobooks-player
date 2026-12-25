package dev.audiobooks.audiobooks

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.KeyEvent
import android.widget.RemoteViews

/** Compact Android home-screen widget showing the active book and playback controls. */
class PlaybackWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val title = prefs.getString("title", "Audiobooks") ?: "Audiobooks"
        val subtitle = prefs.getString("subtitle", "Tap to open library") ?: "Tap to open library"
        val playing = prefs.getBoolean("playing", false)
        val progress = prefs.getInt("progress", 0)

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_playback)
            views.setTextViewText(R.id.widget_title, title)
            views.setTextViewText(R.id.widget_subtitle, subtitle)
            views.setProgressBar(R.id.widget_progress, 1000, progress.coerceIn(0, 1000), false)
            views.setTextViewText(R.id.widget_play, if (playing) "⏸" else "▶")

            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val openPi = PendingIntent.getActivity(
                context, 0, openIntent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, openPi)

            views.setOnClickPendingIntent(
                R.id.widget_play,
                mediaIntent(context, 1, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE),
            )
            views.setOnClickPendingIntent(
                R.id.widget_back,
                mediaIntent(context, 2, KeyEvent.KEYCODE_MEDIA_REWIND),
            )
            views.setOnClickPendingIntent(
                R.id.widget_fwd,
                mediaIntent(context, 3, KeyEvent.KEYCODE_MEDIA_FAST_FORWARD),
            )
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    private fun mediaIntent(context: Context, req: Int, keyCode: Int): PendingIntent {
        val intent = Intent(Intent.ACTION_MEDIA_BUTTON).apply {
            setClassName(context.packageName, "com.ryanheise.audioservice.MediaButtonReceiver")
            putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(KeyEvent.ACTION_DOWN, keyCode))
        }
        return PendingIntent.getBroadcast(
            context, req, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    companion object {
        const val PREFS = "audiobooks_widget"

        fun updateState(
            context: Context,
            title: String,
            subtitle: String,
            playing: Boolean,
            progress: Int,
        ) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putString("title", title)
                .putString("subtitle", subtitle)
                .putBoolean("playing", playing)
                .putInt("progress", progress)
                .apply()
            val mgr = AppWidgetManager.getInstance(context)
            val ids = mgr.getAppWidgetIds(ComponentName(context, PlaybackWidgetProvider::class.java))
            if (ids.isNotEmpty()) {
                PlaybackWidgetProvider().onUpdate(context, mgr, ids)
            }
        }
    }
}
