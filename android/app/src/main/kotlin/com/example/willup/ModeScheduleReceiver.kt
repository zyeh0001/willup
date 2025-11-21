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
import org.json.JSONObject
import java.time.Instant
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.format.DateTimeFormatter

class ModeScheduleReceiver : BroadcastReceiver() {
    companion object {
        private const val CHANNEL_ID = "mode_schedule_channel"
    }

    private enum class ConflictType { NONE, NON_STRICT, STRICT }

    private data class ActiveSessionSnapshot(
        val modeId: String,
        val strictMode: Boolean,
    )

    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action
        val payload = ModeSchedulePayload.fromIntent(intent) ?: return

        if (action == ModeScheduleScheduler.ACTION_SKIP) {
            ModeScheduleScheduler.cancelNotification(context, payload.modeId)
            ModeScheduleScheduler(context).scheduleNext(payload, System.currentTimeMillis())
            return
        }

        val activeSnapshot = loadActiveSession(context)
        val conflictType = when {
            activeSnapshot == null -> ConflictType.NONE
            activeSnapshot.strictMode -> ConflictType.STRICT
            else -> ConflictType.NON_STRICT
        }

        // Always schedule the next occurrence as soon as this one fires.
        ModeScheduleScheduler(context).scheduleNext(payload, System.currentTimeMillis())

