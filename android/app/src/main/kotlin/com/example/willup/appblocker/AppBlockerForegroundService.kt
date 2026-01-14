package com.example.willup.appblocker

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import android.net.Uri
import com.example.willup.MainActivity
import com.example.willup.R
import android.content.pm.ServiceInfo

class AppBlockerForegroundService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    private var notificationTitle: String = DEFAULT_NOTIFICATION_TITLE
    private var strictModeEnabled: Boolean = false

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()

        // CRITICAL: Call startForeground() immediately to avoid crash
        // We'll update the notification later in onStartCommand with actual details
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
        return START_STICKY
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
        private const val CHANNEL_ID = "app_blocker_channel"
        private const val NOTIFICATION_ID = 2010
        const val ACTION_START = "com.willup.appblocker.ACTION_START"
        const val ACTION_STOP = "com.willup.appblocker.ACTION_STOP"
        const val ACTION_USER_STOP = "com.willup.appblocker.ACTION_USER_STOP"
        const val EXTRA_MODE_ID = "extra_mode_id"
        const val EXTRA_MODE_NAME = "extra_mode_name"
        private const val EXTRA_NOTIFICATION_TITLE = "extra_notification_title"
        private const val EXTRA_STRICT_MODE = "extra_strict_mode"
        private const val DEFAULT_NOTIFICATION_TITLE = "Session active"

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
