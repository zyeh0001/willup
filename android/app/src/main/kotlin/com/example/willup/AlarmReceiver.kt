package com.example.willup

import android.app.*
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat

class AlarmReceiver : BroadcastReceiver() {
    companion object {
        const val CHANNEL_ID = "alarm_fullscreen_channel"
        const val NOTIFICATION_ID = 9999
    }

    override fun onReceive(context: Context, intent: Intent) {
        Log.d("AlarmReceiver", "Alarm received!")

        val alarmId = intent.getIntExtra("alarm_id", 0)
        val title = intent.getStringExtra("title") ?: "WillUp Alarm"
        val body = intent.getStringExtra("body") ?: "Time to wake up!"
        val soundType = intent.getStringExtra("sound_type") ?: "systemRingtone"
        val soundUri = intent.getStringExtra("sound_uri") ?: "default"
        val soundLoop = intent.getBooleanExtra("sound_loop", true)
        val extraLoud = intent.getBooleanExtra("extra_loud", false)
        val vibrationEnabled = intent.getBooleanExtra("vibration_enabled", true)

        // Start foreground service FIRST (required for background restrictions)
        val serviceIntent = Intent(context, AlarmForegroundService::class.java).apply {
            putExtra("alarm_id", alarmId)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("sound_type", soundType)
            putExtra("sound_uri", soundUri)
            putExtra("sound_loop", soundLoop)
            putExtra("extra_loud", extraLoud)
            putExtra("vibration_enabled", vibrationEnabled)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }

        // Post full-screen notification (this CAN launch from background on Android 10+)
        postFullScreenNotification(context, title, body, alarmId)

        Log.d("AlarmReceiver", "Service started and full-screen notification posted")
    }

    private fun postFullScreenNotification(context: Context, title: String, body: String, alarmId: Int) {
        // Create notification channel with max importance
        createNotificationChannel(context)

        // Create full-screen intent
        val fullScreenIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_NO_USER_ACTION or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("alarm_id", alarmId)
            putExtra("route", "/alarm-ringing")
        }

        val fullScreenPendingIntent = PendingIntent.getActivity(
            context,
            alarmId,
            fullScreenIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // Build notification with full-screen intent
        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setFullScreenIntent(fullScreenPendingIntent, true) // true = launch immediately
            .setAutoCancel(false)
            .setOngoing(true)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .build()

        val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        notificationManager.notify(NOTIFICATION_ID, notification)

        Log.d("AlarmReceiver", "Full-screen notification posted for background launch")
    }

    private fun createNotificationChannel(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Alarm Full-Screen Alerts",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Full-screen alarm notifications that launch automatically"
                setBypassDnd(true)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                enableVibration(false) // Service handles vibration
                setSound(null, null) // Service handles sound
            }

            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.createNotificationChannel(channel)
        }
    }
}
