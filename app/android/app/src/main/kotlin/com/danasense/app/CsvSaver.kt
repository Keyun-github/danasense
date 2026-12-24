package com.danasense.app

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/**
 * Writes a CSV file from Dart (`file_saver.dart`) to a place that the user picks. The data goes
 * straight into that file: nothing here makes a copy or writes a log line.
 */
class CsvSaver(private val activity: Activity) {
    private class Save(val bytes: ByteArray, val result: MethodChannel.Result)

    /** Waits until the user has picked a place. */
    private var waiting: Save? = null

    fun save(name: String, bytes: ByteArray, result: MethodChannel.Result) {
        if (waiting != null) return result.error("busy", null, null)
        val saveAs = Intent(Intent.ACTION_CREATE_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("text/csv")
            .putExtra(Intent.EXTRA_TITLE, name)
        waiting = Save(bytes, result)
        try {
            activity.startActivityForResult(saveAs, REQUEST)
        } catch (_: ActivityNotFoundException) {
            waiting = null
            result.error("failed", null, null)
        }
    }

    /** False when the result belongs to something else. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST) return false
        val save = waiting
        waiting = null
        val file = data?.data.takeIf { resultCode == Activity.RESULT_OK }
        when {
            // Android closed the app while the user was picking, so the data is gone.
            save == null -> if (file != null) thread { deleteIfEmpty(file) }
            file == null -> save.result.success(false)
            else -> thread {
                val error = write(file, save.bytes)
                activity.runOnUiThread {
                    if (error == null) save.result.success(true) else save.result.error(error, null, null)
                }
            }
        }
        return true
    }

    /** Null when all of it is written. */
    private fun write(file: Uri, bytes: ByteArray): String? {
        // "w" keeps the end of a longer file, and Google Drive refuses "wt"
        // (issuetracker.google.com/issues/180526528).
        val stream = runCatching { activity.contentResolver.openOutputStream(file, "rwt") }.getOrNull()
        if (stream == null) {
            // Nothing is written yet, so a file that was there before is still whole.
            deleteIfEmpty(file)
            return "failed"
        }
        return runCatching { stream.use { it.write(bytes) } }.fold(
            onSuccess = { null },
            onFailure = { if (delete(file)) "failed" else "partial" },
        )
    }

    /** The "save as" screen has already made an empty file. */
    private fun deleteIfEmpty(file: Uri) {
        val size = runCatching {
            activity.contentResolver.openFileDescriptor(file, "r")?.use { it.statSize }
        }.getOrNull()
        if (size == 0L) delete(file)
    }

    private fun delete(file: Uri) =
        runCatching { DocumentsContract.deleteDocument(activity.contentResolver, file) }.getOrDefault(false)

    private companion object {
        /** Not used by a plugin of this app. */
        const val REQUEST = 6201
    }
}
