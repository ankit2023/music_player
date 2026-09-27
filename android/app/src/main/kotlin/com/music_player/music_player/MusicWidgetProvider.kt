package com.music_player.music_player

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.os.Build
import android.view.KeyEvent
import android.view.View
import android.widget.RemoteViews
import io.flutter.plugin.common.MethodChannel

class MusicWidgetProvider : AppWidgetProvider() {

    companion object {
        const val ACTION_PLAY_PAUSE = "com.music_player.ACTION_PLAY_PAUSE"
        const val ACTION_NEXT = "com.music_player.ACTION_NEXT"
        const val ACTION_PREV = "com.music_player.ACTION_PREV"
        const val ACTION_SHUFFLE = "com.music_player.ACTION_SHUFFLE"
        const val ACTION_REPEAT = "com.music_player.ACTION_REPEAT"
        const val ACTION_OPEN_APP = "com.music_player.ACTION_OPEN_APP"
        const val ACTION_SEEK = "com.music_player.ACTION_SEEK"
        const val EXTRA_SEEK_PERCENT = "extra_seek_percent"

        var widgetChannel: MethodChannel? = null

        // Cached state so any newly added widget or system update immediately has current playback info
        private var lastTitle: String = "Music Player"
        private var lastArtist: String = "Select a song to play"
        private var lastDurationMs: Long = 0L
        private var lastPositionMs: Long = 0L
        private var lastIsPlaying: Boolean = false
        private var lastRepeatMode: String = "all"
        private var lastIsShuffle: Boolean = false
        private var lastArtwork: Bitmap? = null

        fun updateWidgetState(
            context: Context,
            title: String,
            artist: String,
            durationMs: Long,
            positionMs: Long,
            isPlaying: Boolean,
            repeatMode: String,
            isShuffle: Boolean,
            artworkBitmap: Bitmap?
        ) {
            lastTitle = if (title.isNotBlank()) title else "Music Player"
            lastArtist = if (artist.isNotBlank()) artist else "Select a song to play"
            lastDurationMs = durationMs
            lastPositionMs = positionMs
            lastIsPlaying = isPlaying
            lastRepeatMode = repeatMode
            lastIsShuffle = isShuffle

            // Crucial fix: when artworkBitmap is null, clear lastArtwork so the previous song's thumbnail is never retained
            lastArtwork = if (artworkBitmap != null) {
                getRoundedBitmap(artworkBitmap, 24f)
            } else {
                null
            }

            try {
                val appWidgetManager = AppWidgetManager.getInstance(context)
                val thisWidget = ComponentName(context, MusicWidgetProvider::class.java)
                val appWidgetIds = appWidgetManager.getAppWidgetIds(thisWidget)
                if (appWidgetIds != null && appWidgetIds.isNotEmpty()) {
                    val views = buildRemoteViews(context)
                    appWidgetManager.updateAppWidget(appWidgetIds, views)
                }
            } catch (_: Throwable) {}
        }

        private fun buildRemoteViews(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_music_player)

            try {
                // 1. Title & Artist
                views.setTextViewText(
                    R.id.widget_song_title,
                    if (lastTitle.isNotBlank()) lastTitle else "Music Player"
                )
                views.setTextViewText(
                    R.id.widget_song_artist,
                    if (lastArtist.isNotBlank()) lastArtist else "Select a song to play"
                )

                // 2. Duration / Position
                if (lastDurationMs > 0L) {
                    views.setViewVisibility(R.id.widget_song_duration, View.VISIBLE)
                    val curSec = (lastPositionMs / 1000).toInt().coerceAtLeast(0)
                    val totSec = (lastDurationMs / 1000).toInt().coerceAtLeast(0)
                    val timeText = String.format(
                        "%02d:%02d / %02d:%02d",
                        curSec / 60,
                        curSec % 60,
                        totSec / 60,
                        totSec % 60
                    )
                    views.setTextViewText(R.id.widget_song_duration, timeText)
                } else {
                    views.setViewVisibility(R.id.widget_song_duration, View.GONE)
                }

                // 3. Progress Bar
                val maxProgress = 1000
                val progress = if (lastDurationMs > 0L) {
                    ((lastPositionMs.toDouble() / lastDurationMs.toDouble()) * maxProgress)
                        .toInt()
                        .coerceIn(0, maxProgress)
                } else {
                    0
                }
                views.setProgressBar(R.id.widget_progress_bar, maxProgress, progress, false)

                // 4. Play/Pause Button
                views.setImageViewResource(
                    R.id.widget_btn_play_pause,
                    if (lastIsPlaying) R.drawable.ic_action_pause else R.drawable.ic_action_play
                )

                // 5. Shuffle Button
                views.setImageViewResource(
                    R.id.widget_btn_shuffle,
                    if (lastIsShuffle) R.drawable.ic_action_shuffle_on else R.drawable.ic_action_shuffle_off
                )

                // 6. Repeat Button
                when (lastRepeatMode) {
                    "one" -> views.setImageViewResource(R.id.widget_btn_repeat, R.drawable.ic_action_repeat_one)
                    "off" -> views.setImageViewResource(R.id.widget_btn_repeat, R.drawable.ic_action_repeat_off)
                    else -> views.setImageViewResource(R.id.widget_btn_repeat, R.drawable.ic_action_repeat_all)
                }

                // 7. Album Art (Clean default drawable if no artwork)
                if (lastArtwork != null) {
                    views.setImageViewBitmap(R.id.widget_album_art, lastArtwork)
                } else {
                    views.setImageViewResource(R.id.widget_album_art, R.drawable.widget_default_album_art)
                }

                // 8. Pending Intents for Playback Controls
                views.setOnClickPendingIntent(R.id.widget_info_container, getPendingSelfIntent(context, ACTION_OPEN_APP))
                views.setOnClickPendingIntent(R.id.widget_btn_play_pause, getPendingSelfIntent(context, ACTION_PLAY_PAUSE))
                views.setOnClickPendingIntent(R.id.widget_btn_next, getPendingSelfIntent(context, ACTION_NEXT))
                views.setOnClickPendingIntent(R.id.widget_btn_prev, getPendingSelfIntent(context, ACTION_PREV))
                views.setOnClickPendingIntent(R.id.widget_btn_shuffle, getPendingSelfIntent(context, ACTION_SHUFFLE))
                views.setOnClickPendingIntent(R.id.widget_btn_repeat, getPendingSelfIntent(context, ACTION_REPEAT))

                // 9. Pending Intents for Interactive Seek Zones (Touch to seek)
                val seekSteps = listOf(
                    Pair(R.id.widget_seek_10, 0.0),
                    Pair(R.id.widget_seek_20, 0.11),
                    Pair(R.id.widget_seek_30, 0.22),
                    Pair(R.id.widget_seek_40, 0.33),
                    Pair(R.id.widget_seek_50, 0.44),
                    Pair(R.id.widget_seek_60, 0.55),
                    Pair(R.id.widget_seek_70, 0.66),
                    Pair(R.id.widget_seek_80, 0.77),
                    Pair(R.id.widget_seek_90, 0.88),
                    Pair(R.id.widget_seek_100, 0.98)
                )
                for ((viewId, pct) in seekSteps) {
                    views.setOnClickPendingIntent(viewId, getPendingSeekIntent(context, pct))
                }
            } catch (_: Throwable) {}

            return views
        }

