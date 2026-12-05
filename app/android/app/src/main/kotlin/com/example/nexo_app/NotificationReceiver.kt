package com.example.nexo_app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import org.json.JSONObject

class NotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        if (action == Intent.ACTION_BOOT_COMPLETED || action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            reschedulePersistedAlarms(context)
            return
        }

        val title = intent.getStringExtra("title") ?: "Nexo"
        val body = intent.getStringExtra("body") ?: "Lembrete agendado"
        val id = intent.getIntExtra("id", 1001)

        removePersistedAlarm(context, id)
        showNotification(context, id, title, body)
    }

    companion object {
        private const val CHANNEL_ID = "nexo_reminders_v2"
        private const val ALARMS_PREFS = "nexo_alarms"

        fun showNotification(context: Context, id: Int, title: String, body: String) {
            val powerManager = context.getSystemService(Context.POWER_SERVICE) as PowerManager
            @Suppress("DEPRECATION")
            val wakeLock = powerManager.newWakeLock(
                PowerManager.SCREEN_BRIGHT_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP,
                "nexo:notification_wake"
            )
            try {
                wakeLock.acquire(3000L)
            } catch (_: Exception) {
            }

            val soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val audioAttrs = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Lembretes Nexo",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Notificações de agenda, tarefas e vencimentos"
                    enableVibration(true)
                    enableLights(true)
                    setSound(soundUri, audioAttrs)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                }
                manager.createNotificationChannel(channel)
            }

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val contentFlags = PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            val contentPendingIntent = PendingIntent.getActivity(context, id, launchIntent, contentFlags)

            val notification = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_REMINDER)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setSound(soundUri)
                .setDefaults(NotificationCompat.DEFAULT_ALL)
                .setContentIntent(contentPendingIntent)
                .setFullScreenIntent(contentPendingIntent, true)
                .setAutoCancel(true)
                .build()

            manager.notify(id, notification)
            try {
                if (wakeLock.isHeld) wakeLock.release()
            } catch (_: Exception) {
            }
        }

        fun scheduleAlarm(context: Context, id: Int, triggerAtMillis: Long, title: String, body: String) {
            val now = System.currentTimeMillis()
            if (triggerAtMillis <= now + 500L) {
                showNotification(context, id, title, body)
                return
            }

            persistAlarm(context, id, triggerAtMillis, title, body)

            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = Intent(context, NotificationReceiver::class.java).apply {
                putExtra("id", id)
                putExtra("title", title)
                putExtra("body", body)
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
            val pendingIntent = PendingIntent.getBroadcast(context, id, intent, flags)

            val showIntent = Intent(context, MainActivity::class.java)
            val showPendingIntent = PendingIntent.getActivity(context, id, showIntent, flags)

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                val alarmClockInfo = AlarmManager.AlarmClockInfo(triggerAtMillis, showPendingIntent)
                alarmManager.setAlarmClock(alarmClockInfo, pendingIntent)
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
            }
        }

        fun cancelAllAlarms(context: Context) {
            val prefs = context.getSharedPreferences(ALARMS_PREFS, Context.MODE_PRIVATE)
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val flags = PendingIntent.FLAG_NO_CREATE or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)

            for (key in prefs.all.keys) {
                val id = key.toIntOrNull() ?: continue
                val intent = Intent(context, NotificationReceiver::class.java)
                val existing = PendingIntent.getBroadcast(context, id, intent, flags)
                if (existing != null) {
                    alarmManager.cancel(existing)
                    existing.cancel()
                }
            }
            prefs.edit().clear().apply()
        }

        private fun persistAlarm(context: Context, id: Int, triggerAtMillis: Long, title: String, body: String) {
            val prefs = context.getSharedPreferences(ALARMS_PREFS, Context.MODE_PRIVATE)
            val json = JSONObject().apply {
                put("id", id)
                put("triggerAtMillis", triggerAtMillis)
                put("title", title)
                put("body", body)
            }.toString()
            prefs.edit().putString(id.toString(), json).apply()
        }

        private fun removePersistedAlarm(context: Context, id: Int) {
            val prefs = context.getSharedPreferences(ALARMS_PREFS, Context.MODE_PRIVATE)
            prefs.edit().remove(id.toString()).apply()
        }

        private fun reschedulePersistedAlarms(context: Context) {
            val prefs = context.getSharedPreferences(ALARMS_PREFS, Context.MODE_PRIVATE)
            val now = System.currentTimeMillis()
            val allEntries = prefs.all.toMap()
            for ((key, raw) in allEntries) {
                val jsonStr = raw as? String ?: continue
                try {
                    val obj = JSONObject(jsonStr)
                    val id = obj.getInt("id")
                    val triggerAt = obj.getLong("triggerAtMillis")
                    val title = obj.getString("title")
                    val body = obj.getString("body")
                    if (triggerAt > now) {
                        scheduleAlarm(context, id, triggerAt, title, body)
                    } else {
                        prefs.edit().remove(key).apply()
                    }
                } catch (_: Exception) {
                    prefs.edit().remove(key).apply()
                }
            }
        }
    }
}