        postNotification(
            context = context,
            payload = payload,
            conflictType = conflictType,
            activeModeId = activeSnapshot?.modeId,
        )
        launchConfirmationWindow(
            context = context,
            payload = payload,
            autoStart = false,
            conflictType = conflictType,
            activeModeId = activeSnapshot?.modeId,
            skipOnly = false,
        )
    }

    private fun postNotification(
        context: Context,
        payload: ModeSchedulePayload,
        conflictType: ConflictType,
        activeModeId: String?,
    ) {
        createNotificationChannel(context)
        val notificationManager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val conflictArg = conflictType.asQueryArg()

        val startIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP,
            )
            putExtra(
                "route",
                buildRoute(
                    payload = payload,
                    autoStart = true,
                    conflict = conflictArg,
                    activeModeId = activeModeId,
                    skipOnly = false,
                ),
            )
            putExtra("mode_notification_id", ModeScheduleScheduler.notificationId(payload.modeId))
        }

        val contentIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP,
            )
            putExtra(
                "route",
                buildRoute(
                    payload = payload,
                    autoStart = false,
                    conflict = conflictArg,
                    activeModeId = activeModeId,
                    skipOnly = false,
                ),
            )
            putExtra("mode_notification_id", ModeScheduleScheduler.notificationId(payload.modeId))
        }

        val skipIntent =
            payload.toIntent(context, ModeScheduleScheduler.ACTION_SKIP)

        val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val requestCode = ModeScheduleScheduler.requestCode(payload.modeId)

        val contentPendingIntent = PendingIntent.getActivity(
            context,
            requestCode + 2,
            contentIntent,
            pendingFlags,
        )

        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(
                if (payload.modeName.isBlank()) {
                    context.getString(R.string.mode_reminder_title)
                } else {
                    payload.modeName
                },
            )
            .setContentText(conflictBody(context, conflictType, payload.body))
            .setStyle(
                NotificationCompat.BigTextStyle().bigText(
                    conflictBody(context, conflictType, payload.body),
                ),
            )
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(contentPendingIntent)

        if (conflictType == ConflictType.STRICT) {
            val okIntent = Intent(context, MainActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP,
                )
                putExtra(
                    "route",
                    buildRoute(
                        payload = payload,
                        autoStart = false,
                        conflict = conflictArg,
                        activeModeId = activeModeId,
                        skipOnly = true,
                    ),
                )
            }
            val okPendingIntent = PendingIntent.getActivity(
                context,
                requestCode + 4,
                okIntent,
                pendingFlags,
            )
            builder.addAction(
                0,
                context.getString(R.string.mode_ok_action),
                okPendingIntent,
            )
        } else {
            val startPendingIntent = PendingIntent.getActivity(
                context,
                requestCode + 1,
                startIntent,
                pendingFlags,
            )
            val skipPendingIntent = PendingIntent.getBroadcast(
                context,
                requestCode + 3,
                skipIntent,
                pendingFlags,
            )
            builder.addAction(
                0,
                context.getString(R.string.mode_skip_action),
                skipPendingIntent,
            )
            val startLabel = if (conflictType == ConflictType.NON_STRICT) {
                R.string.mode_switch_action
            } else {
                R.string.mode_start_action
            }
            builder.addAction(
                0,
                context.getString(startLabel),
                startPendingIntent,
            )
        }

        notificationManager.notify(
            ModeScheduleScheduler.notificationId(payload.modeId),
            builder.build(),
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
        conflictType: ConflictType,
        activeModeId: String?,
        skipOnly: Boolean,
    ) {
        val activityIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(
                "route",
                buildRoute(
                    payload = payload,
                    autoStart = autoStart,
                    conflict = conflictType.asQueryArg(),
                    activeModeId = activeModeId,
                    skipOnly = skipOnly,
                ),
            )
        }
        context.startActivity(activityIntent)
    }

    private fun buildRoute(
        payload: ModeSchedulePayload,
        autoStart: Boolean,
        conflict: String?,
        activeModeId: String?,
        skipOnly: Boolean,
    ): String {
        val builder = Uri.Builder()
            .path("/modes/confirm-start")
            .appendQueryParameter("modeId", payload.modeId)
            .appendQueryParameter("source", "schedule")
        if (autoStart) {
            builder.appendQueryParameter("autoStart", "true")
        }
        if (!conflict.isNullOrBlank() && conflict != "none") {
            builder.appendQueryParameter("conflict", conflict)
        }
        if (!activeModeId.isNullOrBlank()) {
            builder.appendQueryParameter("activeModeId", activeModeId)
        }
        if (skipOnly) {
            builder.appendQueryParameter("skipOnly", "true")
        }
        return builder.build().toString()
    }

    private fun conflictBody(
        context: Context,
        conflictType: ConflictType,
        defaultBody: String,
    ): String {
        return when (conflictType) {
            ConflictType.NON_STRICT ->
                context.getString(R.string.mode_conflict_running_body)
            ConflictType.STRICT ->
                context.getString(R.string.mode_conflict_strict_body)
            ConflictType.NONE -> defaultBody
        }
    }

    private fun loadActiveSession(context: Context): ActiveSessionSnapshot? {
        return try {
            // Flutter SharedPreferences stores entries with "flutter." prefix.
            val prefs =
                context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val raw = prefs.getString("flutter.active_mode_session", null)
            if (raw.isNullOrEmpty()) return null
            val json = JSONObject(raw)
            val modeId = json.optString("modeId", "")
            if (modeId.isEmpty()) return null
            val startedAtRaw = json.optString("startedAt", "")
            if (startedAtRaw.isEmpty()) return null
            val startedAt = parseIsoLocal(startedAtRaw) ?: return null
            val durationMs = json.optLong("durationMs", 0L)
            val endsAt = startedAt + durationMs
            if (endsAt <= System.currentTimeMillis()) return null
            ActiveSessionSnapshot(
                modeId = modeId,
                strictMode = json.optBoolean("strictMode", false),
            )
        } catch (e: Exception) {
            null
        }
    }

    private fun parseIsoLocal(value: String): Long? {
        return try {
            // Dart toIso8601String() omits timezone for local times; treat as local.
            val localTime =
                LocalDateTime.parse(value, DateTimeFormatter.ISO_LOCAL_DATE_TIME)
            val instant = localTime.atZone(ZoneId.systemDefault()).toInstant()
            instant.toEpochMilli()
        } catch (e: Exception) {
            try {
                Instant.parse(value).toEpochMilli()
            } catch (ignored: Exception) {
                null
            }
        }
    }

    private fun ConflictType.asQueryArg(): String? {
        return when (this) {
            ConflictType.NON_STRICT -> "nonStrict"
            ConflictType.STRICT -> "strict"
            ConflictType.NONE -> null
        }
    }
}
