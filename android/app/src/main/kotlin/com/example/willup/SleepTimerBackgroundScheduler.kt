package com.example.willup

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.util.Log
import io.flutter.plugin.common.MethodChannel

/**
 * Handles scheduling and canceling sleep timer completion using AlarmManager.
 *
 * This survives app kill and triggers [SleepTimerCompletionReceiver] when the timer ends.
 */
class SleepTimerBackgroundScheduler(private val context: Context) {
    companion object {
        private const val TAG = "SleepTimerScheduler"
        private const val REQUEST_CODE = 20240531
    }

    fun setupChannel(channel: MethodChannel) {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "scheduleCompletion" -> {
                    val endTimeMillis = (call.argument<Number>("endTimeMillis")
                        ?: 0L).toLong()
                    scheduleCompletion(endTimeMillis)
                    result.success(null)
                }
                "cancelCompletion" -> {
                    cancelCompletion()
                    result.success(null)
                }
                "isCompletionScheduled" -> {
                    result.success(isCompletionScheduled())
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun scheduleCompletion(endTimeMillis: Long) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            ?: run {
                Log.w(TAG, "AlarmManager not available")
                return
            }

        val pendingIntent = pendingIntent(
            context,
            PendingIntent.FLAG_CANCEL_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // On Android 12+ exact alarms can be blocked; fallback to setAlarmClock to ensure delivery.
        val canScheduleExact = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S) {
            alarmManager.canScheduleExactAlarms()
        } else {
            true
        }

        if (canScheduleExact) {
            alarmManager.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                endTimeMillis,
                pendingIntent
            )
            Log.i(TAG, "Scheduled sleep timer completion (exact) at $endTimeMillis")
        } else {
            val info = AlarmManager.AlarmClockInfo(endTimeMillis, pendingIntent)
            alarmManager.setAlarmClock(info, pendingIntent)
            Log.i(TAG, "Scheduled sleep timer completion via AlarmClock at $endTimeMillis")
        }
        Log.i(TAG, "Scheduled sleep timer completion at $endTimeMillis")
    }

    private fun cancelCompletion() {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            ?: return

        val pendingIntent = pendingIntent(
            context,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        alarmManager.cancel(pendingIntent)
        pendingIntent.cancel()
        Log.i(TAG, "Canceled scheduled sleep timer completion")
    }

    private fun isCompletionScheduled(): Boolean {
        val pending = PendingIntent.getBroadcast(
            context,
            REQUEST_CODE,
            Intent(context, SleepTimerCompletionReceiver::class.java),
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        )
        return pending != null
    }

    private fun pendingIntent(context: Context, flags: Int): PendingIntent {
        val intent = Intent(context, SleepTimerCompletionReceiver::class.java).apply {
            action = "com.example.willup.SLEEP_TIMER_COMPLETE"
        }
        return PendingIntent.getBroadcast(
            context,
            REQUEST_CODE,
            intent,
            flags or PendingIntent.FLAG_IMMUTABLE
        )
    }
}
