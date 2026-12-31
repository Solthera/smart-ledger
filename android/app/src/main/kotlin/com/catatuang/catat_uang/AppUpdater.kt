package com.catatuang.catat_uang

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors

object AppUpdater {
  private val executor = Executors.newSingleThreadExecutor()
  private val mainHandler = Handler(Looper.getMainLooper())

  fun getVersionName(context: Context): String {
    return try {
      val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        context.packageManager.getPackageInfo(
          context.packageName,
          PackageManager.PackageInfoFlags.of(0),
        )
      } else {
        @Suppress("DEPRECATION")
        context.packageManager.getPackageInfo(context.packageName, 0)
      }
      info.versionName ?: "1.0.0"
    } catch (_: Exception) {
      "1.0.0"
    }
  }

  fun downloadAndInstall(
    context: Context,
    apkUrl: String,
    result: MethodChannel.Result,
  ) {
    executor.execute {
      try {
        val dir = File(context.cacheDir, "updates")
        if (!dir.exists()) dir.mkdirs()
        val apkFile = File(dir, "catat-uang-update.apk")

        var currentUrl = apkUrl
        var redirects = 0
        var conn: HttpURLConnection
        while (true) {
          conn = (URL(currentUrl).openConnection() as HttpURLConnection).apply {
            instanceFollowRedirects = true
            connectTimeout = 20_000
            readTimeout = 60_000
            setRequestProperty("User-Agent", "CatatUang-Android")
          }
          val code = conn.responseCode
          if (code in 300..399 && redirects < 5) {
            val location = conn.getHeaderField("Location") ?: break
            conn.disconnect()
            currentUrl = location
            redirects++
          } else {
            break
          }
        }

        if (conn.responseCode !in 200..299) {
          val code = conn.responseCode
          conn.disconnect()
          mainHandler.post {
            result.error("DOWNLOAD_FAILED", "HTTP $code saat mengunduh APK", null)
          }
          return@execute
        }

        conn.inputStream.use { input ->
          FileOutputStream(apkFile).use { output ->
            input.copyTo(output)
          }
        }
        conn.disconnect()

        val uri = FileProvider.getUriForFile(
          context,
          "${context.packageName}.fileprovider",
          apkFile,
        )
        val installIntent = Intent(Intent.ACTION_VIEW).apply {
          setDataAndType(uri, "application/vnd.android.package-archive")
          addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
          addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        mainHandler.post {
          context.startActivity(installIntent)
          result.success(true)
        }
      } catch (e: Exception) {
        mainHandler.post {
          result.error("UPDATE_ERROR", e.message ?: "Gagal mengunduh update", null)
        }
      }
    }
  }
}
