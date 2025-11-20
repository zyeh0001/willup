package com.example.willup

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationCompat

class ModeScheduleReceiver : BroadcastReceiver() {
    companion object {
        private const val CHANNEL_ID = "mode_schedule_channel"
    }

    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action
        val payload = ModeSchedulePayload.fromIntent(intent) ?: return

        if (action == ModeScheduleScheduler.ACTION_SKIP) {
            cancelNotification(context, payload)
            return
        }

        // Always schedule the next occurrence as soon as this one fires.
        ModeScheduleScheduler(context).scheduleNext(payload, System.currentTimeMillis())

        postNotification(context, payload)
        launchConfirmationWindow(context, payload, autoStart = false)
    }

    private fun postNotification(context: Context, payload: ModeSchedulePayload) {
        createNotificationChannel(context)
        val notificationManager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val startIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("route", buildRoute(payload, autoStart = true))
        }

        val contentIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("route", buildRoute(payload, autoStart = false))
        }

        val skipIntent =
            payload.toIntent(context, ModeScheduleScheduler.ACTION_SKIP)

        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val requestCode = ModeScheduleScheduler.requestCode(payload.modeId)

        val startPendingIntent = PendingIntent.getActivity(
            context,
            requestCode + 1,
            startIntent,
            flags,
        )

        val contentPendingIntent = PendingIntent.getActivity(
            context,
            requestCode + 2,
            contentIntent,
            flags,
        )

        val skipPendingIntent = PendingIntent.getBroadcast(
            context,
            requestCode + 3,
            skipIntent,
            flags,
        )

        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(
                if (payload.modeName.isBlank()) {
                    context.getString(R.string.mode_reminder_title)
                } else {
                    payload.modeName
                },
            )
            .setContentText(payload.body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(payload.body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(contentPendingIntent)
            .addAction(
                0,
                context.getString(R.string.mode_skip_action),
                skipPendingIntent,
            )
            .addAction(
                0,
                context.getString(R.string.mode_start_action),
                startPendingIntent,
            )
            .build()

        notificationManager.notify(
            ModeScheduleScheduler.notificationId(payload.modeId),
            notification,
        )
    }

    private fun createNotificationChannel(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                context.getString(R.string.mode_schedule_channel_name),
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description =
                    context.getString(R.string.mode_schedule_channel_desc)
            }
            val nm =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.createNotificationChannel(channel)
        }
    }

    private fun launchConfirmationWindow(
        context: Context,
        payload: ModeSchedulePayload,
        autoStart: Boolean,
    ) {
        val activityIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("route", buildRoute(payload, autoStart))
        }
        context.startActivity(activityIntent)
    }

    private fun buildRoute(
        payload: ModeSchedulePayload,
        autoStart: Boolean,
    ): String {
        val builder = Uri.Builder()
            .path("/modes/confirm-start")
            .appendQueryParameter("modeId", payload.modeId)
            .appendQueryParameter("source", "schedule")
        if (autoStart) {
            builder.appendQueryParameter("autoStart", "true")
        }
        return builder.build().toString()
    }

    private fun cancelNotification(context: Context, payload: ModeSchedulePayload) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(ModeScheduleScheduler.notificationId(payload.modeId))
    }
}