        private fun getPendingSelfIntent(context: Context, action: String): PendingIntent {
            val intent = Intent(context, MusicWidgetProvider::class.java).apply {
                this.action = action
            }
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            return PendingIntent.getBroadcast(context, action.hashCode(), intent, flags)
        }

        private fun getPendingSeekIntent(context: Context, percent: Double): PendingIntent {
            val intent = Intent(context, MusicWidgetProvider::class.java).apply {
                action = ACTION_SEEK
                putExtra(EXTRA_SEEK_PERCENT, percent)
            }
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            val requestCode = ((percent * 1000).toInt() + 2000)
            return PendingIntent.getBroadcast(context, requestCode, intent, flags)
        }

        private fun getRoundedBitmap(bitmap: Bitmap, cornerRadius: Float): Bitmap? {
            return try {
                val output = Bitmap.createBitmap(bitmap.width, bitmap.height, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(output)
                val paint = Paint(Paint.ANTI_ALIAS_FLAG)
                val rect = Rect(0, 0, bitmap.width, bitmap.height)
                val rectF = RectF(rect)
                canvas.drawRoundRect(rectF, cornerRadius, cornerRadius, paint)
                paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
                canvas.drawBitmap(bitmap, rect, rect, paint)
                output
            } catch (_: Throwable) {
                bitmap
            }
        }
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        super.onUpdate(context, appWidgetManager, appWidgetIds)
        val views = buildRemoteViews(context)
        for (widgetId in appWidgetIds) {
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val action = intent.action ?: return

        when (action) {
            ACTION_OPEN_APP -> {
                val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)?.apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                }
                if (launchIntent != null) {
                    context.startActivity(launchIntent)
                }
            }
            ACTION_SEEK -> {
                val percent = intent.getDoubleExtra(EXTRA_SEEK_PERCENT, 0.0)
                // Optimistically update widget progress bar immediately for instant touch feedback
                if (lastDurationMs > 0L) {
                    lastPositionMs = (lastDurationMs * percent).toLong()
                    try {
                        val appWidgetManager = AppWidgetManager.getInstance(context)
                        val thisWidget = ComponentName(context, MusicWidgetProvider::class.java)
                        val appWidgetIds = appWidgetManager.getAppWidgetIds(thisWidget)
                        if (appWidgetIds != null && appWidgetIds.isNotEmpty()) {
                            val views = buildRemoteViews(context)
                            appWidgetManager.updateAppWidget(appWidgetIds, views)
                        }
                    } catch (_: Throwable) {}
                }
                if (widgetChannel != null) {
                    widgetChannel?.invokeMethod("onWidgetSeek", mapOf("percentage" to percent))
                }
            }
            ACTION_PLAY_PAUSE, ACTION_NEXT, ACTION_PREV, ACTION_SHUFFLE, ACTION_REPEAT -> {
                if (widgetChannel != null) {
                    widgetChannel?.invokeMethod("onWidgetAction", mapOf("action" to action))
                } else {
                    // Flutter is not active; fallback to media key events or launch app directly
                    if (action == ACTION_PLAY_PAUSE) {
                        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)?.apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                        }
                        if (launchIntent != null) {
                            context.startActivity(launchIntent)
                        }
                    } else {
                        val keyCode = when (action) {
                            ACTION_NEXT -> KeyEvent.KEYCODE_MEDIA_NEXT
                            ACTION_PREV -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
                            else -> null
                        }
                        if (keyCode != null) {
                            val mediaIntentDown = Intent(Intent.ACTION_MEDIA_BUTTON).apply {
                                setPackage(context.packageName)
                                putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(KeyEvent.ACTION_DOWN, keyCode))
                            }
                            context.sendBroadcast(mediaIntentDown)
                            val mediaIntentUp = Intent(Intent.ACTION_MEDIA_BUTTON).apply {
                                setPackage(context.packageName)
                                putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(KeyEvent.ACTION_UP, keyCode))
                            }
                            context.sendBroadcast(mediaIntentUp)
                        }
                    }
                }
            }
        }
    }
}
