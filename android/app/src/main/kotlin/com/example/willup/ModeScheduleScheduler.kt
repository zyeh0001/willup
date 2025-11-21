package com.example.willup

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Calendar
import kotlin.math.abs

data class ModeSchedulePayload(
    val modeId: String,
    val modeName: String,
    val body: String,
    val triggerAtMillis: Long,
    val hour: Int,
    val minute: Int,
    val days: List<Int>,
    val daily: Boolean,
) {
    companion object {
        const val EXTRA_MODE_ID = "mode_id"
        private const val EXTRA_MODE_NAME = "mode_name"
        private const val EXTRA_BODY = "body"
        private const val EXTRA_TRIGGER = "trigger_at"
        private const val EXTRA_HOUR = "hour"
        private const val EXTRA_MINUTE = "minute"
        private const val EXTRA_DAYS = "days"
        private const val EXTRA_DAILY = "daily"

        fun fromIntent(intent: Intent?): ModeSchedulePayload? {
            intent ?: return null
            val modeId = intent.getStringExtra(EXTRA_MODE_ID) ?: return null
            val modeName = intent.getStringExtra(EXTRA_MODE_NAME) ?: ""
            val body = intent.getStringExtra(EXTRA_BODY) ?: ""
            val triggerAt = intent.getLongExtra(EXTRA_TRIGGER, 0L)
            val hour = intent.getIntExtra(EXTRA_HOUR, -1)
            val minute = intent.getIntExtra(EXTRA_MINUTE, -1)
            val days = intent.getIntegerArrayListExtra(EXTRA_DAYS) ?: arrayListOf()
            val daily = intent.getBooleanExtra(EXTRA_DAILY, false)
            if (hour < 0 || minute < 0) {
                return null
            }
            return ModeSchedulePayload(
                modeId,
                modeName,
                body,
                triggerAt,
                hour,
                minute,
                days,
                daily,
            )
        }
    }

    fun toIntent(context: Context, action: String): Intent {
        return Intent(context, ModeScheduleReceiver::class.java).apply {
            this.action = action
            putExtra(EXTRA_MODE_ID, modeId)
            putExtra(EXTRA_MODE_NAME, modeName)
            putExtra(EXTRA_BODY, body)
            putExtra(EXTRA_TRIGGER, triggerAtMillis)
            putExtra(EXTRA_HOUR, hour)
            putExtra(EXTRA_MINUTE, minute)
            putIntegerArrayListExtra(EXTRA_DAYS, ArrayList(days))
            putExtra(EXTRA_DAILY, daily)
        }
    }

    fun nextTriggerAfter(nowMillis: Long): Long? {
        val baseDays =
            if (daily || days.isEmpty()) listOf(0, 1, 2, 3, 4, 5, 6) else days
        for (offset in 0..7) {
            val candidate = Calendar.getInstance().apply {
                timeInMillis = nowMillis
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                add(Calendar.DAY_OF_YEAR, offset)
            }
            val weekday = (candidate.get(Calendar.DAY_OF_WEEK) + 6) % 7
            if (!baseDays.contains(weekday)) {
                continue
            }
            if (candidate.timeInMillis <= nowMillis) {
                continue
            }
            return candidate.timeInMillis
        }
        return null
    }
}

class ModeScheduleScheduler(private val context: Context) {
    companion object {
        const val CHANNEL_NAME = "com.willup.app/mode_schedule"
        const val ACTION_TRIGGER = "com.example.willup.MODE_SCHEDULE_TRIGGER"
        const val ACTION_SKIP = "com.example.willup.MODE_SCHEDULE_SKIP"
        private const val TAG = "ModeScheduleScheduler"
        private const val REQUEST_OFFSET = 900000

        fun requestCode(modeId: String): Int = REQUEST_OFFSET + abs(modeId.hashCode())

        fun notificationId(modeId: String): Int = requestCode(modeId)

        fun cancelNotification(context: Context, modeId: String) {
            val nm =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.cancel(notificationId(modeId))
        }
    }

    fun setupChannel(channel: MethodChannel) {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "scheduleConfirmation" -> {
                    val payload = payloadFromCall(call)
                    if (payload != null) {
                        schedule(payload)
                    } else {
                        Log.w(TAG, "Invalid payload for scheduleConfirmation")
                    }
                    result.success(null)
                }
                "cancelConfirmation" -> {
                    val modeId = call.argument<String>("modeId") ?: ""
                    cancel(modeId)
                    result.success(null)
                }
                "dismissConfirmationNotification" -> {
                    val modeId = call.argument<String>("modeId") ?: ""
                    cancelNotification(context, modeId)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun payloadFromCall(call: MethodCall): ModeSchedulePayload? {
        val modeId = call.argument<String>("modeId") ?: return null
        val triggerAt = (call.argument<Number>("triggerAtMillis") ?: 0L).toLong()
        val modeName = call.argument<String>("modeName") ?: ""
        val body = call.argument<String>("body") ?: ""
        val hour = call.argument<Int>("hour") ?: return null
        val minute = call.argument<Int>("minute") ?: return null
        val days = call.argument<List<Int>>("days") ?: emptyList()
        val daily = call.argument<Boolean>("daily") ?: false

        return ModeSchedulePayload(
            modeId = modeId,
            modeName = modeName,
            body = body,
            triggerAtMillis = triggerAt,
            hour = hour,
            minute = minute,
            days = days,
            daily = daily,
        )
    }

    fun schedule(payload: ModeSchedulePayload) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            ?: run {
                Log.w(TAG, "AlarmManager unavailable; cannot schedule mode ${payload.modeId}")
                return
            }

        val pendingIntent = PendingIntent.getBroadcast(
            context,
            requestCode(payload.modeId),
            payload.toIntent(context, ACTION_TRIGGER),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val triggerAt = payload.triggerAtMillis.coerceAtLeast(System.currentTimeMillis())

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarmManager.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerAt,
                pendingIntent,
            )
        } else {
            alarmManager.setExact(
                AlarmManager.RTC_WAKEUP,
                triggerAt,
                pendingIntent,
            )
        }
        Log.d(TAG, "Scheduled mode ${payload.modeId} at $triggerAt")
    }

    fun scheduleNext(payload: ModeSchedulePayload, nowMillis: Long) {
        val nextAt = payload.nextTriggerAfter(nowMillis) ?: return
        schedule(payload.copy(triggerAtMillis = nextAt))
    }

    fun cancel(modeId: String) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            ?: return
        val intent = Intent(context, ModeScheduleReceiver::class.java).apply {
            action = ACTION_TRIGGER
            putExtra(ModeSchedulePayload.EXTRA_MODE_ID, modeId)
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            requestCode(modeId),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        alarmManager.cancel(pendingIntent)
        pendingIntent.cancel()
        Log.d(TAG, "Canceled schedule for $modeId")
    }
}
