package com.example.nexo_app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat

class NotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val title = intent.getStringExtra("title") ?: "Nexo"
        val body = intent.getStringExtra("body") ?: "Lembrete agendado"
        val id = intent.getIntExtra("id", 1001)

        showNotification(context, id, title, body)
    }

    companion object {
        private const val CHANNEL_ID = "nexo_reminders"

        fun showNotification(context: Context, id: Int, title: String, body: String) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Lembretes Nexo",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Notificações de agenda, tarefas e vencimentos"
                    enableVibration(true)
                }
                manager.createNotificationChannel(channel)
            }

            val notification = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setAutoCancel(true)
                .build()

            manager.notify(id, notification)
        }
    }
}
