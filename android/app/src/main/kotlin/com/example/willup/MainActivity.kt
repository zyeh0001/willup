package com.example.willup

import android.app.AlarmManager
import android.app.KeyguardManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import android.view.KeyEvent
import android.view.WindowManager
import com.example.willup.appblocker.AppBlockerPlugin
import com.example.willup.dnd.DoNotDisturbPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.willup/alarm"
    private val RINGTONE_CHANNEL = "com.willup/alarm_tones"
    private val DEVICE_CHANNEL = "com.example.willup/device"
    private lateinit var alarmManager: AlarmManager
    private var methodChannel: MethodChannel? = null
    private var ringtoneMethodChannel: MethodChannel? = null
    private var deviceMethodChannel: MethodChannel? = null
    private var isAlarmRinging = false
    private var previewMediaPlayer: MediaPlayer? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        android.util.Log.d("MainActivity", "onCreate called with route: ${intent?.getStringExtra("route")}")

        // Check and request full-screen intent permission (Android 12+)
        checkFullScreenIntentPermission()

        // Restore alarm ringing state (check if alarm is active)
        isAlarmRinging = AlarmForegroundService.isAlarmActive(this)
        android.util.Log.d("MainActivity", "Restored isAlarmRinging: $isAlarmRinging")

        // Check if launched from alarm - show over lockscreen
        val route = intent?.getStringExtra("route")
        if (route == "/alarm-ringing") {
            android.util.Log.d("MainActivity", "Alarm route detected, showing over lockscreen")
            isAlarmRinging = true
            showOverLockscreen()
        }
    }

    private fun checkFullScreenIntentPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (!notificationManager.canUseFullScreenIntent()) {
                android.util.Log.w("MainActivity", "Full screen intent permission not granted - requesting...")
                // Open settings to allow user to grant permission
                val intent = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
                    data = Uri.parse("package:$packageName")
                }
                startActivity(intent)
            } else {
                android.util.Log.d("MainActivity", "Full screen intent permission already granted")
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)

        android.util.Log.d("MainActivity", "onNewIntent called with route: ${intent.getStringExtra("route")}")

        // Handle new alarm intent when app is already running
        val route = intent.getStringExtra("route")
        if (route != null) {
            setIntent(intent)
            if (route == "/alarm-ringing") {
                android.util.Log.d("MainActivity", "Alarm route in onNewIntent, showing over lockscreen and navigating")
                isAlarmRinging = true
                showOverLockscreen()
                methodChannel?.invokeMethod("navigateToRoute", route)
            } else {
                android.util.Log.d("MainActivity", "Forwarding navigation request for $route")
                methodChannel?.invokeMethod(
                    "navigateToRoute",
                    mapOf("route" to route),
                )
            }
        }
    }

    override fun onPause() {
        super.onPause()
        // Notify service that app is going to background (if alarm is ringing)
        if (isAlarmRinging) {
            android.util.Log.d("MainActivity", "App paused during alarm, notifying service")
            val serviceIntent = Intent(this, AlarmForegroundService::class.java).apply {
                action = AlarmForegroundService.ACTION_APP_IN_BACKGROUND
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(serviceIntent)
            } else {
                startService(serviceIntent)
            }
        }
    }

    override fun onResume() {
        super.onResume()
        // Notify service that app is in foreground (if alarm is ringing)
        if (isAlarmRinging) {
            android.util.Log.d("MainActivity", "App resumed during alarm, notifying service")
            val serviceIntent = Intent(this, AlarmForegroundService::class.java).apply {
                action = AlarmForegroundService.ACTION_APP_IN_FOREGROUND
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(serviceIntent)
            } else {
                startService(serviceIntent)
            }
        }
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        // Intercept volume keys and back button when alarm is ringing
        if (isAlarmRinging) {
            when (keyCode) {
                KeyEvent.KEYCODE_VOLUME_UP,
                KeyEvent.KEYCODE_VOLUME_DOWN,
                KeyEvent.KEYCODE_VOLUME_MUTE -> {
                    android.util.Log.d("MainActivity", "Volume key blocked during alarm")
                    return true
                }
                KeyEvent.KEYCODE_BACK -> {
                    android.util.Log.d("MainActivity", "Back button blocked during alarm")
                    return true
                }
            }
        }
        return super.onKeyDown(keyCode, event)
    }

    private fun showOverLockscreen() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD
            )
        }

        // Dismiss keyguard
        val keyguardManager = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            keyguardManager.requestDismissKeyguard(this, null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager

        AppBlockerPlugin.register(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
        DoNotDisturbPlugin.register(applicationContext, flutterEngine.dartExecutor.binaryMessenger)

        // Media controller for sleep timer
        val mediaControllerChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            MediaControllerChannel.CHANNEL_NAME
        )
        MediaControllerChannel(applicationContext).setupChannel(mediaControllerChannel)

        // Sleep timer background scheduling channel
        val sleepTimerChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.willup.app/sleep_timer_background"
        )
        SleepTimerBackgroundScheduler(applicationContext).setupChannel(sleepTimerChannel)

        // Sleep timer white noise foreground service channel
        val sleepTimerWhiteNoiseChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SleepTimerWhiteNoiseChannel.CHANNEL_NAME
        )
        SleepTimerWhiteNoiseChannel(applicationContext).setupChannel(sleepTimerWhiteNoiseChannel)

        // Mode schedule confirmation channel
        val modeScheduleChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            ModeScheduleScheduler.CHANNEL_NAME
        )
        ModeScheduleScheduler(applicationContext).setupChannel(modeScheduleChannel)

        // Alarm scheduling method channel
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
                when (call.method) {
                    "scheduleAlarm" -> {
                        val id = call.argument<Int>("id") ?: 0
                        val timestamp = call.argument<Long>("timestamp") ?: 0L
                        val title = call.argument<String>("title") ?: "Alarm"
                        val body = call.argument<String>("body") ?: "Time to wake up!"
                        val soundType = call.argument<String>("soundType") ?: "systemRingtone"
                        val soundUri = call.argument<String>("soundUri") ?: "default"
                        val soundLoop = call.argument<Boolean>("soundLoop") ?: true
                        val extraLoud = call.argument<Boolean>("extraLoud") ?: false
                        val vibrationEnabled = call.argument<Boolean>("vibrationEnabled") ?: true

                        scheduleAlarm(id, timestamp, title, body, soundType, soundUri, soundLoop, extraLoud, vibrationEnabled)
                        result.success(true)
                    }
                    "cancelAlarm" -> {
                        val id = call.argument<Int>("id") ?: 0
                        cancelAlarm(id)
                        result.success(true)
                    }
                    "stopAlarmService" -> {
                        // Stop the foreground service (called when missions complete)
                        val serviceIntent = Intent(this, AlarmForegroundService::class.java).apply {
                            action = AlarmForegroundService.ACTION_STOP_ALARM
                        }
                        // Use startService to send the stop action to the service
                        // The service will handle stopping itself
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(serviceIntent)
                        } else {
                            startService(serviceIntent)
                        }
                        // Reset alarm ringing flag to re-enable volume keys
                        isAlarmRinging = false
                        result.success(true)
                    }
                    "setMissionActive" -> {
                        val alarmId = call.argument<String>("alarmId") ?: ""
                        AlarmForegroundService.setActiveMission(this, alarmId.hashCode())
                        result.success(true)
                    }
                    "clearMissionActive" -> {
                        val alarmId = call.argument<String>("alarmId")
                        if (alarmId == null) {
                            AlarmForegroundService.clearActiveMission(this, null)
                        } else {
                            AlarmForegroundService.clearActiveMission(this, alarmId.hashCode())
                        }
                        result.success(true)
                    }
                    "isAlarmActive" -> {
                        // Check if alarm is currently active
                        val isActive = AlarmForegroundService.isAlarmActive(this)
                        result.success(isActive)
                    }
                    "getActiveAlarmId" -> {
                        // Get the ID of the currently active alarm
                        val alarmId = AlarmForegroundService.getActiveAlarmId(this)
                        result.success(alarmId)
                    }
                    "moveTaskToBack" -> {
                        moveTaskToBack(true)
                        result.success(true)
                    }
                    "getInitialRoute" -> {
                        // Return the route from the intent if it exists, then clear it
                        val route = intent?.getStringExtra("route")
                        if (route != null) {
                            // Clear the route so we don't navigate again on next check
                            intent?.removeExtra("route")
                        }
                        result.success(route)
                    }
                    "checkFullScreenPermission" -> {
                        // Check if full-screen intent permission is granted
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                            result.success(notificationManager.canUseFullScreenIntent())
                        } else {
                            result.success(true) // Not needed on older versions
                        }
                    }
                    "requestFullScreenPermission" -> {
                        // Request full-screen intent permission
                        checkFullScreenIntentPermission()
                        result.success(true)
                    }
                    "dismissNotificationId" -> {
                        val id = call.argument<Int>("id") ?: return@setMethodCallHandler result.success(
                            null
                        )
                        val notificationManager =
                            getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                        notificationManager.cancel(id)
                        result.success(true)
                    }
                    "scheduleMissionTimeout" -> {
                        // Schedule mission timeout using native AlarmManager
                        val alarmId = call.argument<String>("alarmId") ?: ""
                        val timeoutSeconds = call.argument<Int>("timeoutSeconds") ?: 30
                        val alarmHash = call.argument<Int>("alarmHash") ?: alarmId.hashCode()
                        scheduleMissionTimeout(alarmId, timeoutSeconds, alarmHash)
                        result.success(true)
                    }
                    "cancelMissionTimeout" -> {
                        // Cancel mission timeout
                        val alarmId = call.argument<String>("alarmId") ?: ""
                        cancelMissionTimeout(alarmId)
                        result.success(true)
                    }
                    "triggerMissionVibration" -> {
                        val durationMs = call.argument<Int>("durationMs") ?: 80
                        triggerMissionVibration(durationMs.toLong())
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        // Ringtone method channel for fetching system alarm tones
        ringtoneMethodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, RINGTONE_CHANNEL)
        ringtoneMethodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "getAlarmTones" -> {
                    try {
                        val tones = getSystemAlarmTones()
                        result.success(tones)
                    } catch (e: Exception) {
                        result.error("ERROR", "Failed to fetch alarm tones: ${e.message}", null)
                    }
                }
                "playRingtone" -> {
                    try {
                        val uri = call.argument<String>("uri")
                        if (uri != null) {
                            playRingtonePreview(uri)
                            result.success(true)
                        } else {
                            result.error("INVALID_URI", "URI is null", null)
                        }
                    } catch (e: Exception) {
                        result.error("ERROR", "Failed to play ringtone: ${e.message}", null)
                    }
                }
                "stopRingtone" -> {
                    try {
                        stopRingtonePreview()
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", "Failed to stop ringtone: ${e.message}", null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        // Device info channel
        deviceMethodChannel =
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DEVICE_CHANNEL)
        deviceMethodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "getLocalTimezone" -> {
                    val timezoneId = java.util.TimeZone.getDefault().id
                    result.success(timezoneId)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun getSystemAlarmTones(): List<Map<String, String>> {
        val manager = RingtoneManager(this)
        manager.setType(RingtoneManager.TYPE_ALARM)
        val cursor = manager.cursor
        val tones = mutableListOf<Map<String, String>>()

        while (cursor.moveToNext()) {
            val title = cursor.getString(RingtoneManager.TITLE_COLUMN_INDEX)
            val uri = manager.getRingtoneUri(cursor.position).toString()
            tones.add(mapOf("title" to title, "uri" to uri))
        }

        return tones
    }

    private fun playRingtonePreview(uri: String) {
        // Stop any currently playing preview
        stopRingtonePreview()

        try {
            previewMediaPlayer = MediaPlayer().apply {
                setDataSource(applicationContext, Uri.parse(uri))
                isLooping = false
                setVolume(0.5f, 0.5f) // 50% volume for preview
                prepare()
                start()

                // Auto-stop after 5 seconds
                setOnCompletionListener {
                    stopRingtonePreview()
                }
            }
        } catch (e: Exception) {
            android.util.Log.e("MainActivity", "Error playing ringtone preview: ${e.message}")
        }
    }

    private fun stopRingtonePreview() {
        previewMediaPlayer?.let {
            try {
                if (it.isPlaying) {
                    it.stop()
                }
                it.release()
            } catch (e: Exception) {
                android.util.Log.e("MainActivity", "Error stopping ringtone preview: ${e.message}")
            }
        }
        previewMediaPlayer = null
    }

    override fun onDestroy() {
        super.onDestroy()
        stopRingtonePreview()
    }

    private fun scheduleAlarm(id: Int, timestamp: Long, title: String, body: String, soundType: String, soundUri: String, soundLoop: Boolean, extraLoud: Boolean, vibrationEnabled: Boolean) {
        val intent = Intent(this, AlarmReceiver::class.java).apply {
            putExtra("alarm_id", id)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("sound_type", soundType)
            putExtra("sound_uri", soundUri)
            putExtra("sound_loop", soundLoop)
            putExtra("extra_loud", extraLoud)
            putExtra("vibration_enabled", vibrationEnabled)
        }

        val pendingIntent = PendingIntent.getBroadcast(
            this,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // Schedule exact alarm
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (alarmManager.canScheduleExactAlarms()) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    timestamp,
                    pendingIntent
                )
            }
        } else {
            alarmManager.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                timestamp,
                pendingIntent
            )
        }
    }

    private fun cancelAlarm(id: Int) {
        val intent = Intent(this, AlarmReceiver::class.java)
        val pendingIntent = PendingIntent.getBroadcast(
            this,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        alarmManager.cancel(pendingIntent)
    }

    private fun scheduleMissionTimeout(alarmId: String, timeoutSeconds: Int, alarmHash: Int) {
        val intent = Intent(this, MissionTimeoutReceiver::class.java).apply {
            putExtra("alarm_id", alarmId)
            putExtra("alarm_hash", alarmHash)
        }

        // Use alarm ID hash as unique identifier for the timeout
        val timeoutId = alarmId.hashCode() + 1000000 // Offset to avoid collision with alarm IDs

        val pendingIntent = PendingIntent.getBroadcast(
            this,
            timeoutId,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val triggerTime = System.currentTimeMillis() + (timeoutSeconds * 1000L)

        // Schedule exact alarm using AlarmManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (alarmManager.canScheduleExactAlarms()) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerTime,
                    pendingIntent
                )
            }
        } else {
            alarmManager.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerTime,
                pendingIntent
            )
        }

        android.util.Log.d("MainActivity", "Mission timeout scheduled for $alarmId in $timeoutSeconds seconds")
    }

    private fun cancelMissionTimeout(alarmId: String) {
        val intent = Intent(this, MissionTimeoutReceiver::class.java)
        val timeoutId = alarmId.hashCode() + 1000000

        val pendingIntent = PendingIntent.getBroadcast(
            this,
            timeoutId,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        alarmManager.cancel(pendingIntent)
        android.util.Log.d("MainActivity", "Mission timeout cancelled for $alarmId")
    }

    private fun triggerMissionVibration(durationMs: Long) {
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vibratorManager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            vibratorManager.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(
                VibrationEffect.createOneShot(
                    durationMs,
                    VibrationEffect.DEFAULT_AMPLITUDE
                )
            )
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(durationMs)
        }
    }
}
