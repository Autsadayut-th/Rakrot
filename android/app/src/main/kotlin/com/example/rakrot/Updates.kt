package com.example.rakrot

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import androidx.core.content.FileProvider
import androidx.core.content.pm.PackageInfoCompat
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread

@Suppress("DEPRECATION")
fun Activity.registerUpdates(engine: FlutterEngine) {
    MethodChannel(engine.dartExecutor.binaryMessenger, "rakrot/updates")
        .setMethodCallHandler { call, result ->
            when (call.method) {
                "version" -> result.success(packageManager.getPackageInfo(packageName, 0).versionName)
                "install" -> thread {
                    val apk = File(cacheDir, "updates/release.apk")
                    val intent = try {
                        val flags = PackageManager.GET_SIGNATURES
                        val current = packageManager.getPackageInfo(packageName, flags)
                        val update = requireNotNull(packageManager.getPackageArchiveInfo(apk.path, flags))
                        require(update.packageName == packageName && update.versionName == call.arguments)
                        require(PackageInfoCompat.getLongVersionCode(update) > PackageInfoCompat.getLongVersionCode(current))
                        val signers = requireNotNull(current.signatures).toSet()
                        require(signers.isNotEmpty() && signers == update.signatures?.toSet())
                        val uri = FileProvider.getUriForFile(this, "$packageName.updates", apk)
                        Intent(Intent.ACTION_VIEW)
                            .setDataAndType(uri, "application/vnd.android.package-archive")
                            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    } catch (e: Exception) {
                        runOnUiThread { result.error("invalid", null, null) }
                        return@thread
                    }
                    runOnUiThread {
                        try {
                            startActivity(intent)
                            result.success(null)
                        } catch (e: Exception) {
                            result.error("installer", null, null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
}
