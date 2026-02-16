package com.willup.app.appblocker

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import android.net.Uri
import com.willup.app.MainActivity
import com.willup.app.R
import android.content.pm.ServiceInfo
import org.json.JSONObject

class AppBlockerForegroundService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    private var notificationTitle: String = DEFAULT_NOTIFICATION_TITLE
    private var strictModeEnabled: Boolean = false

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()

        // CRITICAL: Call startForeground() immediately to avoid crash
        // On Android 8+, we MUST call startForeground() within 5 seconds of startForegroundService()
        // even if we're going to stop immediately afterward
        val tempNotification = buildNotification(
            modeId = null,
            modeName = "Starting session...",
            title = "Session active",
            strictMode = false
        )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            startForeground(
                NOTIFICATION_ID,
                tempNotification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
            )
        } else {
            startForeground(NOTIFICATION_ID, tempNotification)
        }

        // Now check if we should actually be running - if no valid session, stop immediately
        // This prevents spurious notifications when service is restarted without an active session
        if (!hasValidSession(this)) {
            Log.d(TAG, "onCreate: No valid session found, stopping service after startForeground")
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
            ACTION_USER_STOP -> {
                AppBlockerPlugin.handleStopFromForeground()
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
            ACTION_START -> {
                val modeId = intent?.getStringExtra(EXTRA_MODE_ID)
                val modeName = intent?.getStringExtra(EXTRA_MODE_NAME) ?: "Focus mode"
                notificationTitle =
                    intent?.getStringExtra(EXTRA_NOTIFICATION_TITLE) ?: DEFAULT_NOTIFICATION_TITLE
                strictModeEnabled = intent?.getBooleanExtra(EXTRA_STRICT_MODE, false) ?: false
                val notification = buildNotification(
                    modeId,
                    modeName,
                    notificationTitle,
                    strictModeEnabled,
                )
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    startForeground(
                        NOTIFICATION_ID,
                        notification,
                        ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
                    )
                } else {
                    startForeground(NOTIFICATION_ID, notification)
                }
            }
        }
        return START_NOT_STICKY
    }

    private fun buildNotification(
        modeId: String?,
        modeName: String,
        title: String,
        strictMode: Boolean,
    ): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            val encodedModeId = modeId?.let(Uri::encode)
            val sessionRoute = if (encodedModeId.isNullOrEmpty()) {
                "/modes/session?source=resume"
            } else {
                "/modes/session?modeId=$encodedModeId&source=resume"
            }
            putExtra("route", sessionRoute)
        }

        val openPending = PendingIntent.getActivity(
            this,
            0,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or pendingIntentFlags()
        )

        val stopIntent = Intent(this, AppBlockerForegroundService::class.java).apply {
            action = ACTION_USER_STOP
            putExtra(EXTRA_MODE_ID, modeId)
        }
        val stopPending = PendingIntent.getService(
            this,
            1,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or pendingIntentFlags()
        )

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(title)
            .setContentText(modeName)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setOngoing(true)
            .setContentIntent(openPending)
            .addAction(android.R.drawable.ic_menu_view, "Open Session", openPending)
        if (!strictMode) {
            builder.addAction(
                android.R.drawable.ic_menu_close_clear_cancel,
                "Stop",
                stopPending,
            )
        }
        return builder.build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        val channel = NotificationChannel(
            CHANNEL_ID,
            "App Blocker",
            NotificationManager.IMPORTANCE_LOW,
        )
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.createNotificationChannel(channel)
    }

    private fun pendingIntentFlags(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_IMMUTABLE
        } else {
            0
        }
    }

    companion object {
        private const val TAG = "AppBlockerFgService"
        private const val CHANNEL_ID = "app_blocker_channel"
        private const val NOTIFICATION_ID = 2010
        private const val FLUTTER_PREFS_NAME = "FlutterSharedPreferences"
        private const val SESSION_KEY = "flutter.active_mode_session"
        const val ACTION_START = "com.willup.appblocker.ACTION_START"
        const val ACTION_STOP = "com.willup.appblocker.ACTION_STOP"
        const val ACTION_USER_STOP = "com.willup.appblocker.ACTION_USER_STOP"
        const val EXTRA_MODE_ID = "extra_mode_id"
        const val EXTRA_MODE_NAME = "extra_mode_name"
        private const val EXTRA_NOTIFICATION_TITLE = "extra_notification_title"
        private const val EXTRA_STRICT_MODE = "extra_strict_mode"
        private const val DEFAULT_NOTIFICATION_TITLE = "Session active"

        /**
         * Check if there's a valid (non-expired) mode session stored in SharedPreferences.
         * This is called before showing the foreground notification to avoid spurious
         * "Session active" notifications when no session is actually running.
         */
        fun hasValidSession(context: Context): Boolean {
            try {
                val prefs = context.getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)
                val sessionJson = prefs.getString(SESSION_KEY, null)

                if (sessionJson.isNullOrEmpty()) {
                    Log.d(TAG, "hasValidSession: No session stored")
                    return false
                }

                val session = JSONObject(sessionJson)
                val modeId = session.optString("modeId", "")
                if (modeId.isEmpty()) {
                    Log.d(TAG, "hasValidSession: Session has no modeId")
                    clearStaleSession(context)
                    return false
                }

                // Check if session is expired
                val startedAtStr = session.optString("startedAt", "")
                val durationMs = session.optLong("durationMs", 0)
                val pausedAt = session.optString("pausedAt", "")
                val pausedRemainingMs = session.optLong("pausedRemainingMs", -1)

                if (startedAtStr.isEmpty() || durationMs <= 0) {
                    Log.d(TAG, "hasValidSession: Invalid session data (startedAt=$startedAtStr, durationMs=$durationMs)")
                    clearStaleSession(context)
                    return false
                }

                // If paused, check pausedRemaining
                if (pausedAt.isNotEmpty() && pausedRemainingMs >= 0) {
                    val isValid = pausedRemainingMs > 0
                    Log.d(TAG, "hasValidSession: Paused session, remaining=${pausedRemainingMs}ms, valid=$isValid")
                    if (!isValid) {
                        clearStaleSession(context)
                    }
                    return isValid
                }

                // Calculate if session has expired
                val startedAt = java.time.Instant.parse(startedAtStr)
                val endsAt = startedAt.plusMillis(durationMs)
                val now = java.time.Instant.now()
                val isValid = now.isBefore(endsAt)

                Log.d(TAG, "hasValidSession: Session started=$startedAtStr, duration=${durationMs}ms, expired=${!isValid}")

                if (!isValid) {
                    clearStaleSession(context)
                }

                return isValid
            } catch (e: Exception) {
                Log.e(TAG, "hasValidSession: Error parsing session", e)
                clearStaleSession(context)
                return false
            }
        }

        /**
         * Clear stale session data from SharedPreferences.
         */
        fun clearStaleSession(context: Context) {
            try {
                val prefs = context.getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)
                prefs.edit().remove(SESSION_KEY).apply()
                Log.d(TAG, "clearStaleSession: Cleared stale session data")
            } catch (e: Exception) {
                Log.e(TAG, "clearStaleSession: Error clearing session", e)
            }
        }

        fun start(
            context: Context,
            modeId: String?,
            modeName: String?,
            notificationTitle: String? = null,
            strictMode: Boolean = false,
        ) {
            val intent = Intent(context, AppBlockerForegroundService::class.java).apply {
                action = ACTION_START
                putExtra(EXTRA_MODE_ID, modeId)
                putExtra(EXTRA_MODE_NAME, modeName)
                putExtra(EXTRA_NOTIFICATION_TITLE, notificationTitle ?: DEFAULT_NOTIFICATION_TITLE)
                putExtra(EXTRA_STRICT_MODE, strictMode)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            val intent = Intent(context, AppBlockerForegroundService::class.java).apply {
                action = ACTION_STOP
            }
            context.startService(intent)
        }
    }
}
