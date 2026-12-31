package com.example.rakrot

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private val documentRequest = 4821
    private var pending: MethodChannel.Result? = null
    private var payload: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        registerUpdates(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rakrot/backup")
            .setMethodCallHandler { call, result ->
                if (pending != null) {
                    result.error("busy", null, null)
                    return@setMethodCallHandler
                }
                val intent = when (call.method) {
                    "save" -> Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        type = "application/json"
                        putExtra(Intent.EXTRA_TITLE, "Rakrot-${System.currentTimeMillis()}.json")
                    }
                    "open" -> Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        type = "*/*"
                        putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/json", "text/plain", "application/octet-stream"))
                    }
                    else -> return@setMethodCallHandler result.notImplemented()
                }
                pending = result
                payload = call.arguments as? String
                try {
                    startActivityForResult(intent.addCategory(Intent.CATEGORY_OPENABLE), documentRequest)
                } catch (e: Exception) {
                    finishRequest { it.error("picker", null, null) }
                }
            }
    }

    private fun finishRequest(reply: (MethodChannel.Result) -> Unit) {
        val result = pending
        pending = null
        payload = null
        result?.let(reply)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != documentRequest || pending == null) return
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            finishRequest { it.success(null) }
            return
        }
        val json = payload
        thread {
            try {
                val response = if (json != null) {
                    val bytes = json.toByteArray()
                    require(bytes.size <= MAX_BYTES)
                    requireNotNull(contentResolver.openOutputStream(uri, "wt")).use { it.write(bytes) }
                    "saved"
                } else {
                    requireNotNull(contentResolver.openInputStream(uri)).use { input ->
                        val output = java.io.ByteArrayOutputStream()
                        val buffer = ByteArray(8192)
                        while (true) {
                            val count = input.read(buffer)
                            if (count < 0) break
                            require(output.size() + count <= MAX_BYTES)
                            output.write(buffer, 0, count)
                        }
                        output.toString("UTF-8")
                    }
                }
                runOnUiThread { finishRequest { it.success(response) } }
            } catch (e: Exception) {
                runOnUiThread { finishRequest { it.error("file", null, null) } }
            }
        }
    }

    companion object {
        private const val MAX_BYTES = 16 * 1024 * 1024
    }
}
