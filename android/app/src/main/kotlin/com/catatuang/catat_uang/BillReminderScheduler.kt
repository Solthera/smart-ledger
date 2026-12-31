package com.catatuang.catat_uang

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import org.json.JSONObject
import java.util.Calendar

object BillReminderScheduler {
  private const val CHANNEL_ID = "catat_uang_bill_reminders"
  private const val CHANNEL_NAME = "Pengingat Tagihan"
  private const val PREFS_NAME = "catat_uang_bill_alarms"
  private const val KEY_BILLS = "bills_json"
  private val OFFSETS = intArrayOf(3, 1, 0) // H-3, H-1, Hari H

  fun ensureChannel(context: Context) {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
      val channel = NotificationChannel(
        CHANNEL_ID,
        CHANNEL_NAME,
        NotificationManager.IMPORTANCE_HIGH,
      ).apply {
        description = "Notifikasi pengingat tagihan mendekati jatuh tempo"
      }
      manager.createNotificationChannel(channel)
    }
  }

  fun scheduleBill(
    context: Context,
    billId: Int,
    title: String,
    amountFormatted: String,
    dueDateMillis: Long,
  ) {
    ensureChannel(context)
    saveBillMeta(context, billId, title, amountFormatted, dueDateMillis)
    scheduleAlarmsForBill(context, billId, title, amountFormatted, dueDateMillis)
  }

  fun cancelBill(context: Context, billId: Int) {
    removeBillMeta(context, billId)
    val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
    for (i in OFFSETS.indices) {
      val reqCode = requestCode(billId, i)
      val intent = Intent(context, BillReminderReceiver::class.java)
      val pending = PendingIntent.getBroadcast(
        context,
        reqCode,
        intent,
        PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
      )
      if (pending != null) {
        alarmManager.cancel(pending)
        pending.cancel()
      }
    }
  }

  fun rescheduleAllFromPrefs(context: Context) {
    val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    val raw = prefs.getString(KEY_BILLS, "{}") ?: "{}"
    val root = try {
      JSONObject(raw)
    } catch (_: Exception) {
      return
    }
    val keys = root.keys()
    while (keys.hasNext()) {
      val k = keys.next()
      val obj = root.optJSONObject(k) ?: continue
      val id = k.toIntOrNull() ?: continue
      val title = obj.optString("title", "Tagihan")
      val amount = obj.optString("amount", "")
      val dueMillis = obj.optLong("dueDateMillis", 0L)
      if (dueMillis > 0L) {
        scheduleAlarmsForBill(context, id, title, amount, dueMillis)
      }
    }
  }

  fun showNotification(
    context: Context,
    notificationId: Int,
    title: String,
    body: String,
  ) {
    ensureChannel(context)
    val openIntent = Intent(context, MainActivity::class.java).apply {
      flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
    }
    val contentIntent = PendingIntent.getActivity(
      context,
      notificationId,
      openIntent,
      PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )
    val notification = NotificationCompat.Builder(context, CHANNEL_ID)
      .setSmallIcon(R.mipmap.ic_launcher)
      .setContentTitle(title)
      .setContentText(body)
      .setStyle(NotificationCompat.BigTextStyle().bigText(body))
      .setPriority(NotificationCompat.PRIORITY_HIGH)
      .setAutoCancel(true)
      .setContentIntent(contentIntent)
      .build()

    val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    manager.notify(notificationId, notification)
  }

  private fun scheduleAlarmsForBill(
    context: Context,
    billId: Int,
    title: String,
    amountFormatted: String,
    dueDateMillis: Long,
  ) {
    val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
    val now = System.currentTimeMillis()

    for (i in OFFSETS.indices) {
      val daysBefore = OFFSETS[i]
      val cal = Calendar.getInstance().apply {
        timeInMillis = dueDateMillis
        add(Calendar.DAY_OF_YEAR, -daysBefore)
        set(Calendar.HOUR_OF_DAY, 9)
        set(Calendar.MINUTE, 0)
        set(Calendar.SECOND, 0)
        set(Calendar.MILLISECOND, 0)
      }
      val triggerAt = cal.timeInMillis
      if (triggerAt <= now) continue

      val body = when (daysBefore) {
        0 -> "Tagihan $title ($amountFormatted) jatuh tempo hari ini."
        1 -> "Tagihan $title ($amountFormatted) jatuh tempo besok."
        else -> "Tagihan $title ($amountFormatted) jatuh tempo $daysBefore hari lagi."
      }

      val intent = Intent(context, BillReminderReceiver::class.java).apply {
        putExtra("notification_id", requestCode(billId, i))
        putExtra("title", "Pengingat Tagihan")
        putExtra("body", body)
      }
      val pending = PendingIntent.getBroadcast(
        context,
        requestCode(billId, i),
        intent,
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
      )
      alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pending)
    }
  }

  private fun requestCode(billId: Int, offsetIndex: Int): Int =
    10000 + (billId * 10) + offsetIndex

  private fun saveBillMeta(
    context: Context,
    billId: Int,
    title: String,
    amountFormatted: String,
    dueDateMillis: Long,
  ) {
    val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    val root = try {
      JSONObject(prefs.getString(KEY_BILLS, "{}") ?: "{}")
    } catch (_: Exception) {
      JSONObject()
    }
    root.put(
      billId.toString(),
      JSONObject().apply {
        put("title", title)
        put("amount", amountFormatted)
        put("dueDateMillis", dueDateMillis)
      },
    )
    prefs.edit().putString(KEY_BILLS, root.toString()).apply()
  }

  private fun removeBillMeta(context: Context, billId: Int) {
    val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    val root = try {
      JSONObject(prefs.getString(KEY_BILLS, "{}") ?: "{}")
    } catch (_: Exception) {
      return
    }
    root.remove(billId.toString())
    prefs.edit().putString(KEY_BILLS, root.toString()).apply()
  }
}

class BillReminderReceiver : BroadcastReceiver() {
  override fun onReceive(context: Context, intent: Intent) {
    val id = intent.getIntExtra("notification_id", 10001)
    val title = intent.getStringExtra("title") ?: "Pengingat Tagihan"
    val body = intent.getStringExtra("body") ?: "Ada tagihan mendekati jatuh tempo."
    BillReminderScheduler.showNotification(context, id, title, body)
  }
}

class BootRescheduleReceiver : BroadcastReceiver() {
  override fun onReceive(context: Context, intent: Intent) {
    if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
      BillReminderScheduler.rescheduleAllFromPrefs(context)
    }
  }
}
