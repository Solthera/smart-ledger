package com.catatuang.catat_uang

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
  private var sharedImageSink: EventChannel.EventSink? = null
  private var pendingSharedImagePath: String? = null
  private var pendingBackupPickerResult: MethodChannel.Result? = null
  private val backupPickRequestCode = 3031

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    handleShareIntent(intent)
  }

  override fun onNewIntent(intent: Intent) {
    super.onNewIntent(intent)
    setIntent(intent)
    handleShareIntent(intent)
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    val bridge = NotificationBridge(applicationContext)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.catatuang/bridge")
      .setMethodCallHandler { call, result ->
        if (call.method == "consumeInitialSharedImage") {
          val path = pendingSharedImagePath
          pendingSharedImagePath = null
          result.success(path)
        } else {
          bridge.onMethodCall(call, result)
        }
      }
    EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.catatuang/notifications")
      .setStreamHandler(bridge)

    EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.catatuang/shared_images")
      .setStreamHandler(object : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
          sharedImageSink = events
          val pending = pendingSharedImagePath
          if (pending != null) {
            pendingSharedImagePath = null
            sharedImageSink?.success(pending)
          }
        }

        override fun onCancel(arguments: Any?) {
          sharedImageSink = null
        }
      })

    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.catatuang/bill_reminders")
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "requestNotificationPermission" -> {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
              val granted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS,
              ) == PackageManager.PERMISSION_GRANTED
              if (!granted) {
                ActivityCompat.requestPermissions(
                  this,
                  arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                  2026,
                )
              }
              result.success(granted)
            } else {
              result.success(true)
            }
          }
          "scheduleBill" -> {
            val billId = call.argument<Int>("billId") ?: 0
            val title = call.argument<String>("title") ?: "Tagihan"
            val amountFormatted = call.argument<String>("amountFormatted") ?: ""
            val dueDateMillis = call.argument<Number>("dueDateMillis")?.toLong() ?: 0L
            BillReminderScheduler.scheduleBill(
              applicationContext,
              billId,
              title,
              amountFormatted,
              dueDateMillis,
            )
            result.success(true)
          }
          "cancelBill" -> {
            val billId = call.argument<Int>("billId") ?: 0
            BillReminderScheduler.cancelBill(applicationContext, billId)
            result.success(true)
          }
          "showTestNotification" -> {
            val title = call.argument<String>("title") ?: "Pengingat Tagihan"
            val body = call.argument<String>("body") ?: "Notifikasi pengingat tagihan aktif!"
            BillReminderScheduler.showNotification(applicationContext, 99999, title, body)
            result.success(true)
          }
          else -> result.notImplemented()
        }
      }

    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.catatuang/app_updater")
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "getVersionName" -> {
            result.success(AppUpdater.getVersionName(applicationContext))
          }
          "downloadAndInstall" -> {
            val url = call.argument<String>("url")
            if (url.isNullOrBlank()) {
              result.error("INVALID_URL", "URL APK kosong", null)
            } else {
              AppUpdater.downloadAndInstall(applicationContext, url, result)
            }
          }
          else -> result.notImplemented()
        }
      }

    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.catatuang/data_io")
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "shareFile" -> {
            val path = call.argument<String>("path")
            val mimeType = call.argument<String>("mimeType") ?: "*/*"
            val title = call.argument<String>("title") ?: "Bagikan file"
            if (path.isNullOrBlank()) {
              result.error("INVALID_PATH", "Path file kosong", null)
            } else {
              try {
                val file = File(path)
                val uri = androidx.core.content.FileProvider.getUriForFile(
                  applicationContext,
                  "${applicationContext.packageName}.fileprovider",
                  file,
                )
                val shareIntent = Intent(Intent.ACTION_SEND).apply {
                  type = mimeType
                  putExtra(Intent.EXTRA_STREAM, uri)
                  addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                startActivity(Intent.createChooser(shareIntent, title))
                result.success(true)
              } catch (e: Exception) {
                result.error("SHARE_ERROR", e.message, null)
              }
            }
          }
          "pickBackupFile" -> {
            pendingBackupPickerResult = result
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
              addCategory(Intent.CATEGORY_OPENABLE)
              type = "*/*"
            }
            @Suppress("DEPRECATION")
            startActivityForResult(intent, backupPickRequestCode)
          }
          else -> result.notImplemented()
        }
      }
  }

  @Deprecated("Deprecated in Java")
  override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
    if (requestCode == backupPickRequestCode) {
      val pending = pendingBackupPickerResult
      pendingBackupPickerResult = null
      if (resultCode == RESULT_OK && data?.data != null) {
        try {
          val text = contentResolver.openInputStream(data.data!!)
            ?.bufferedReader()
            ?.use { it.readText() }
          pending?.success(text)
        } catch (e: Exception) {
          pending?.error("READ_ERROR", e.message, null)
        }
      } else {
        pending?.success(null)
      }
      return
    }
    super.onActivityResult(requestCode, resultCode, data)
  }

  private fun handleShareIntent(intent: Intent?) {
    if (intent == null) return
    if (intent.action != Intent.ACTION_SEND) return
    if (intent.type?.startsWith("image/") != true) return

    val uri: Uri? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
      intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
    } else {
      @Suppress("DEPRECATION")
      intent.getParcelableExtra(Intent.EXTRA_STREAM)
    }
    if (uri == null) return

    val copiedPath = copyUriToCache(uri) ?: return
    val sink = sharedImageSink
    if (sink != null) {
      sink.success(copiedPath)
    } else {
      pendingSharedImagePath = copiedPath
    }
  }

  private fun copyUriToCache(uri: Uri): String? {
    return try {
      val dir = File(cacheDir, "shared_receipts")
      if (!dir.exists()) dir.mkdirs()
      val outFile = File(dir, "shared_${System.currentTimeMillis()}.jpg")
      contentResolver.openInputStream(uri)?.use { input ->
        FileOutputStream(outFile).use { output ->
          input.copyTo(output)
        }
      } ?: return null
      outFile.absolutePath
    } catch (_: Exception) {
      null
    }
  }
}
