package com.willup.app

import android.app.*
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import java.util.concurrent.TimeUnit
import kotlin.math.max

class AlarmReceiver : BroadcastReceiver() {
    companion object {
        const val CHANNEL_ID = "alarm_fullscreen_channel"
        const val NOTIFICATION_ID = 9999
        private val AUTO_DELAY_MS = TimeUnit.MINUTES.toMillis(5)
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
        // Use persisted delay count (survives process death) instead of Intent extra
        val delayCount = AlarmForegroundService.getDelayCount(context, alarmId)

        val missionAlarmId = AlarmForegroundService.getActiveMissionId(context)
        var missionConflict =
            missionAlarmId != -1 && missionAlarmId != alarmId
        val alarmActive = AlarmForegroundService.isAlarmActive(context)
        val persistedActiveId = AlarmForegroundService.getActiveAlarmId(context)
        val activeTimestamp = AlarmForegroundService.getActiveAlarmTimestamp(context)
        val activeAge =
            if (activeTimestamp > 0L) System.currentTimeMillis() - activeTimestamp else -1L

        // Check for snooze conflict
        val snoozeAlarmId = AlarmForegroundService.getSnoozeAlarmId(context)
        var snoozeConflict = snoozeAlarmId != -1 && snoozeAlarmId != alarmId

        Log.d(
            "AlarmReceiver",
            "Alarm trigger id=$alarmId alarmActive=$alarmActive persistedId=$persistedActiveId ageMs=$activeAge missionId=$missionAlarmId missionConflict=$missionConflict snoozeId=$snoozeAlarmId snoozeConflict=$snoozeConflict delayCount=$delayCount",
        )

        // Clear stale mission state if mission exists but no alarm is ringing
        if (missionConflict && !alarmActive) {
            Log.w(
                "AlarmReceiver",
                "Clearing stale mission state id=$missionAlarmId before ringing alarm $alarmId.",
            )
            AlarmForegroundService.clearActiveMission(context, missionAlarmId)
            missionConflict = false
        }

        // Clear stale snooze state if snooze exists but no alarm is active and no mission
        if (snoozeConflict && !alarmActive && !missionConflict) {
            // Don't clear snooze here - it's still valid even when alarm isn't ringing
            // Snooze state is only cleared when snooze times out (handled in getSnoozeAlarmId)
            Log.d(
                "AlarmReceiver",
                "Snooze active for alarm $snoozeAlarmId, delaying alarm $alarmId",
            )
        }

        if (alarmActive || missionConflict || snoozeConflict) {
            if (delayCount >= 2) {
                notifyMissedAlarm(context, alarmId, title)
                AlarmForegroundService.updateDelayQueueAvailableAt(
                    context,
                    System.currentTimeMillis(),
                )
                // Clear the delay count since we're giving up on this alarm
                AlarmForegroundService.clearDelayCount(context, alarmId)
                return
            }
            // Increment persisted delay count before scheduling retry
            AlarmForegroundService.incrementDelayCount(context, alarmId)
            delayAlarm(
                context,
                alarmId,
                title,
                body,
                soundType,
                soundUri,
                soundLoop,
                extraLoud,
                vibrationEnabled,
            )
            return
        }

        // Alarm is starting successfully - clear any delay count and snooze state
        AlarmForegroundService.clearDelayCount(context, alarmId)
        // Clear snooze state - if this alarm was snoozed, it's now ringing
        AlarmForegroundService.clearSnoozeActive(context, alarmId)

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

    private fun delayAlarm(
        context: Context,
        alarmId: Int,
        title: String,
        body: String,
        soundType: String,
        soundUri: String,
        soundLoop: Boolean,
        extraLoud: Boolean,
        vibrationEnabled: Boolean,
    ) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val now = System.currentTimeMillis()
        val queueAvailableAt = AlarmForegroundService.getDelayQueueAvailableAt(context)
        val scheduledTime = max(now + AUTO_DELAY_MS, queueAvailableAt)

        AlarmForegroundService.updateDelayQueueAvailableAt(
            context,
            scheduledTime + TimeUnit.SECONDS.toMillis(1),
        )

        // Note: delay_count is now persisted in SharedPrefs, not in Intent
        val delayIntent = Intent(context, AlarmReceiver::class.java).apply {
            putExtra("alarm_id", alarmId)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("sound_type", soundType)
            putExtra("sound_uri", soundUri)
            putExtra("sound_loop", soundLoop)
            putExtra("extra_loud", extraLoud)
            putExtra("vibration_enabled", vibrationEnabled)
        }

        val pendingIntent = PendingIntent.getBroadcast(
            context,
            alarmId,
            delayIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarmManager.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                scheduledTime,
                pendingIntent,
            )
        } else {
            alarmManager.setExact(
                AlarmManager.RTC_WAKEUP,
                scheduledTime,
                pendingIntent,
            )
        }

        Log.d(
            "AlarmReceiver",
            "Another alarm active; delaying alarm $alarmId until ${java.util.Date(scheduledTime)}",
        )
    }

    private fun notifyMissedAlarm(context: Context, alarmId: Int, title: String) {
        val notificationManager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val notification = NotificationCompat.Builder(
            context,
            CHANNEL_ID,
        )
            .setSmallIcon(android.R.drawable.ic_dialog_alert)
            .setContentTitle("Missed alarm")
            .setContentText("$title skipped because another alarm was active")
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setAutoCancel(true)
            .build()

        notificationManager.notify(10_000 + alarmId, notification)
        Log.d("AlarmReceiver", "Alarm $alarmId dismissed due to overlap")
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
