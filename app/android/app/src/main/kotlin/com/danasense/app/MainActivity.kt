package com.danasense.app

import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.IOException
import kotlin.concurrent.thread

/**
 * Hands a photo from the share menu to Dart (`shared_photo_source.dart`), and a CSV file from Dart to
 * [CsvSaver]. The photo stays in memory: nothing here writes a file or a log line.
 */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null

    /** The newest share that Dart has not asked for yet. */
    private var waiting: Intent? = null

    private val csvSaver = CsvSaver(this)

    override fun onCreate(savedInstanceState: Bundle?) {
        // An activity that comes back, or is opened from recent apps, has its old intent again.
        val fromHistory = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (savedInstanceState == null && !fromHistory && intent.isShare) waiting = intent
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.danasense.app/share").apply {
            setMethodCallHandler { call, result ->
                if (call.method == "take") take(result) else result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.danasense.app/export")
            .setMethodCallHandler { call, result ->
                val name = call.argument<String>("name")
                val bytes = call.argument<ByteArray>("bytes")
                if (call.method == "save" && name != null && bytes != null) {
                    csvSaver.save(name, bytes, result)
                } else {
                    result.notImplemented()
                }
            }
    }

    @Deprecated("Deprecated in Java") // FlutterActivity has no newer way.
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!csvSaver.onActivityResult(requestCode, resultCode, data)) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (!intent.isShare) return
        waiting = intent
        channel?.invokeMethod("arrived", null)
    }

    private fun take(result: MethodChannel.Result) {
        val share = waiting ?: return result.success(null)
        waiting = null
        // The app that shares it may be slow to hand it over.
        thread {
            val photo = runCatching { read(share) }.getOrNull()
            runOnUiThread {
                if (photo == null) result.error("unreadable", null, null) else result.success(photo)
            }
        }
    }

    private fun read(share: Intent): ByteArray {
        @Suppress("DEPRECATION") // The newer call fails on Android 13.
        val address = share.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
        if (address?.scheme != ContentResolver.SCHEME_CONTENT || isOurs(address)) throw IOException()
        val stream = contentResolver.openInputStream(address) ?: throw IOException()
        return stream.use {
            val photo = ByteArrayOutputStream()
            val part = ByteArray(64 * 1024)
            while (true) {
                val count = it.read(part)
                if (count < 0) break
                if (photo.size() + count > MAX_BYTES) throw IOException()
                photo.write(part, 0, count)
            }
            photo.toByteArray()
        }
    }

    /** Without this check another app could make DanaSense send its own files to the AI. */
    private fun isOurs(address: Uri): Boolean {
        // Android also accepts `<user>@` before the name of the provider.
        val provider = address.authority?.substringAfterLast('@') ?: return true
        return packageManager.resolveContentProvider(provider, 0)?.packageName == packageName
    }

    private val Intent.isShare get() = action == Intent.ACTION_SEND

    private companion object {
        const val MAX_BYTES = 20 * 1024 * 1024
    }
}
