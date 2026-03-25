package com.willup.app

import android.app.*
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder
import android.os.VibrationEffect
import android.os.Vibrator
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import java.util.concurrent.TimeUnit

class AlarmForegroundService : Service() {
    private var mediaPlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var alarmId: Int = 0
    private var handler: android.os.Handler? = null
    private var relaunchRunnable: Runnable? = null
    private var relaunchAttempts = 0
    private var audioManager: android.media.AudioManager? = null
    private var originalAlarmVolume: Int = -1

    companion object {
        const val CHANNEL_ID = "alarm_channel"
        const val NOTIFICATION_ID = 1001
        const val ACTION_STOP_ALARM = "com.willup.app.STOP_ALARM"
        const val ACTION_APP_IN_BACKGROUND = "com.willup.app.APP_IN_BACKGROUND"
        const val ACTION_APP_IN_FOREGROUND = "com.willup.app.APP_IN_FOREGROUND"

        private const val PREFS_NAME = "alarm_state"
        private const val KEY_ACTIVE_ALARM_ID = "active_alarm_id"
        private const val KEY_ALARM_TIMESTAMP = "alarm_timestamp"
        private const val KEY_DELAY_QUEUE_AVAILABLE_AT = "delay_queue_available_at"
        private const val KEY_ACTIVE_MISSION_ALARM_ID = "active_mission_alarm_id"
        private const val KEY_ACTIVE_MISSION_UUID = "active_mission_uuid"
        private const val KEY_ACTIVE_MISSION_TIMESTAMP = "active_mission_timestamp"
        private const val KEY_DELAY_COUNT_PREFIX = "delay_count_"
        // Snooze state keys
        private const val KEY_ACTIVE_SNOOZE_ALARM_ID = "active_snooze_alarm_id"
        private const val KEY_ACTIVE_SNOOZE_UUID = "active_snooze_uuid"
        private const val KEY_ACTIVE_SNOOZE_TIMESTAMP = "active_snooze_timestamp"
        private const val KEY_SNOOZE_END_TIME = "snooze_end_time"

        private const val MAX_RELAUNCH_ATTEMPTS = 3
        private const val RELAUNCH_DELAY_MS = 12000L // 12 seconds
        private val STALE_ALARM_TIMEOUT_MS = TimeUnit.MINUTES.toMillis(15)
        private val STALE_MISSION_TIMEOUT_MS = TimeUnit.MINUTES.toMillis(15)
        private val STALE_SNOOZE_TIMEOUT_MS = TimeUnit.MINUTES.toMillis(15)

        fun isAlarmActive(context: Context): Boolean {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val activeId = prefs.getInt(KEY_ACTIVE_ALARM_ID, -1)
            if (activeId == -1) {
                Log.d("AlarmForegroundService", "isAlarmActive -> false (no persisted alarm)")
                return false
            }

            val timestamp = prefs.getLong(KEY_ALARM_TIMESTAMP, 0L)
            if (timestamp > 0) {
                val age = System.currentTimeMillis() - timestamp
                if (age > STALE_ALARM_TIMEOUT_MS) {
                    Log.w(
                        "AlarmForegroundService",
                        "Detected stale alarm state id=$activeId age=${age}ms; clearing.",
                    )
                    clearPersistedAlarmState(context)
                    return false
                }
            }

            if (!isServiceRunning(context)) {
                // Alarm service crashed or was killed; drop stale flag so upcoming alarms can ring.
                Log.w(
                    "AlarmForegroundService",
                    "Detected stale active alarm state for id=$activeId; clearing persisted flag.",
                )
                clearPersistedAlarmState(context)
                return false
            }

            Log.d(
                "AlarmForegroundService",
                "isAlarmActive -> true (id=$activeId, age=${System.currentTimeMillis() - timestamp}ms)",
            )
            return true
        }

        fun getActiveAlarmId(context: Context): Int {
            // First check if alarm is truly active (not stale)
            // This ensures we don't return stale IDs from previous sessions
            if (!isAlarmActive(context)) {
                return -1
            }
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return prefs.getInt(KEY_ACTIVE_ALARM_ID, -1)
        }

        fun getActiveAlarmTimestamp(context: Context): Long {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return prefs.getLong(KEY_ALARM_TIMESTAMP, 0L)
        }

        fun getDelayQueueAvailableAt(context: Context): Long {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return prefs.getLong(KEY_DELAY_QUEUE_AVAILABLE_AT, System.currentTimeMillis())
        }

        fun updateDelayQueueAvailableAt(context: Context, timestamp: Long) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit().putLong(KEY_DELAY_QUEUE_AVAILABLE_AT, timestamp).apply()
        }

