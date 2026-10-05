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

        // Setup Home Screen Widget Method Channel via MusicWidgetProvider
        MusicWidgetProvider.attachChannel(flutterEngine, this.applicationContext)
    }

    override fun onDestroy() {
        try {
            val engineId = try {
                com.ryanheise.audioservice.AudioServicePlugin.getFlutterEngineId()
            } catch (_: Throwable) {
                "audio_service_engine"
            }
            val cachedEngine = io.flutter.embedding.engine.FlutterEngineCache.getInstance().get(engineId)
            if (cachedEngine == null) {
                MusicWidgetProvider.clearChannel()
            }
        } catch (_: Throwable) {}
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
