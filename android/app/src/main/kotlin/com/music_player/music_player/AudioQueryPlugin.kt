package com.music_player.music_player

import android.Manifest
import android.app.Activity
import android.content.ContentUris
import android.content.ContentValues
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
    private val channel: MethodChannel
) : MethodChannel.MethodCallHandler {

    private val executor = Executors.newCachedThreadPool()

    companion object {
        const val CHANNEL_NAME = "com.music_player.audio/query"
        const val REQUEST_CODE_STORAGE_PERMISSION = 1001
        const val REQUEST_CODE_DELETE_PERMISSION = 1002
    }

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingDeleteResult: MethodChannel.Result? = null
    private var pendingDeletePath: String? = null

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "checkPermission" -> checkPermission(result)
            "requestPermission" -> requestPermission(result)
            "openAppSettings" -> openAppSettings(result)
            "queryAudioFiles" -> {
                val minDurationMs = call.argument<Int>("minDurationMs") ?: 5000
                val sortBy = call.argument<String>("sortBy") ?: "DATE_ADDED"
                val sortOrder = call.argument<String>("sortOrder") ?: "DESC"
                queryAudioFiles(minDurationMs, sortBy, sortOrder, result)
            }
            "getAudioThumbnail" -> {
                val songId = (call.argument<Number>("songId"))?.toLong() ?: 0L
                val albumId = (call.argument<Number>("albumId"))?.toLong() ?: 0L
                val width = call.argument<Int>("width") ?: 300
                val height = call.argument<Int>("height") ?: 300
                getAudioThumbnail(songId, albumId, width, height, result)
            }
            "renameAudio" -> {
                val songId = (call.argument<Number>("songId"))?.toLong() ?: 0L
                val path = call.argument<String>("path") ?: ""
                val newName = call.argument<String>("newName") ?: ""
                renameAudio(songId, path, newName, result)
            }
            "deleteAudio" -> {
                val songId = (call.argument<Number>("songId"))?.toLong() ?: 0L
                val path = call.argument<String>("path") ?: ""
                deleteAudio(songId, path, result)
            }
            else -> result.notImplemented()
        }
    }

    // -------------------------------------------------------------
    // Permissions
    // -------------------------------------------------------------

    private fun getRequiredPermission(): String {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Manifest.permission.READ_MEDIA_AUDIO
        } else {
            Manifest.permission.READ_EXTERNAL_STORAGE
        }
    }

    private fun checkPermission(result: MethodChannel.Result) {
        val permission = getRequiredPermission()
        val isGranted = ContextCompat.checkSelfPermission(activity, permission) == PackageManager.PERMISSION_GRANTED
        if (isGranted) {
            result.success("granted")
        } else {
            val shouldShowRationale = ActivityCompat.shouldShowRequestPermissionRationale(activity, permission)
            if (!shouldShowRationale) {
                // Could be permanently denied or first time
                result.success("denied")
            } else {
                result.success("denied")
            }
        }
    }

    private fun requestPermission(result: MethodChannel.Result) {
        val permission = getRequiredPermission()
        if (ContextCompat.checkSelfPermission(activity, permission) == PackageManager.PERMISSION_GRANTED) {
            result.success("granted")
            return
        }
        pendingPermissionResult = result
        val permissionsToRequest = if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            arrayOf(permission, Manifest.permission.WRITE_EXTERNAL_STORAGE)
        } else {
            arrayOf(permission)
        }
        ActivityCompat.requestPermissions(activity, permissionsToRequest, REQUEST_CODE_STORAGE_PERMISSION)
    }

    fun handleRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ): Boolean {
        if (requestCode == REQUEST_CODE_STORAGE_PERMISSION) {
            val currentResult = pendingPermissionResult ?: return false
            pendingPermissionResult = null

            if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
                currentResult.success("granted")
            } else {
                val permission = getRequiredPermission()
                val showRationale = ActivityCompat.shouldShowRequestPermissionRationale(activity, permission)
                if (!showRationale) {
                    currentResult.success("permanently_denied")
                } else {
                    currentResult.success("denied")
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

                val selection = "${MediaStore.Audio.Media.IS_MUSIC} != 0 AND ${MediaStore.Audio.Media.DURATION} >= ?"
                val selectionArgs = arrayOf(minDurationMs.toString())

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
                    val idCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
                    val titleCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
                    val displayCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.DISPLAY_NAME)
                    val artistCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
                    val albumCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
                    val albumIdCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
                    val durationCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
                    val sizeCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.SIZE)
                    val dataCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
                    val mimeCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.MIME_TYPE)
                    val dateAddedCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_ADDED)
                    val dateModifiedCol = it.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_MODIFIED)

                    while (it.moveToNext()) {
                        val id = it.getLong(idCol)
                        val title = it.getString(titleCol) ?: "Unknown Title"
                        val displayName = it.getString(displayCol) ?: "$title.mp3"
                        val artist = it.getString(artistCol) ?: "Unknown Artist"
                        val album = it.getString(albumCol) ?: "Unknown Album"
                        val albumId = it.getLong(albumIdCol)
                        val duration = it.getLong(durationCol)
                        val size = it.getLong(sizeCol)
                        val path = it.getString(dataCol) ?: ""
                        val mimeType = it.getString(mimeCol) ?: "audio/mpeg"
                        val dateAdded = it.getLong(dateAddedCol)
                        val dateModified = it.getLong(dateModifiedCol)

                        val contentUri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id).toString()
                        val albumArtUri = "content://media/external/audio/albumart/$albumId"

                        val audioMap = mapOf(
                            "id" to id.toString(),
                            "title" to title,
                            "displayName" to displayName,
                            "artist" to if (artist == "<unknown>") "Unknown Artist" else artist,
                            "album" to if (album == "<unknown>") "Unknown Album" else album,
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

                activity.runOnUiThread {
                    result.success(audioList)
                }
            } catch (e: SecurityException) {
                activity.runOnUiThread {
                    result.error(
                        "ERR_PERMISSION_DENIED",
                        "Security exception while accessing MediaStore: ${e.localizedMessage}. Please grant audio storage permissions.",
                        null
                    )
                }
            } catch (e: Exception) {
                activity.runOnUiThread {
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

    private fun getAudioThumbnail(
        songId: Long,
        albumId: Long,
        width: Int,
        height: Int,
        result: MethodChannel.Result
    ) {
        executor.execute {
            try {
                var bitmap: Bitmap? = null
                val contentResolver = activity.contentResolver

                // 1. Android 10+ (API 29+) loadThumbnail
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && songId > 0) {
                    try {
                        val trackUri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, songId)
                        bitmap = contentResolver.loadThumbnail(trackUri, Size(width, height), null)
                    } catch (_: Exception) {
                        // fallback to album art URI
                    }
                }

                // 2. Fallback to Album Art URI
                if (bitmap == null && albumId > 0) {
                    try {
                        val artUri = ContentUris.withAppendedId(Uri.parse("content://media/external/audio/albumart"), albumId)
                        contentResolver.openInputStream(artUri)?.use { stream ->
                            bitmap = BitmapFactory.decodeStream(stream)
                        }
                    } catch (_: Exception) {
                        // No art available
                    }
                }

                if (bitmap != null) {
                    val stream = ByteArrayOutputStream()
                    bitmap!!.compress(Bitmap.CompressFormat.JPEG, 85, stream)
                    val byteArray = stream.toByteArray()
                    activity.runOnUiThread {
                        result.success(byteArray)
                    }
                } else {
                    activity.runOnUiThread {
                        result.success(null)
                    }
                }
            } catch (e: Exception) {
                activity.runOnUiThread {
                    result.error("ERR_THUMBNAIL", "Failed to retrieve thumbnail: ${e.message}", null)
                }
            }
        }
    }

    // -------------------------------------------------------------
    // Rename Audio
    // -------------------------------------------------------------

    private fun renameAudio(
        songId: Long,
        currentPath: String,
        newName: String,
        result: MethodChannel.Result
    ) {
        if (newName.isBlank()) {
            result.error("ERR_INVALID_NAME", "The song title/file name cannot be empty.", null)
            return
        }

        executor.execute {
            try {
                val currentFile = File(currentPath)
                if (!currentFile.exists()) {
                    activity.runOnUiThread {
                        result.error(
                            "ERR_FILE_NOT_FOUND",
                            "The audio file does not exist at physical path: '$currentPath'.",
                            null
                        )
                    }
                    return@execute
                }

                val parentDir = currentFile.parentFile ?: currentFile.absoluteFile.parentFile
                if (parentDir == null || !parentDir.canWrite()) {
                    // We can still try to update MediaStore metadata even if physical directory write permission is restricted
                }

                // Extract extension
                val originalExtension = currentFile.extension.ifEmpty { "mp3" }
                val cleanNewName = newName.trim()
                val targetFileName = if (cleanNewName.endsWith(".$originalExtension", ignoreCase = true)) {
                    cleanNewName
                } else {
                    "$cleanNewName.$originalExtension"
                }
                val newTitle = cleanNewName.removeSuffix(".$originalExtension")

                val targetFile = File(parentDir, targetFileName)
                if (targetFile.exists() && targetFile.absolutePath != currentFile.absolutePath) {
                    activity.runOnUiThread {
                        result.error(
                            "ERR_FILE_EXISTS",
                            "A file named '$targetFileName' already exists in '${parentDir?.path}'. Please choose a different name.",
                            null
                        )
                    }
                    return@execute
                }

                // Attempt physical file rename
                var renamedPhysically = false
                try {
                    renamedPhysically = currentFile.renameTo(targetFile)
                } catch (_: Exception) {}

                val finalPath = if (renamedPhysically) targetFile.absolutePath else currentPath

                // Update MediaStore entry
                val values = ContentValues().apply {
                    put(MediaStore.Audio.Media.TITLE, newTitle)
                    put(MediaStore.Audio.Media.DISPLAY_NAME, targetFileName)
                    if (renamedPhysically) {
                        put(MediaStore.Audio.Media.DATA, finalPath)
                    }
                }

                val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, songId)
                val rowsUpdated = activity.contentResolver.update(uri, values, null, null)

                activity.runOnUiThread {
                    result.success(
                        mapOf(
                            "success" to true,
                            "newTitle" to newTitle,
                            "newDisplayName" to targetFileName,
                            "newPath" to finalPath,
                            "rowsUpdated" to rowsUpdated,
                            "physicalRenamed" to renamedPhysically
                        )
                    )
                }
            } catch (e: SecurityException) {
                activity.runOnUiThread {
                    result.error(
                        "ERR_STORAGE_PERMISSION",
                        "Permission denied to modify audio storage: ${e.localizedMessage}.",
                        null
                    )
                }
            } catch (e: Exception) {
                activity.runOnUiThread {
                    result.error(
                        "ERR_RENAME_FAILED",
                        "Failed to rename audio file: ${e.localizedMessage}",
                        null
                    )
                }
            }
        }
    }

    // -------------------------------------------------------------
    // Delete Audio
    // -------------------------------------------------------------

    private fun deleteAudio(
        songId: Long,
        path: String,
        result: MethodChannel.Result
    ) {
        executor.execute {
            val contentResolver = activity.contentResolver
            val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, songId)

            try {
                // 1. Delete physical file if exists
                if (path.isNotBlank()) {
                    val file = File(path)
                    if (file.exists()) {
                        file.delete()
                    }
                }

                // 2. Delete MediaStore record
                val rowsDeleted = contentResolver.delete(uri, null, null)

                activity.runOnUiThread {
                    result.success(
                        mapOf(
                            "success" to true,
                            "rowsDeleted" to rowsDeleted,
                            "path" to path
                        )
                    )
                }
            } catch (e: SecurityException) {
                // On Android 11+ (API 30+), MediaStore may require user confirmation via IntentSender
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    try {
                        val pendingIntent = MediaStore.createDeleteRequest(contentResolver, listOf(uri))
                        pendingDeleteResult = result
                        pendingDeletePath = path
                        activity.startIntentSenderForResult(
                            pendingIntent.intentSender,
                            REQUEST_CODE_DELETE_PERMISSION,
                            null,
                            0,
                            0,
                            0
                        )
                        return@execute
                    } catch (intentEx: Exception) {
                        activity.runOnUiThread {
                            result.error(
                                "ERR_DELETE_PERMISSION",
                                "System deletion prompt failed: ${intentEx.localizedMessage}",
                                null
                            )
                        }
                        return@execute
                    }
                }

                activity.runOnUiThread {
                    result.error(
                        "ERR_DELETE_PERMISSION",
                        "Permission denied to delete file from storage: ${e.localizedMessage}",
                        null
                    )
                }
            } catch (e: Exception) {
                activity.runOnUiThread {
                    result.error(
                        "ERR_DELETE_FAILED",
                        "Unable to delete audio file: ${e.localizedMessage}",
                        null
                    )
                }
            }
        }
    }

    fun handleActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode == REQUEST_CODE_DELETE_PERMISSION) {
            val currentResult = pendingDeleteResult ?: return false
            val path = pendingDeletePath ?: ""
            pendingDeleteResult = null
            pendingDeletePath = null

            if (resultCode == Activity.RESULT_OK) {
                // Also clean physical file if permitted
                if (path.isNotBlank()) {
                    try {
                        val file = File(path)
                        if (file.exists()) {
                            file.delete()
                        }
                    } catch (_: Exception) {}
                }
                currentResult.success(
                    mapOf(
                        "success" to true,
                        "rowsDeleted" to 1,
                        "path" to path
                    )
                )
            } else {
                currentResult.error(
                    "ERR_DELETE_CANCELLED",
                    "Audio deletion was cancelled by user.",
                    null
                )
            }
            return true
        }
        return false
    }
}
