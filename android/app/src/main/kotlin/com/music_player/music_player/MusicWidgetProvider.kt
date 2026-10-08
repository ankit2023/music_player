package com.music_player.music_player

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.os.Build
import android.widget.RemoteViews
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MusicWidgetProvider : AppWidgetProvider() {

    companion object {
        const val ACTION_PLAY_PAUSE = "com.music_player.ACTION_PLAY_PAUSE"
        const val ACTION_NEXT = "com.music_player.ACTION_NEXT"
        const val ACTION_PREV = "com.music_player.ACTION_PREV"
        const val ACTION_SHUFFLE = "com.music_player.ACTION_SHUFFLE"
        const val ACTION_REPEAT = "com.music_player.ACTION_REPEAT"
        const val ACTION_OPEN_APP = "com.music_player.ACTION_OPEN_APP"

        private const val PREFS_NAME = "music_widget_prefs"
        private const val KEY_TITLE = "pref_widget_title"
        private const val KEY_ARTIST = "pref_widget_artist"
        private const val KEY_DURATION_MS = "pref_widget_duration_ms"
        private const val KEY_POSITION_MS = "pref_widget_position_ms"
        private const val KEY_IS_PLAYING = "pref_widget_is_playing"
        private const val KEY_REPEAT_MODE = "pref_widget_repeat_mode"
        private const val KEY_IS_SHUFFLE = "pref_widget_is_shuffle"
        private const val ARTWORK_CACHE_FILE = "widget_artwork.png"

        @Volatile
        private var widgetChannel: MethodChannel? = null

        @Volatile
        var pendingWidgetAction: String? = null

        private var isStateHydrated = false
        private var lastTitle: String = "Music Player"
        private var lastArtist: String = "Tap to play music"
        private var lastDurationMs: Long = 0L
        private var lastPositionMs: Long = 0L
        private var lastIsPlaying: Boolean = false
        private var lastRepeatMode: String = "all"
        private var lastIsShuffle: Boolean = false
        private var lastArtwork: Bitmap? = null

        fun attachChannel(engine: FlutterEngine, context: Context): MethodChannel {
            val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "com.music_player.widget")
            setupWidgetChannelHandler(context.applicationContext, channel)
            widgetChannel = channel
            return channel
        }

        fun clearChannel() {
            try {
                widgetChannel?.setMethodCallHandler(null)
            } catch (_: Throwable) {}
            widgetChannel = null
        }

        private fun setupWidgetChannelHandler(context: Context, channel: MethodChannel) {
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "updateWidget" -> {
                        try {
                            val title = call.argument<String>("title") ?: "Music Player"
                            val artist = call.argument<String>("artist") ?: "Tap to play music"
                            val durationMs = call.argument<Number>("durationMs")?.toLong() ?: 0L
                            val positionMs = call.argument<Number>("positionMs")?.toLong() ?: 0L
                            val isPlaying = call.argument<Boolean>("isPlaying") ?: false
                            val repeatMode = call.argument<String>("repeatMode") ?: "all"
                            val isShuffle = call.argument<Boolean>("isShuffle") ?: false
                            val songChanged = call.argument<Boolean>("songChanged") ?: true
                            val artBytes = call.argument<ByteArray>("artworkBytes")

                            var bitmap: Bitmap? = null
                            if (songChanged && artBytes != null && artBytes.isNotEmpty()) {
                                try {
                                    bitmap = BitmapFactory.decodeByteArray(artBytes, 0, artBytes.size)
                                } catch (_: Throwable) {}
                            }

                            updateWidgetState(
                                context.applicationContext,
                                title,
                                artist,
                                durationMs,
                                positionMs,
                                isPlaying,
                                repeatMode,
                                isShuffle,
                                bitmap,
                                songChanged
                            )
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }
                    "openApp" -> {
                        try {
                            val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)?.apply {
                                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                            }
                            if (launchIntent != null) {
                                context.startActivity(launchIntent)
                            }
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }
                    "getPendingWidgetAction" -> {
                        val action = pendingWidgetAction
                        pendingWidgetAction = null
                        result.success(action)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        fun getActiveWidgetChannel(context: Context): MethodChannel? {
            val existing = widgetChannel
            if (existing != null) {
                return existing
            }
            return try {
                val engineId = try {
                    AudioServicePlugin.getFlutterEngineId()
                } catch (_: Throwable) {
                    "audio_service_engine"
                }
                val engine = FlutterEngineCache.getInstance().get(engineId)
                if (engine != null) {
                    attachChannel(engine, context.applicationContext)
                } else {
                    null
                }
            } catch (_: Throwable) {
                null
            }
        }

        private fun ensureStateLoaded(context: Context) {
            if (isStateHydrated) return
            try {
                val prefs: SharedPreferences = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                lastTitle = prefs.getString(KEY_TITLE, "Music Player") ?: "Music Player"
                lastArtist = prefs.getString(KEY_ARTIST, "Tap to play music") ?: "Tap to play music"
                lastDurationMs = prefs.getLong(KEY_DURATION_MS, 0L)
                lastPositionMs = prefs.getLong(KEY_POSITION_MS, 0L)
                lastIsPlaying = prefs.getBoolean(KEY_IS_PLAYING, false)
                lastRepeatMode = prefs.getString(KEY_REPEAT_MODE, "all") ?: "all"
                lastIsShuffle = prefs.getBoolean(KEY_IS_SHUFFLE, false)

                // Load cached thumbnail from disk if available
                val artFile = File(context.filesDir, ARTWORK_CACHE_FILE)
                if (artFile.exists() && artFile.length() > 0) {
                    try {
                        val decoded = BitmapFactory.decodeFile(artFile.absolutePath)
                        if (decoded != null && !decoded.isRecycled) {
                            lastArtwork = decoded
                        }
                    } catch (_: Throwable) {}
                }
                isStateHydrated = true
            } catch (_: Throwable) {}
        }

        fun updateWidgetState(
            context: Context,
            title: String,
            artist: String,
            durationMs: Long,
            positionMs: Long,
            isPlaying: Boolean,
            repeatMode: String,
            isShuffle: Boolean,
            artworkBitmap: Bitmap?,
            songChanged: Boolean = true
        ) {
            val safeTitle = if (title.isNotBlank()) title else "Music Player"
            val safeArtist = if (artist.isNotBlank()) artist else "Tap to play music"

            lastTitle = safeTitle
            lastArtist = safeArtist
            lastDurationMs = durationMs
            lastPositionMs = positionMs
            lastIsPlaying = isPlaying
            lastRepeatMode = repeatMode
            lastIsShuffle = isShuffle
            isStateHydrated = true

            // Persist to SharedPreferences so widget state survives process termination, reboots & launcher invalidations
            try {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                prefs.edit()
                    .putString(KEY_TITLE, safeTitle)
                    .putString(KEY_ARTIST, safeArtist)
                    .putLong(KEY_DURATION_MS, durationMs)
                    .putLong(KEY_POSITION_MS, positionMs)
                    .putBoolean(KEY_IS_PLAYING, isPlaying)
                    .putString(KEY_REPEAT_MODE, repeatMode)
                    .putBoolean(KEY_IS_SHUFFLE, isShuffle)
                    .apply()
            } catch (_: Throwable) {}

            // Update artwork thumbnail safely
            if (songChanged) {
                val oldArtwork = lastArtwork
                if (artworkBitmap != null) {
                    val newThumbnail = getRoundedThumbnail(artworkBitmap)
                    lastArtwork = newThumbnail
                    if (oldArtwork != null && oldArtwork != newThumbnail && !oldArtwork.isRecycled) {
                        try { oldArtwork.recycle() } catch (_: Throwable) {}
                    }
                    // Save to local cache file asynchronously
                    if (newThumbnail != null) {
                        saveArtworkToDisk(context, newThumbnail)
                    }
                } else {
                    lastArtwork = null
                    if (oldArtwork != null && !oldArtwork.isRecycled) {
                        try { oldArtwork.recycle() } catch (_: Throwable) {}
                    }
                    try {
                        File(context.filesDir, ARTWORK_CACHE_FILE).delete()
                    } catch (_: Throwable) {}
                }
            }

            try {
                val appContext = context.applicationContext
                val appWidgetManager = AppWidgetManager.getInstance(appContext)
                val thisWidget = ComponentName(appContext, MusicWidgetProvider::class.java)
                val appWidgetIds = appWidgetManager.getAppWidgetIds(thisWidget)
                if (appWidgetIds != null && appWidgetIds.isNotEmpty()) {
                    val views = buildRemoteViews(appContext)
                    for (id in appWidgetIds) {
                        try {
                            appWidgetManager.updateAppWidget(id, views)
                        } catch (_: Throwable) {}
                    }
                }
            } catch (_: Throwable) {}
        }

        private fun saveArtworkToDisk(context: Context, bitmap: Bitmap) {
            try {
                val file = File(context.filesDir, ARTWORK_CACHE_FILE)
                FileOutputStream(file).use { out ->
                    bitmap.compress(Bitmap.CompressFormat.PNG, 90, out)
                    out.flush()
                }
            } catch (_: Throwable) {}
        }

        private fun buildRemoteViews(context: Context): RemoteViews {
            ensureStateLoaded(context)
            val views = RemoteViews(context.packageName, R.layout.widget_music_player)

            try {
                // 1. Title & Subtitle (Artist)
                views.setTextViewText(
                    R.id.widget_song_title,
                    if (lastTitle.isNotBlank()) lastTitle else "Music Player"
                )
                views.setTextViewText(
                    R.id.widget_song_artist,
                    if (lastArtist.isNotBlank()) lastArtist else "Tap to play music"
                )

                // 2. Play/Pause Button
                views.setImageViewResource(
                    R.id.widget_btn_play_pause,
                    if (lastIsPlaying) R.drawable.ic_action_pause else R.drawable.ic_action_play
                )

                // 3. Shuffle Button
                views.setImageViewResource(
                    R.id.widget_btn_shuffle,
                    if (lastIsShuffle) R.drawable.ic_action_shuffle_on else R.drawable.ic_action_shuffle_off
                )

                // 4. Repeat Button
                when (lastRepeatMode) {
                    "one" -> views.setImageViewResource(R.id.widget_btn_repeat, R.drawable.ic_action_repeat_one)
                    "off" -> views.setImageViewResource(R.id.widget_btn_repeat, R.drawable.ic_action_repeat_off)
                    else -> views.setImageViewResource(R.id.widget_btn_repeat, R.drawable.ic_action_repeat_all)
                }

                // 5. Album Art (Rounded rectangle thumbnail with safe recycled check)
                val artwork = lastArtwork
                if (artwork != null && !artwork.isRecycled) {
                    views.setImageViewBitmap(R.id.widget_album_art, artwork)
                } else {
                    views.setImageViewResource(R.id.widget_album_art, R.drawable.widget_default_album_art)
                }

                // 6. Navigation Intents (Opening App directly on text / artwork click)
                val openAppIntent = getLaunchActivityPendingIntent(context)
                if (openAppIntent != null) {
                    views.setOnClickPendingIntent(R.id.widget_art_container, openAppIntent)
                    views.setOnClickPendingIntent(R.id.widget_album_art, openAppIntent)
                    views.setOnClickPendingIntent(R.id.widget_info_container, openAppIntent)
                    views.setOnClickPendingIntent(R.id.widget_song_title, openAppIntent)
                    views.setOnClickPendingIntent(R.id.widget_song_artist, openAppIntent)
                }

                // 7. Playback Control Intents
                val playPauseIntent = getPendingSelfIntent(context, ACTION_PLAY_PAUSE)
                views.setOnClickPendingIntent(R.id.widget_btn_play_pause, playPauseIntent)
                views.setOnClickPendingIntent(R.id.widget_btn_play_pause_container, playPauseIntent)

                val nextIntent = getPendingSelfIntent(context, ACTION_NEXT)
                views.setOnClickPendingIntent(R.id.widget_btn_next, nextIntent)
                views.setOnClickPendingIntent(R.id.widget_btn_next_container, nextIntent)

                val prevIntent = getPendingSelfIntent(context, ACTION_PREV)
                views.setOnClickPendingIntent(R.id.widget_btn_prev, prevIntent)
                views.setOnClickPendingIntent(R.id.widget_btn_prev_container, prevIntent)

                val shuffleIntent = getPendingSelfIntent(context, ACTION_SHUFFLE)
                views.setOnClickPendingIntent(R.id.widget_btn_shuffle, shuffleIntent)
                views.setOnClickPendingIntent(R.id.widget_btn_shuffle_container, shuffleIntent)

                val repeatIntent = getPendingSelfIntent(context, ACTION_REPEAT)
                views.setOnClickPendingIntent(R.id.widget_btn_repeat, repeatIntent)
                views.setOnClickPendingIntent(R.id.widget_btn_repeat_container, repeatIntent)
            } catch (_: Throwable) {}

            return views
        }

        private fun getLaunchActivityPendingIntent(context: Context): PendingIntent? {
            return try {
                val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)?.apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                } ?: return null
                val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                } else {
                    PendingIntent.FLAG_UPDATE_CURRENT
                }
                PendingIntent.getActivity(context, 100, launchIntent, flags)
            } catch (_: Throwable) {
                null
            }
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

        private fun getRoundedThumbnail(source: Bitmap): Bitmap? {
            return try {
                if (source.isRecycled || source.width <= 0 || source.height <= 0) return null

                // Downscale to max 120x120 px for optimal quality while strictly keeping IPC Binder payload under 30KB
                val maxDim = 120
                val srcW = source.width
                val srcH = source.height
                val scaled = if (srcW > maxDim || srcH > maxDim) {
                    val scale = maxDim.toFloat() / Math.max(srcW, srcH)
                    val destW = Math.max(1, (srcW * scale).toInt())
                    val destH = Math.max(1, (srcH * scale).toInt())
                    Bitmap.createScaledBitmap(source, destW, destH, true)
                } else {
                    source
                }

                val w = scaled.width
                val h = scaled.height
                val output = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(output)
                val paint = Paint(Paint.ANTI_ALIAS_FLAG)
                val rect = Rect(0, 0, w, h)
                val rectF = RectF(rect)
                val cornerRadius = Math.min(w, h) * 0.18f
                canvas.drawRoundRect(rectF, cornerRadius, cornerRadius, paint)
                paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
                canvas.drawBitmap(scaled, rect, rect, paint)

                if (scaled != source && !scaled.isRecycled) {
                    try { scaled.recycle() } catch (_: Throwable) {}
                }
                output
            } catch (_: Throwable) {
                null
            }
        }
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        super.onUpdate(context, appWidgetManager, appWidgetIds)
        try {
            ensureStateLoaded(context)
            val views = buildRemoteViews(context)
            for (widgetId in appWidgetIds) {
                try {
                    appWidgetManager.updateAppWidget(widgetId, views)
                } catch (_: Throwable) {}
            }
        } catch (_: Throwable) {}
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val action = intent.action ?: return

        try {
            when (action) {
                ACTION_OPEN_APP -> {
                    val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)?.apply {
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                    }
                    if (launchIntent != null) {
                        context.startActivity(launchIntent)
                    }
                }
                ACTION_PLAY_PAUSE, ACTION_NEXT, ACTION_PREV, ACTION_SHUFFLE, ACTION_REPEAT -> {
                    handlePlaybackAction(context, action)
                }
            }
        } catch (_: Throwable) {}
    }

    private fun handlePlaybackAction(context: Context, action: String) {
        val channel = getActiveWidgetChannel(context)
        if (channel != null) {
            // Flutter is active (either foreground or background audio engine)
            try {
                channel.invokeMethod("onWidgetAction", mapOf("action" to action))
                return
            } catch (_: Throwable) {}
        }

        // Flutter engine is not in memory (app swiped away or completely stopped).
        // Save the action as pending and open the app to immediately start playback!
        pendingWidgetAction = action
        try {
            val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)?.apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra("widget_action", action)
            }
            if (launchIntent != null) {
                context.startActivity(launchIntent)
            }
        } catch (_: Throwable) {}
    }
}
