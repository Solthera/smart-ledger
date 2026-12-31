package com.catatuang.catat_uang

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class NotificationBridge(private val context: Context) :
  EventChannel.StreamHandler, MethodChannel.MethodCallHandler {

  private var eventSink: EventChannel.EventSink? = null
  private val mainHandler = Handler(Looper.getMainLooper())

  override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
    eventSink = events
    NotificationListenerServiceImpl.sink = { payload ->
      mainHandler.post { eventSink?.success(payload) }
    }
    val pending = NotificationListenerServiceImpl.readPending(context)
    if (pending.isNotEmpty()) {
      mainHandler.post {
        for (item in pending) {
          eventSink?.success(item)
        }
      }
    }
  }

  override fun onCancel(arguments: Any?) {
    eventSink = null
    NotificationListenerServiceImpl.sink = null
  }

  override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
    when (call.method) {
      "acknowledge" -> {
        val id = call.arguments as? String
        if (id == null) result.error("invalid_id", "Expected delivery ID", null)
        else {
          NotificationListenerServiceImpl.acknowledge(context, id)
          result.success(null)
        }
      }
      "isNotificationAccessEnabled" -> {
        val enabled = Settings.Secure.getString(
          context.contentResolver,
          "enabled_notification_listeners"
        )?.split(':')?.any {
          ComponentName.unflattenFromString(it) == ComponentName(context, NotificationListenerServiceImpl::class.java)
        } == true
        result.success(enabled)
      }
      "openNotificationAccessSettings" -> {
        context.startActivity(
          Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        )
        result.success(null)
      }
      "getMonitoredPackages" -> {
        val pkgs = NotificationListenerServiceImpl.getMonitoredPackages(context).toList()
        result.success(pkgs)
      }
      "setMonitoredPackages" -> {
        @Suppress("UNCHECKED_CAST")
        val list = (call.arguments as? List<String>)?.toSet()
        if (list == null) {
          result.error("invalid_packages", "Expected list of package names", null)
        } else {
          NotificationListenerServiceImpl.setMonitoredPackages(context, list)
          result.success(null)
        }
      }
      "isGmailBankCaptureEnabled" -> {
        result.success(NotificationListenerServiceImpl.isGmailBankCaptureEnabled(context))
      }
      "setGmailBankCaptureEnabled" -> {
        val enabled = call.arguments as? Boolean ?: true
        NotificationListenerServiceImpl.setGmailBankCaptureEnabled(context, enabled)
        result.success(null)
      }
      else -> result.notImplemented()
    }
  }
}
