package com.music_player.music_player

import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Bundle
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private var audioQueryPlugin: AudioQueryPlugin? = null
    private var initialAudioUri: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        if (intent?.action == Intent.ACTION_VIEW) {
            val uriString = intent.dataString
            if (!uriString.isNullOrEmpty()) {
                if (audioQueryPlugin != null) {
                    audioQueryPlugin?.handleIncomingAudioUri(uriString)
                } else {
                    initialAudioUri = uriString
                }
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            AudioQueryPlugin.CHANNEL_NAME
        )
        audioQueryPlugin = AudioQueryPlugin(this, channel, initialAudioUri)

        // Setup Home Screen Widget Method Channel
        val widgetChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.music_player.widget"
        )
        MusicWidgetProvider.widgetChannel = widgetChannel
        widgetChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateWidget" -> {
                    val title = call.argument<String>("title") ?: "Music Player"
                    val artist = call.argument<String>("artist") ?: "Select a song to play"
                    val durationMs = call.argument<Number>("durationMs")?.toLong() ?: 0L
                    val positionMs = call.argument<Number>("positionMs")?.toLong() ?: 0L
                    val isPlaying = call.argument<Boolean>("isPlaying") ?: false
                    val repeatMode = call.argument<String>("repeatMode") ?: "all"
                    val isShuffle = call.argument<Boolean>("isShuffle") ?: false
                    val artBytes = call.argument<ByteArray>("artworkBytes")

                    var bitmap: Bitmap? = null
                    if (artBytes != null && artBytes.isNotEmpty()) {
                        try {
                            bitmap = BitmapFactory.decodeByteArray(artBytes, 0, artBytes.size)
                        } catch (_: Throwable) {}
                    }

                    MusicWidgetProvider.updateWidgetState(
                        this@MainActivity,
                        title,
                        artist,
                        durationMs,
                        positionMs,
                        isPlaying,
                        repeatMode,
                        isShuffle,
                        bitmap
                    )
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        if (MusicWidgetProvider.widgetChannel != null) {
            MusicWidgetProvider.widgetChannel = null
        }
        super.onDestroy()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        if (audioQueryPlugin?.handleRequestPermissionsResult(requestCode, permissions, grantResults) == true) {
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }
}
