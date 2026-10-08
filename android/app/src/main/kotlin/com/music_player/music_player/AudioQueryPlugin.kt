package com.music_player.music_player

import android.Manifest
import android.app.Activity
import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.provider.Settings
import android.util.Size
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors

class AudioQueryPlugin(
    private val activity: Activity,
    private val channel: MethodChannel,
    private var initialAudioUri: String? = null
) : MethodChannel.MethodCallHandler {

    private val executor = Executors.newCachedThreadPool()

    companion object {
        const val CHANNEL_NAME = "com.music_player.audio/query"
        const val REQUEST_CODE_STORAGE_PERMISSION = 1001
    }

    private var pendingPermissionResult: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler(this)
    }

    fun safeRunOnUiThread(action: () -> Unit) {
        if (!activity.isFinishing && !activity.isDestroyed) {
            activity.runOnUiThread {
                if (!activity.isFinishing && !activity.isDestroyed) {
                    try {
                        action()
                    } catch (_: Throwable) {}
                }
            }
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        try {
            executor.shutdownNow()
        } catch (_: Throwable) {}
    }

    fun handleIncomingAudioUri(uri: String) {
        safeRunOnUiThread {
            channel.invokeMethod("onAudioFileOpened", uri)
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "checkPermission" -> checkPermission(result)
            "requestPermission" -> requestPermission(result)
            "checkPermissionDetails" -> checkPermissionDetails(result)
            "requestNotificationPermission" -> requestNotificationPermission(result)
            "openAppSettings" -> openAppSettings(result)
            "queryAudioFiles" -> {
                val minDurationMs = call.argument<Int>("minDurationMs") ?: 0
                val sortBy = call.argument<String>("sortBy") ?: "DATE_ADDED"
                val sortOrder = call.argument<String>("sortOrder") ?: "DESC"
                queryAudioFiles(minDurationMs, sortBy, sortOrder, result)
            }
            "getAudioThumbnail" -> {
                val songId = (call.argument<Number>("songId"))?.toLong() ?: 0L
                val albumId = (call.argument<Number>("albumId"))?.toLong() ?: 0L
                val path = call.argument<String>("path") ?: ""
                val width = call.argument<Int>("width") ?: 300
                val height = call.argument<Int>("height") ?: 300
                getAudioThumbnail(songId, albumId, path, width, height, result)
            }
            "getInitialAudioUri" -> {
                val uri = initialAudioUri
                initialAudioUri = null
                result.success(uri)
            }
            "resolveAudioUri" -> {
                val uri = call.argument<String>("uri")
                if (uri.isNullOrEmpty()) {
                    result.error("INVALID_URI", "URI cannot be empty", null)
                } else {
                    resolveAudioUri(uri, result)
                }
            }
            else -> result.notImplemented()
        }
    }

    // -------------------------------------------------------------
    // Permissions (Scoped Storage: Audio is required, Notification is optional)
    // -------------------------------------------------------------

    private fun isAudioPermissionGranted(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                activity,
                Manifest.permission.READ_MEDIA_AUDIO
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            ContextCompat.checkSelfPermission(
                activity,
                Manifest.permission.READ_EXTERNAL_STORAGE
            ) == PackageManager.PERMISSION_GRANTED
        }
    }

    private fun isNotificationPermissionGranted(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                activity,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    private fun getRequiredAudioPermission(): String {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Manifest.permission.READ_MEDIA_AUDIO
        } else {
            Manifest.permission.READ_EXTERNAL_STORAGE
        }
    }

    private fun checkPermission(result: MethodChannel.Result) {
        if (isAudioPermissionGranted()) {
            result.success("granted")
        } else {
            val permission = getRequiredAudioPermission()
            val shouldShowRationale =
                ActivityCompat.shouldShowRequestPermissionRationale(activity, permission)
            if (!shouldShowRationale) {
                result.success("denied")
            } else {
                result.success("denied")
            }
        }
    }

    private fun checkPermissionDetails(result: MethodChannel.Result) {
        val audio = isAudioPermissionGranted()
        val notif = isNotificationPermissionGranted()
        result.success(
            mapOf(
                "audio" to audio,
                "notifications" to notif
            )
        )
    }

    private fun requestPermission(result: MethodChannel.Result) {
        if (isAudioPermissionGranted()) {
            result.success("granted")
            return
        }

        pendingPermissionResult = result
        val permissionsToRequest = mutableListOf(getRequiredAudioPermission())

        // Also request notification permission on Android 13+ if not already granted
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && !isNotificationPermissionGranted()) {
            permissionsToRequest.add(Manifest.permission.POST_NOTIFICATIONS)
        }

        ActivityCompat.requestPermissions(
            activity,
            permissionsToRequest.toTypedArray(),
            REQUEST_CODE_STORAGE_PERMISSION
        )
    }

    private fun requestNotificationPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (isNotificationPermissionGranted()) {
                result.success(true)
                return
            }
            ActivityCompat.requestPermissions(
                activity,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                REQUEST_CODE_STORAGE_PERMISSION
            )
        }
        result.success(true)
    }

    fun handleRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ): Boolean {
        if (requestCode == REQUEST_CODE_STORAGE_PERMISSION) {
            val currentResult = pendingPermissionResult
            pendingPermissionResult = null

            val isAudioGranted = isAudioPermissionGranted()

            if (currentResult != null) {
                if (isAudioGranted) {
                    currentResult.success("granted")
                } else {
                    val permission = getRequiredAudioPermission()
                    val showRationale =
                        ActivityCompat.shouldShowRequestPermissionRationale(activity, permission)
                    if (!showRationale) {
                        currentResult.success("permanently_denied")
                    } else {
                        currentResult.success("denied")
                    }
                }
            }
            return true
        }
        return false
    }

    private fun openAppSettings(result: MethodChannel.Result) {
        try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", activity.packageName, null)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(intent)
            result.success(true)
        } catch (e: Exception) {
            result.error("ERR_OPEN_SETTINGS", "Unable to open app settings: ${e.message}", null)
        }
    }

    // -------------------------------------------------------------
    // MediaStore Query
    // -------------------------------------------------------------

    private fun queryAudioFiles(
        minDurationMs: Int,
        sortBy: String,
        sortOrder: String,
        result: MethodChannel.Result
    ) {
        executor.execute {
            try {
                val audioList = mutableListOf<Map<String, Any?>>()
                val contentResolver = activity.contentResolver

                val projection = arrayOf(
                    MediaStore.Audio.Media._ID,
                    MediaStore.Audio.Media.TITLE,
                    MediaStore.Audio.Media.DISPLAY_NAME,
                    MediaStore.Audio.Media.ARTIST,
                    MediaStore.Audio.Media.ALBUM,
                    MediaStore.Audio.Media.ALBUM_ID,
                    MediaStore.Audio.Media.DURATION,
                    MediaStore.Audio.Media.SIZE,
                    MediaStore.Audio.Media.DATA,
                    MediaStore.Audio.Media.MIME_TYPE,
                    MediaStore.Audio.Media.DATE_ADDED,
                    MediaStore.Audio.Media.DATE_MODIFIED
                )

                // Fetch all audio types (mp3, wav, m4a, flac, etc.) of any size
                val (selection, selectionArgs) = if (minDurationMs > 0) {
                    Pair("${MediaStore.Audio.Media.DURATION} >= ?", arrayOf(minDurationMs.toString()))
                } else {
                    Pair(null, null)
                }

                val sortColumn = when (sortBy.uppercase()) {
                    "TITLE" -> MediaStore.Audio.Media.TITLE
                    "ARTIST" -> MediaStore.Audio.Media.ARTIST
                    "ALBUM" -> MediaStore.Audio.Media.ALBUM
                    "DURATION" -> MediaStore.Audio.Media.DURATION
                    "SIZE" -> MediaStore.Audio.Media.SIZE
                    else -> MediaStore.Audio.Media.DATE_ADDED
                }
                val sort = "$sortColumn ${if (sortOrder.equals("ASC", ignoreCase = true)) "ASC" else "DESC"}"

                val cursor = contentResolver.query(
                    MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                    projection,
                    selection,
                    selectionArgs,
                    sort
                )

                cursor?.use {
                    val idCol = it.getColumnIndex(MediaStore.Audio.Media._ID)
                    val titleCol = it.getColumnIndex(MediaStore.Audio.Media.TITLE)
                    val displayCol = it.getColumnIndex(MediaStore.Audio.Media.DISPLAY_NAME)
                    val artistCol = it.getColumnIndex(MediaStore.Audio.Media.ARTIST)
                    val albumCol = it.getColumnIndex(MediaStore.Audio.Media.ALBUM)
                    val albumIdCol = it.getColumnIndex(MediaStore.Audio.Media.ALBUM_ID)
                    val durationCol = it.getColumnIndex(MediaStore.Audio.Media.DURATION)
                    val sizeCol = it.getColumnIndex(MediaStore.Audio.Media.SIZE)
                    val dataCol = it.getColumnIndex(MediaStore.Audio.Media.DATA)
                    val mimeCol = it.getColumnIndex(MediaStore.Audio.Media.MIME_TYPE)
                    val dateAddedCol = it.getColumnIndex(MediaStore.Audio.Media.DATE_ADDED)
                    val dateModifiedCol = it.getColumnIndex(MediaStore.Audio.Media.DATE_MODIFIED)

                    while (it.moveToNext()) {
                        val id = if (idCol >= 0) it.getLong(idCol) else 0L
                        val rawTitle = if (titleCol >= 0) it.getString(titleCol) else null
                        val displayName = (if (displayCol >= 0) it.getString(displayCol) else null) ?: ""
                        val path = (if (dataCol >= 0) it.getString(dataCol) else null) ?: ""

                        val title = if (!rawTitle.isNullOrBlank() && rawTitle != "<unknown>" && rawTitle != "Unknown Title") {
                            rawTitle
                        } else if (displayName.isNotBlank()) {
                            displayName.substringBeforeLast(".")
                        } else if (path.isNotBlank()) {
                            java.io.File(path).nameWithoutExtension
                        } else {
                            "Audio Track"
                        }

                        val finalDisplayName = if (displayName.isNotBlank()) {
                            displayName
                        } else if (path.isNotBlank()) {
                            java.io.File(path).name
                        } else {
                            "$title.mp3"
                        }

                        val rawArtist = if (artistCol >= 0) it.getString(artistCol) else null
                        val artist = if (rawArtist.isNullOrBlank() || rawArtist == "<unknown>") "Unknown Artist" else rawArtist
                        val rawAlbum = if (albumCol >= 0) it.getString(albumCol) else null
                        val album = if (rawAlbum.isNullOrBlank() || rawAlbum == "<unknown>") "Unknown Album" else rawAlbum
                        val albumId = if (albumIdCol >= 0) it.getLong(albumIdCol) else 0L
                        val duration = if (durationCol >= 0) it.getLong(durationCol) else 0L
                        val size = if (sizeCol >= 0) it.getLong(sizeCol) else 0L

                        val rawMime = if (mimeCol >= 0) it.getString(mimeCol) else null
                        val mimeType = if (!rawMime.isNullOrBlank()) {
                            rawMime
                        } else {
                            when {
                                finalDisplayName.endsWith(".wav", ignoreCase = true) || path.endsWith(".wav", ignoreCase = true) -> "audio/wav"
                                finalDisplayName.endsWith(".mp3", ignoreCase = true) || path.endsWith(".mp3", ignoreCase = true) -> "audio/mpeg"
                                finalDisplayName.endsWith(".m4a", ignoreCase = true) || path.endsWith(".m4a", ignoreCase = true) -> "audio/mp4"
                                finalDisplayName.endsWith(".aac", ignoreCase = true) || path.endsWith(".aac", ignoreCase = true) -> "audio/aac"
                                finalDisplayName.endsWith(".flac", ignoreCase = true) || path.endsWith(".flac", ignoreCase = true) -> "audio/flac"
                                finalDisplayName.endsWith(".ogg", ignoreCase = true) || path.endsWith(".ogg", ignoreCase = true) -> "audio/ogg"
                                finalDisplayName.endsWith(".opus", ignoreCase = true) || path.endsWith(".opus", ignoreCase = true) -> "audio/opus"
                                finalDisplayName.endsWith(".wma", ignoreCase = true) || path.endsWith(".wma", ignoreCase = true) -> "audio/x-ms-wma"
                                finalDisplayName.endsWith(".amr", ignoreCase = true) || path.endsWith(".amr", ignoreCase = true) -> "audio/amr"
                                finalDisplayName.endsWith(".mid", ignoreCase = true) || path.endsWith(".mid", ignoreCase = true) -> "audio/midi"
                                else -> "audio/*"
                            }
                        }
                        val dateAdded = if (dateAddedCol >= 0) it.getLong(dateAddedCol) else 0L
                        val dateModified = if (dateModifiedCol >= 0) it.getLong(dateModifiedCol) else 0L

                        val contentUri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id).toString()
                        val albumArtUri = "content://media/external/audio/albumart/$albumId"

                        val audioMap = mapOf(
                            "id" to id.toString(),
                            "title" to title,
                            "displayName" to finalDisplayName,
                            "artist" to artist,
                            "album" to album,
                            "albumId" to albumId,
                            "durationMs" to duration,
                            "sizeBytes" to size,
                            "path" to path,
                            "mimeType" to mimeType,
                            "contentUri" to contentUri,
                            "albumArtUri" to albumArtUri,
                            "dateAdded" to dateAdded,
                            "dateModified" to dateModified
                        )
                        audioList.add(audioMap)
                    }
                }

                safeRunOnUiThread {
                    result.success(audioList)
                }
            } catch (e: SecurityException) {
                safeRunOnUiThread {
                    result.error(
                        "ERR_PERMISSION_DENIED",
                        "Security exception while accessing MediaStore: ${e.localizedMessage}. Please grant audio storage permissions.",
                        null
                    )
                }
            } catch (e: Exception) {
                safeRunOnUiThread {
                    result.error(
                        "ERR_QUERY_FAILED",
                        "Failed to query device audio files: ${e.localizedMessage}",
                        null
                    )
                }
            }
        }
    }

    // -------------------------------------------------------------
    // Audio Thumbnail Loading
    // -------------------------------------------------------------

    private fun calculateInSampleSize(options: BitmapFactory.Options, reqWidth: Int, reqHeight: Int): Int {
        val height = options.outHeight
        val width = options.outWidth
        var inSampleSize = 1
        if (reqWidth > 0 && reqHeight > 0 && (height > reqHeight || width > reqWidth)) {
            val halfHeight = height / 2
            val halfWidth = width / 2
            while ((halfHeight / inSampleSize) >= reqHeight && (halfWidth / inSampleSize) >= reqWidth) {
                inSampleSize *= 2
            }
        }
        return inSampleSize
    }

    private fun getAudioThumbnail(
        songId: Long,
        albumId: Long,
        path: String,
        width: Int,
        height: Int,
        result: MethodChannel.Result
    ) {
        executor.execute {
            try {
                var bitmap: Bitmap? = null
                val contentResolver = activity.contentResolver
                val targetW = if (width > 0) width else 300
                val targetH = if (height > 0) height else 300

                // 1. Android 10+ (API 29+) loadThumbnail
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && songId > 0) {
                    try {
                        val trackUri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, songId)
                        bitmap = contentResolver.loadThumbnail(trackUri, Size(targetW, targetH), null)
                    } catch (_: Throwable) {}
                }

                // 2. Fallback to Album Art URI
                if (bitmap == null && albumId > 0) {
                    try {
                        val artUri = ContentUris.withAppendedId(Uri.parse("content://media/external/audio/albumart"), albumId)
                        contentResolver.openInputStream(artUri)?.use { stream ->
                            val bytes = stream.readBytes()
                            val boundsOptions = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, boundsOptions)
                            val decodeOptions = BitmapFactory.Options().apply {
                                inSampleSize = calculateInSampleSize(boundsOptions, targetW, targetH)
                                inPreferredConfig = Bitmap.Config.RGB_565
                            }
                            bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size, decodeOptions)
                        }
                    } catch (_: Throwable) {}
                }

                // 3. Fallback to MediaMetadataRetriever embedded picture from file path
                if (bitmap == null && path.isNotBlank()) {
                    var retriever: android.media.MediaMetadataRetriever? = null
                    try {
                        val file = File(path)
                        if (file.exists() && file.canRead()) {
                            retriever = android.media.MediaMetadataRetriever()
                            retriever.setDataSource(path)
                            val artBytes = retriever.embeddedPicture
                            if (artBytes != null && artBytes.isNotEmpty()) {
                                val boundsOptions = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                                BitmapFactory.decodeByteArray(artBytes, 0, artBytes.size, boundsOptions)
                                val decodeOptions = BitmapFactory.Options().apply {
                                    inSampleSize = calculateInSampleSize(boundsOptions, targetW, targetH)
                                    inPreferredConfig = Bitmap.Config.RGB_565
                                }
                                bitmap = BitmapFactory.decodeByteArray(artBytes, 0, artBytes.size, decodeOptions)
                            }
                        }
                    } catch (_: Throwable) {
                    } finally {
                        try {
                            retriever?.release()
                        } catch (_: Throwable) {}
                    }
                }

                val finalBitmap = bitmap
                if (finalBitmap != null) {
                    val stream = ByteArrayOutputStream()
                    finalBitmap.compress(Bitmap.CompressFormat.JPEG, 80, stream)
                    val byteArray = stream.toByteArray()
                    safeRunOnUiThread {
                        result.success(byteArray)
                    }
                } else {
                    safeRunOnUiThread {
                        result.success(null)
                    }
                }
            } catch (t: Throwable) {
                safeRunOnUiThread {
                    result.success(null)
                }
            }
        }
    }


    // -------------------------------------------------------------
    // External Audio URI Resolution (Intent / Explorer)
    // -------------------------------------------------------------

    private fun resolveAudioUri(uriStr: String, result: MethodChannel.Result) {
        executor.execute {
            try {
                val uri = Uri.parse(uriStr)
                val contentResolver = activity.contentResolver
                var title: String? = null
                var artist: String? = null
                var album: String? = null
                var durationMs = 0L
                var bitrate = "320 kbps"
                var sizeBytes = 0L
                var mimeType: String? = null
                var displayName: String? = null

                // Try querying display name and size from content resolver
                try {
                    val cursor = contentResolver.query(uri, null, null, null, null)
                    cursor?.use {
                        if (it.moveToFirst()) {
                            val nameIdx = it.getColumnIndex(android.provider.OpenableColumns.DISPLAY_NAME)
                            if (nameIdx >= 0) {
                                displayName = it.getString(nameIdx)
                            }
                            val sizeIdx = it.getColumnIndex(android.provider.OpenableColumns.SIZE)
                            if (sizeIdx >= 0) {
                                sizeBytes = it.getLong(sizeIdx)
                            }
                        }
                    }
                } catch (_: Exception) {}

                // Try MediaMetadataRetriever
                var retriever: android.media.MediaMetadataRetriever? = null
                try {
                    retriever = android.media.MediaMetadataRetriever()
                    val appContext = activity.applicationContext
                    if (uri.scheme == "content") {
                        retriever.setDataSource(appContext, uri)
                    } else if (uri.path != null) {
                        retriever.setDataSource(uri.path)
                    }
                    title = retriever.extractMetadata(android.media.MediaMetadataRetriever.METADATA_KEY_TITLE)
                    artist = retriever.extractMetadata(android.media.MediaMetadataRetriever.METADATA_KEY_ARTIST)
                    album = retriever.extractMetadata(android.media.MediaMetadataRetriever.METADATA_KEY_ALBUM)
                    val durStr = retriever.extractMetadata(android.media.MediaMetadataRetriever.METADATA_KEY_DURATION)
                    if (!durStr.isNullOrEmpty()) {
                        durationMs = durStr.toLongOrNull() ?: 0L
                    }
                    val brStr = retriever.extractMetadata(android.media.MediaMetadataRetriever.METADATA_KEY_BITRATE)
                    if (!brStr.isNullOrEmpty()) {
                        val brInt = (brStr.toIntOrNull() ?: 0) / 1000
                        if (brInt > 0) bitrate = "$brInt kbps"
                    }
                    mimeType = retriever.extractMetadata(android.media.MediaMetadataRetriever.METADATA_KEY_MIMETYPE)
                } catch (_: Exception) {
                } finally {
                    try {
                        retriever?.release()
                    } catch (_: Throwable) {}
                }

                if (displayName.isNullOrBlank()) {
                    displayName = uri.lastPathSegment ?: "Audio Track"
                }

                val finalTitle = if (!title.isNullOrBlank()) {
                    title
                } else if (!displayName.isNullOrBlank()) {
                    if (displayName!!.contains(".")) displayName!!.substringBeforeLast(".") else displayName!!
                } else {
                    "Audio Track"
                }

                val finalArtist = if (!artist.isNullOrBlank() && artist != "<unknown>") artist else "Unknown Artist"
                val finalAlbum = if (!album.isNullOrBlank() && album != "<unknown>") album else "External Audio"
                val finalMime = mimeType ?: contentResolver.getType(uri) ?: "audio/mpeg"

                val map = HashMap<String, Any?>()
                map["id"] = "intent_${uri.hashCode()}"
                map["title"] = finalTitle
                map["displayName"] = displayName
                map["artist"] = finalArtist
                map["album"] = finalAlbum
                map["duration"] = durationMs
                map["size"] = sizeBytes
                map["path"] = if (uri.scheme == "file") (uri.path ?: uriStr) else uriStr
                map["contentUri"] = uriStr
                map["mimeType"] = finalMime
                map["bitrate"] = bitrate

                safeRunOnUiThread {
                    result.success(map)
                }
            } catch (e: Exception) {
                safeRunOnUiThread {
                    result.error("ERR_RESOLVE", "Failed to resolve audio uri: ${e.message}", null)
                }
            }
        }
    }
}
