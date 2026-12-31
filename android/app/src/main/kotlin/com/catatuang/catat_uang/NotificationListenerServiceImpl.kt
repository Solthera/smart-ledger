package com.catatuang.catat_uang

import android.app.Notification
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject

class NotificationListenerServiceImpl : NotificationListenerService() {
  companion object {
    private const val PREFS_NAME = "catat_uang_pending_notifs"
    private const val KEY_QUEUE = "queue"
    private const val KEY_MONITORED = "monitored_packages"
    private const val KEY_GMAIL_BANK = "gmail_bank_capture"
    private const val GMAIL_PKG = "com.google.android.gm"
    private const val DEDUP_WINDOW_MS = 120_000L
    private val lock = Any()
    private val recentFingerprints = LinkedHashMap<String, Long>()

    var sink: ((Map<String, Any>) -> Unit)? = null

    val defaultPackages = setOf(
      "com.bca",                            // BCA mobile
      "com.bca.mybca.omni.android",         // myBCA
      "id.bmri.livin",                      // Mandiri Livin'
      "id.bni.wondr",                       // wondr by BNI
      "com.jago.digitalBanking",            // Bank Jago
      "id.co.bri.brimo",                    // BRImo
      "id.co.bankbkemobile.digitalbank",    // SeaBank
      "com.bsm.activity2",                  // BSI Mobile
      "com.bcadigital.blu",                 // blu by BCA Digital
      "com.gojek.gopay",                    // GoPay
      "id.co.ovo",                          // OVO
      "id.dana",                            // DANA
    )

    private val bankEmailKeywords = Regex(
      """(?i)\b(mandiri|livin|bni|wondr|jago|bca|mybca|bri|brimo|seabank|bsi|blu|gopay|ovo|dana)\b"""
    )

    private val transactionEmailKeywords = Regex(
      """(?i)\b(transaksi|transfer|pembayaran|qris|debit|kredit|mutasi|berhasil|diterima|menerima|terima|rp\.?\s?\d|idr\s?\d)\b"""
    )

    private fun isDuplicateRecent(fingerprint: String, nowMs: Long): Boolean {
      synchronized(lock) {
        val iterator = recentFingerprints.entries.iterator()
        while (iterator.hasNext()) {
          val entry = iterator.next()
          if (nowMs - entry.value > DEDUP_WINDOW_MS) {
            iterator.remove()
          }
        }
        val prev = recentFingerprints[fingerprint]
        if (prev != null && kotlin.math.abs(nowMs - prev) <= DEDUP_WINDOW_MS) {
          return true
        }
        recentFingerprints[fingerprint] = nowMs
        return false
      }
    }

    fun getMonitoredPackages(context: Context): Set<String> {
      val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
      val saved = prefs.getStringSet(KEY_MONITORED, null)
      return saved ?: defaultPackages
    }

    fun setMonitoredPackages(context: Context, packages: Set<String>) {
      val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
      prefs.edit().putStringSet(KEY_MONITORED, packages).apply()
    }

    fun isGmailBankCaptureEnabled(context: Context): Boolean {
      val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
      return prefs.getBoolean(KEY_GMAIL_BANK, true)
    }

    fun setGmailBankCaptureEnabled(context: Context, enabled: Boolean) {
      val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
      prefs.edit().putBoolean(KEY_GMAIL_BANK, enabled).apply()
    }

    fun isRelevantBankEmail(title: String, text: String): Boolean {
      val combined = "$title $text"
      return bankEmailKeywords.containsMatchIn(combined) &&
        transactionEmailKeywords.containsMatchIn(combined)
    }

    fun enqueuePending(context: Context, payload: Map<String, Any>) {
      synchronized(lock) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val arr = JSONArray(prefs.getString(KEY_QUEUE, "[]") ?: "[]")
        arr.put(JSONObject(payload))
        prefs.edit().putString(KEY_QUEUE, arr.toString()).apply()
      }
    }

    fun acknowledge(context: Context, id: String) {
      synchronized(lock) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val items = JSONArray(prefs.getString(KEY_QUEUE, "[]"))
        for (index in 0 until items.length()) {
          if (items.getJSONObject(index).getString("deliveryId") == id) {
            items.remove(index)
            prefs.edit().putString(KEY_QUEUE, items.toString()).apply()
            return
          }
        }
      }
    }

    fun readPending(context: Context): List<Map<String, Any>> {
      synchronized(lock) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_QUEUE, "[]") ?: "[]"
        if (raw == "[]") return emptyList()
        val arr = JSONArray(raw)
        val result = ArrayList<Map<String, Any>>(arr.length())
        for (i in 0 until arr.length()) {
          val obj = arr.getJSONObject(i)
          result.add(mapOf(
            "deliveryId" to obj.getString("deliveryId"),
            "packageName" to obj.optString("packageName", ""),
            "title" to obj.optString("title", ""),
            "text" to obj.optString("text", ""),
            "timestamp" to obj.optLong("timestamp", 0L),
          ))
        }
        return result
      }
    }
  }

  override fun onNotificationPosted(sbn: StatusBarNotification) {
    val notification = sbn.notification ?: return
    val flags = notification.flags
    if ((flags and Notification.FLAG_GROUP_SUMMARY) != 0) return
    if ((flags and Notification.FLAG_ONGOING_EVENT) != 0) return

    val pkg = sbn.packageName ?: return
    val isGmail = pkg == GMAIL_PKG
    val monitored = getMonitoredPackages(applicationContext)
    if (!isGmail && pkg !in monitored) return
    if (isGmail && !isGmailBankCaptureEnabled(applicationContext)) return

    val extras = notification.extras ?: return
    val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim() ?: ""
    val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim()
    val normalText = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim()
    val text = (if (!bigText.isNullOrBlank()) bigText else normalText) ?: ""
    if (title.isEmpty() && text.isEmpty()) return

    if (isGmail && !isRelevantBankEmail(title, text)) return

    if (Regex("""(?i)\b(OTP|one[- ]time (password|code)|kode (verifikasi|rahasia))\b""")
        .containsMatchIn("$title $text")) return

    val normalizedTitle = title.replace(Regex("""\s+"""), " ").trim().lowercase()
    val normalizedText = text.replace(Regex("""\s+"""), " ").trim().lowercase()
    val amountToken = Regex("""(?i)(?:rp\.?|idr)\s*([0-9][0-9.,]*)""")
      .find("$title $text")?.groupValues?.getOrNull(1)
      ?.replace(Regex("""[.,]\d{2}$"""), "")
      ?.replace(Regex("""[^0-9]"""), "") ?: ""

    val nowMs = if (sbn.postTime > 0L) sbn.postTime else System.currentTimeMillis()
    val contentFingerprint = "$pkg|$normalizedTitle|$normalizedText"
    if (isDuplicateRecent(contentFingerprint, nowMs)) return
    val keyFingerprint = if (amountToken.isNotEmpty()) {
      "key:${sbn.key}|$amountToken"
    } else {
      "key:${sbn.key}|${sbn.postTime}"
    }
    if (isDuplicateRecent(keyFingerprint, nowMs)) return

    val payload = mapOf<String, Any>(
      "deliveryId" to java.util.UUID.randomUUID().toString(),
      "packageName" to pkg,
      "title" to title,
      "text" to text,
      "timestamp" to nowMs,
    )
    enqueuePending(applicationContext, payload)
    sink?.invoke(payload)
  }
}