        fun setActiveMission(context: Context, alarmId: Int, alarmUuid: String? = null) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val editor = prefs.edit()
                .putInt(KEY_ACTIVE_MISSION_ALARM_ID, alarmId)
                .putLong(KEY_ACTIVE_MISSION_TIMESTAMP, System.currentTimeMillis())
            if (alarmUuid != null) {
                editor.putString(KEY_ACTIVE_MISSION_UUID, alarmUuid)
            }
            editor.apply()

            // Clear any lingering snooze state - mission takes priority over snooze
            clearSnoozeActive(context, alarmId)
        }

        fun clearActiveMission(context: Context, alarmId: Int? = null) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            if (alarmId == null) {
                prefs.edit()
                    .remove(KEY_ACTIVE_MISSION_ALARM_ID)
                    .remove(KEY_ACTIVE_MISSION_UUID)
                    .remove(KEY_ACTIVE_MISSION_TIMESTAMP)
                    .apply()
            } else {
                val current = prefs.getInt(KEY_ACTIVE_MISSION_ALARM_ID, -1)
                if (current == alarmId) {
                    prefs.edit()
                        .remove(KEY_ACTIVE_MISSION_ALARM_ID)
                        .remove(KEY_ACTIVE_MISSION_UUID)
                        .remove(KEY_ACTIVE_MISSION_TIMESTAMP)
                        .apply()
                }
            }
        }

        fun getActiveMissionId(context: Context): Int {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val missionId = prefs.getInt(KEY_ACTIVE_MISSION_ALARM_ID, -1)
            if (missionId == -1) {
                return -1
            }

            val timestamp = prefs.getLong(KEY_ACTIVE_MISSION_TIMESTAMP, 0L)
            if (timestamp <= 0L) {
                clearActiveMission(context, missionId)
                return -1
            }

            val age = System.currentTimeMillis() - timestamp
            if (age > STALE_MISSION_TIMEOUT_MS) {
                Log.w(
                    "AlarmForegroundService",
                    "Detected stale mission state id=$missionId age=${age}ms; clearing.",
                )
                clearActiveMission(context, missionId)
                return -1
            }

            return missionId
        }

        fun isMissionActive(context: Context): Boolean {
            return getActiveMissionId(context) != -1
        }

        fun getActiveMissionUuid(context: Context): String? {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            // First check if mission is still valid (not stale)
            if (getActiveMissionId(context) == -1) {
                return null
            }
            return prefs.getString(KEY_ACTIVE_MISSION_UUID, null)
        }

        // ============ Snooze State Methods ============

        /**
         * Set snooze state when user snoozes an alarm.
         * @param alarmId Native alarm ID (int)
         * @param alarmUuid Alarm UUID string
         * @param snoozeEndTime Timestamp when snooze will end (milliseconds)
         */
        fun setSnoozeActive(context: Context, alarmId: Int, alarmUuid: String, snoozeEndTime: Long) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putInt(KEY_ACTIVE_SNOOZE_ALARM_ID, alarmId)
                .putString(KEY_ACTIVE_SNOOZE_UUID, alarmUuid)
                .putLong(KEY_ACTIVE_SNOOZE_TIMESTAMP, System.currentTimeMillis())
                .putLong(KEY_SNOOZE_END_TIME, snoozeEndTime)
                .apply()
            Log.d("AlarmForegroundService", "Snooze set for alarm $alarmId until ${java.util.Date(snoozeEndTime)}")
        }

        /**
         * Clear snooze state. If alarmId is provided, only clears if it matches.
         */
        fun clearSnoozeActive(context: Context, alarmId: Int? = null) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            if (alarmId == null) {
                prefs.edit()
                    .remove(KEY_ACTIVE_SNOOZE_ALARM_ID)
                    .remove(KEY_ACTIVE_SNOOZE_UUID)
                    .remove(KEY_ACTIVE_SNOOZE_TIMESTAMP)
                    .remove(KEY_SNOOZE_END_TIME)
                    .apply()
                Log.d("AlarmForegroundService", "Snooze state cleared (all)")
            } else {
                val current = prefs.getInt(KEY_ACTIVE_SNOOZE_ALARM_ID, -1)
                if (current == alarmId) {
                    prefs.edit()
                        .remove(KEY_ACTIVE_SNOOZE_ALARM_ID)
                        .remove(KEY_ACTIVE_SNOOZE_UUID)
                        .remove(KEY_ACTIVE_SNOOZE_TIMESTAMP)
                        .remove(KEY_SNOOZE_END_TIME)
                        .apply()
                    Log.d("AlarmForegroundService", "Snooze state cleared for alarm $alarmId")
                }
            }
        }

        /**
         * Get the native ID of the snoozed alarm, or -1 if none or stale.
         * Auto-clears stale snooze state (older than 15 minutes or past end time).
         */
        fun getSnoozeAlarmId(context: Context): Int {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val snoozeId = prefs.getInt(KEY_ACTIVE_SNOOZE_ALARM_ID, -1)
            if (snoozeId == -1) {
                return -1
            }

            val timestamp = prefs.getLong(KEY_ACTIVE_SNOOZE_TIMESTAMP, 0L)
            val snoozeEndTime = prefs.getLong(KEY_SNOOZE_END_TIME, 0L)
            val now = System.currentTimeMillis()

            // Check if snooze has ended (past end time)
            if (snoozeEndTime > 0L && now > snoozeEndTime) {
                Log.d("AlarmForegroundService", "Snooze ended for alarm $snoozeId (past end time)")
                clearSnoozeActive(context, snoozeId)
                return -1
            }

            // Check if snooze state is stale (timestamp too old)
            if (timestamp > 0L) {
                val age = now - timestamp
                if (age > STALE_SNOOZE_TIMEOUT_MS) {
                    Log.w(
                        "AlarmForegroundService",
                        "Detected stale snooze state id=$snoozeId age=${age}ms; clearing."
                    )
                    clearSnoozeActive(context, snoozeId)
                    return -1
                }
            }

            return snoozeId
        }

        /**
         * Get the UUID of the snoozed alarm, or null if none or stale.
         */
        fun getSnoozeUuid(context: Context): String? {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            // First check if snooze is still valid (not stale)
            if (getSnoozeAlarmId(context) == -1) {
                return null
            }
            return prefs.getString(KEY_ACTIVE_SNOOZE_UUID, null)
        }

        /**
         * Check if any alarm is currently snoozed.
         */
        fun isSnoozeActive(context: Context): Boolean {
            return getSnoozeAlarmId(context) != -1
        }

        // ============ End Snooze State Methods ============

        /**
         * Get the persisted delay count for a specific alarm.
         * This survives process death, unlike the Intent extra.
         */
        fun getDelayCount(context: Context, alarmId: Int): Int {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return prefs.getInt("$KEY_DELAY_COUNT_PREFIX$alarmId", 0)
        }

        /**
         * Increment and persist the delay count for a specific alarm.
         * Returns the new delay count.
         */
        fun incrementDelayCount(context: Context, alarmId: Int): Int {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val currentCount = prefs.getInt("$KEY_DELAY_COUNT_PREFIX$alarmId", 0)
            val newCount = currentCount + 1
            prefs.edit().putInt("$KEY_DELAY_COUNT_PREFIX$alarmId", newCount).apply()
            Log.d("AlarmForegroundService", "Delay count for alarm $alarmId incremented to $newCount")
            return newCount
        }

        /**
         * Clear the delay count for a specific alarm.
         * Call this when the alarm successfully starts or is cancelled.
         */
        fun clearDelayCount(context: Context, alarmId: Int) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit().remove("$KEY_DELAY_COUNT_PREFIX$alarmId").apply()
            Log.d("AlarmForegroundService", "Delay count cleared for alarm $alarmId")
        }

        /**
         * Clear all delay counts (cleanup utility).
         */
        fun clearAllDelayCounts(context: Context) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val keysToRemove = prefs.all.keys.filter { it.startsWith(KEY_DELAY_COUNT_PREFIX) }
            val editor = prefs.edit()
            keysToRemove.forEach { editor.remove(it) }
            editor.apply()
            Log.d("AlarmForegroundService", "Cleared all delay counts (${keysToRemove.size} keys)")
        }

        private fun isServiceRunning(context: Context): Boolean {
            val activityManager = context.getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager
            activityManager ?: return false

            @Suppress("DEPRECATION")
            val runningServices = activityManager.getRunningServices(Int.MAX_VALUE)
            val serviceName = AlarmForegroundService::class.java.name
            return runningServices.any { it.service.className == serviceName }
        }

        private fun clearPersistedAlarmState(context: Context) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .remove(KEY_ACTIVE_ALARM_ID)
                .remove(KEY_ALARM_TIMESTAMP)
                .remove(KEY_DELAY_QUEUE_AVAILABLE_AT)
                .apply()
            updateDelayQueueAvailableAt(context, System.currentTimeMillis())
        }
    }

    override fun onCreate() {
        super.onCreate()
        Log.d("AlarmForegroundService", "Service created")
        createNotificationChannel()
        handler = android.os.Handler(android.os.Looper.getMainLooper())
        audioManager = getSystemService(Context.AUDIO_SERVICE) as android.media.AudioManager
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.d("AlarmForegroundService", "Service started with action: ${intent?.action}")

        when (intent?.action) {
            ACTION_STOP_ALARM -> {
                // IMPORTANT: Must call startForeground() before stopping when using startForegroundService()
                // Create a minimal notification first to satisfy Android's requirement
                val notification = createSimpleNotification("Stopping alarm...", "")
                startForeground(NOTIFICATION_ID, notification)

                // Now we can safely stop
                stopAlarmAndService()
            }
            ACTION_APP_IN_BACKGROUND -> {
                // App went to background, schedule relaunch
                scheduleRelaunch()
            }
            ACTION_APP_IN_FOREGROUND -> {
                // App came back to foreground, cancel scheduled relaunch
                cancelRelaunch()
            }
            else -> {
                // Start alarm
                alarmId = intent?.getIntExtra("alarm_id", 0) ?: 0
                val title = intent?.getStringExtra("title") ?: "WillUp Alarm"
                val body = intent?.getStringExtra("body") ?: "Time to wake up!"
                val soundType = intent?.getStringExtra("sound_type") ?: "systemRingtone"
                val soundUri = intent?.getStringExtra("sound_uri") ?: "default"
                val soundLoop = intent?.getBooleanExtra("sound_loop", true) ?: true
                val extraLoud = intent?.getBooleanExtra("extra_loud", false) ?: false
                val vibrationEnabled = intent?.getBooleanExtra("vibration_enabled", true) ?: true

                startAlarm(alarmId, title, body, soundType, soundUri, soundLoop, extraLoud, vibrationEnabled)
            }
        }

        // Restart service if killed by system
        return START_STICKY
    }

    private fun startAlarm(id: Int, title: String, body: String, soundType: String, soundUri: String, soundLoop: Boolean, extraLoud: Boolean, vibrationEnabled: Boolean) {
        Log.d("AlarmForegroundService", "Starting alarm: $id with sound type: $soundType, uri: $soundUri, extraLoud: $extraLoud, vibration: $vibrationEnabled")

        // Save alarm state to SharedPreferences
        saveAlarmState(id)

        // Clear any snooze state for this alarm (it's now ringing, not snoozed)
        clearSnoozeActive(this, id)

        // Start as foreground service with simple notification
        val notification = createSimpleNotification(title, body)
        startForeground(NOTIFICATION_ID, notification)

        Log.d("AlarmForegroundService", "Foreground service started")

        // CRITICAL: Launch MainActivity directly from service
        // This works even when app is in background (service context can launch activities)
        launchAlarmActivity(id)

        // Start audio playback with selected sound
        startAudioPlayback(soundType, soundUri, soundLoop, extraLoud)

        // Start vibration if enabled
        if (vibrationEnabled) {
            startVibration()
            Log.d("AlarmForegroundService", "Vibration enabled and started")
        } else {
            Log.d("AlarmForegroundService", "Vibration disabled, skipping")
        }
    }

    private fun launchAlarmActivity(alarmId: Int) {
        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("route", "/alarm-ringing")
            putExtra("alarm_id", alarmId)
        }

        try {
            startActivity(intent)
            Log.d("AlarmForegroundService", "MainActivity launched from service")
        } catch (e: Exception) {
            Log.e("AlarmForegroundService", "Failed to launch activity: ${e.message}")
        }
    }

    private fun startAudioPlayback(soundType: String, soundUri: String, soundLoop: Boolean, extraLoud: Boolean) {
        try {
            // Release any existing player
            mediaPlayer?.release()

            // Handle extra loud: save current system volume and set to max
            if (extraLoud && audioManager != null) {
                // Save current alarm volume
                originalAlarmVolume = audioManager!!.getStreamVolume(android.media.AudioManager.STREAM_ALARM)
                // Get max alarm volume
                val maxVolume = audioManager!!.getStreamMaxVolume(android.media.AudioManager.STREAM_ALARM)
                // Set system alarm volume to maximum
                audioManager!!.setStreamVolume(
                    android.media.AudioManager.STREAM_ALARM,
                    maxVolume,
                    0 // No UI flags
                )
                Log.d("AlarmForegroundService", "Extra Loud enabled: Set system volume from $originalAlarmVolume to $maxVolume")
            }

            mediaPlayer = MediaPlayer().apply {
                // Set data source based on sound type
                when (soundType) {
                    "systemRingtone" -> {
                        // Play system ringtone using URI from RingtoneManager
                        if (soundUri == "default") {
                            // Use default alarm ringtone
                            val defaultUri = android.media.RingtoneManager.getDefaultUri(android.media.RingtoneManager.TYPE_ALARM)
                            setDataSource(applicationContext, defaultUri)
                        } else {
                            setDataSource(applicationContext, android.net.Uri.parse(soundUri))
                        }
                    }
                    "appAsset" -> {
                        // Play from Flutter assets folder
                        // soundUri format: "assets/audio/alarm/campfire.mp3"
                        // Flutter assets keep the full path including "assets/" prefix
                        // They are stored as "flutter_assets/assets/audio/alarm/campfire.mp3"
                        val flutterAssetPath = "flutter_assets/$soundUri"
                        try {
                            val afd = assets.openFd(flutterAssetPath)
                            setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                            afd.close()
                            Log.d("AlarmForegroundService", "Loaded app asset: $flutterAssetPath")
                        } catch (e: Exception) {
                            Log.e("AlarmForegroundService", "Failed to load asset $flutterAssetPath: ${e.message}")
                            e.printStackTrace()
                            // Fallback to default alarm if asset not found
                            val defaultUri = android.media.RingtoneManager.getDefaultUri(android.media.RingtoneManager.TYPE_ALARM)
                            setDataSource(applicationContext, defaultUri)
                        }
                    }
                    "fileUri" -> {
                        // Play user's local music file
                        setDataSource(applicationContext, android.net.Uri.parse(soundUri))
                    }
                    else -> {
                        // Fallback to default system alarm sound
                        val defaultUri = android.media.RingtoneManager.getDefaultUri(android.media.RingtoneManager.TYPE_ALARM)
                        setDataSource(applicationContext, defaultUri)
                    }
                }

                // Configure audio attributes for alarm
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                    setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                            .build()
                    )
                } else {
                    @Suppress("DEPRECATION")
                    setAudioStreamType(android.media.AudioManager.STREAM_ALARM)
                }

                isLooping = soundLoop

                // Set MediaPlayer volume based on extraLoud setting
                if (extraLoud) {
                    // Extra loud: start at max volume immediately
                    setVolume(1.0f, 1.0f)
                    Log.d("AlarmForegroundService", "Extra Loud: MediaPlayer set to max volume (1.0)")
                } else {
                    // Normal: start low and fade in
                    setVolume(0.1f, 0.1f)
                }

                prepare()
                start()

                // Only fade in volume if not extra loud
                if (!extraLoud) {
                    fadeInVolume()
                }
            }

            Log.d("AlarmForegroundService", "Audio playback started for $soundType: $soundUri, extraLoud: $extraLoud")
        } catch (e: Exception) {
            Log.e("AlarmForegroundService", "Failed to start audio: ${e.message}")
            e.printStackTrace()
        }
    }

    private fun fadeInVolume() {
        val handler = android.os.Handler(android.os.Looper.getMainLooper())
        var step = 0
        val totalSteps = 10
        val delayMs = 3000L // 30 seconds / 10 steps = 3 seconds per step

        val fadeRunnable = object : Runnable {
            override fun run() {
                if (step <= totalSteps && mediaPlayer != null) {
                    val volume = 0.1f + (0.9f * step / totalSteps)
                    mediaPlayer?.setVolume(volume, volume)
                    step++
                    handler.postDelayed(this, delayMs)
                }
            }
        }
        handler.post(fadeRunnable)
    }

    private fun startVibration() {
        vibrator = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        val pattern = longArrayOf(0, 1000, 500, 1000, 500, 1000)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator?.vibrate(
                VibrationEffect.createWaveform(pattern, 0) // 0 = repeat
            )
        } else {
            @Suppress("DEPRECATION")
            vibrator?.vibrate(pattern, 0)
        }

        Log.d("AlarmForegroundService", "Vibration started")
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Alarm Notifications",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Notifications for active alarms - will show full screen when alarm rings"
                setSound(null, null) // No sound, we handle audio ourselves
                enableVibration(false) // No vibration, we handle it ourselves
                setBypassDnd(true) // Bypass Do Not Disturb
                lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
                setShowBadge(true)
            }

            val notificationManager = getSystemService(NotificationManager::class.java)
            notificationManager.createNotificationChannel(channel)
            Log.d("AlarmForegroundService", "Notification channel created with IMPORTANCE_HIGH")
        }
    }

    private fun createSimpleNotification(title: String, body: String): Notification {
        // Intent to open the app when notification is tapped
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("route", "/alarm-ringing")
            putExtra("alarm_id", alarmId)
        }
        val openPendingIntent = PendingIntent.getActivity(
            this, 0, openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // Intent to stop the alarm (for notification action)
        val stopIntent = Intent(this, AlarmForegroundService::class.java).apply {
            action = ACTION_STOP_ALARM
        }
        val stopPendingIntent = PendingIntent.getService(
            this, 0, stopIntent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(title)
            .setContentText(body)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setPriority(NotificationCompat.PRIORITY_LOW) // Low priority - just for foreground service
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(openPendingIntent)
            .setSilent(true) // Silent - the full-screen notification handles alerts
            .build()
    }

    private fun saveAlarmState(id: Int) {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().apply {
            putInt(KEY_ACTIVE_ALARM_ID, id)
            putLong(KEY_ALARM_TIMESTAMP, System.currentTimeMillis())
            apply()
        }
        Log.d("AlarmForegroundService", "Alarm state saved: $id")
    }

    private fun clearAlarmState() {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit()
            .remove(KEY_ACTIVE_ALARM_ID)
            .remove(KEY_ALARM_TIMESTAMP)
            .remove(KEY_DELAY_QUEUE_AVAILABLE_AT)
            .apply()
        updateDelayQueueAvailableAt(this, System.currentTimeMillis())
        Log.d("AlarmForegroundService", "Alarm state cleared")
    }

    private fun scheduleRelaunch() {
        // Only relaunch if we haven't exceeded max attempts
        if (relaunchAttempts >= MAX_RELAUNCH_ATTEMPTS) {
            Log.d("AlarmForegroundService", "Max relaunch attempts reached, not relaunching")
            return
        }

        // Cancel any existing scheduled relaunch
        cancelRelaunch()

        Log.d("AlarmForegroundService", "Scheduling app relaunch in ${RELAUNCH_DELAY_MS}ms (attempt ${relaunchAttempts + 1}/$MAX_RELAUNCH_ATTEMPTS)")

        relaunchRunnable = Runnable {
            relaunchAttempts++
            Log.d("AlarmForegroundService", "Relaunching app (attempt $relaunchAttempts)")
            launchAlarmActivity(alarmId)
        }

        handler?.postDelayed(relaunchRunnable!!, RELAUNCH_DELAY_MS)
    }

    private fun cancelRelaunch() {
        relaunchRunnable?.let {
            handler?.removeCallbacks(it)
            Log.d("AlarmForegroundService", "Relaunch cancelled")
        }
        relaunchRunnable = null
        // Reset attempts when user comes back
        relaunchAttempts = 0
    }

    fun stopAlarmAndService() {
        Log.d("AlarmForegroundService", "Stopping alarm and service")

        // Cancel any scheduled relaunches
        cancelRelaunch()

        // Stop audio
        mediaPlayer?.apply {
            if (isPlaying) stop()
            release()
        }
        mediaPlayer = null

        // Stop vibration
        vibrator?.cancel()
        vibrator = null

        // Restore original system volume if it was changed
        if (originalAlarmVolume >= 0 && audioManager != null) {
            audioManager!!.setStreamVolume(
                android.media.AudioManager.STREAM_ALARM,
                originalAlarmVolume,
                0 // No UI flags
            )
            Log.d("AlarmForegroundService", "Restored system alarm volume to $originalAlarmVolume")
            originalAlarmVolume = -1 // Reset
        }

        // Dismiss the full-screen notification posted by AlarmReceiver (ID: 9999)
        val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        notificationManager.cancel(9999) // AlarmReceiver.NOTIFICATION_ID
        Log.d("AlarmForegroundService", "Dismissed full-screen notification (ID: 9999)")

        // Clear alarm state
        clearAlarmState()

        // Stop foreground service and remove notification
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        super.onDestroy()
        Log.d("AlarmForegroundService", "Service destroyed")

        // Cancel any scheduled relaunches
        cancelRelaunch()

        // Cleanup
        mediaPlayer?.release()
        vibrator?.cancel()
    }
}
