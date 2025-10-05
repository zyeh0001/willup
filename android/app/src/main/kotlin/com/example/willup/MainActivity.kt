package com.example.willup

import android.app.AlarmManager
import android.app.KeyguardManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.KeyEvent
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.willup/alarm"
    private lateinit var alarmManager: AlarmManager
    private var methodChannel: MethodChannel? = null
    private var isAlarmRinging = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        android.util.Log.d("MainActivity", "onCreate called with route: ${intent?.getStringExtra("route")}")

        // Check and request full-screen intent permission (Android 12+)
        checkFullScreenIntentPermission()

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
        if (route == "/alarm-ringing") {
            android.util.Log.d("MainActivity", "Alarm route in onNewIntent, showing over lockscreen and navigating")
            isAlarmRinging = true
            showOverLockscreen()

            // Update intent for getInitialRoute()
            setIntent(intent)

            // Notify Flutter to navigate to alarm screen
            methodChannel?.invokeMethod("navigateToRoute", route)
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

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
                when (call.method) {
                    "scheduleAlarm" -> {
                        val id = call.argument<Int>("id") ?: 0
                        val timestamp = call.argument<Long>("timestamp") ?: 0L
                        val title = call.argument<String>("title") ?: "Alarm"
                        val body = call.argument<String>("body") ?: "Time to wake up!"

                        scheduleAlarm(id, timestamp, title, body)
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
                    else -> result.notImplemented()
                }
            }
    }

    private fun scheduleAlarm(id: Int, timestamp: Long, title: String, body: String) {
        val intent = Intent(this, AlarmReceiver::class.java).apply {
            putExtra("alarm_id", id)
            putExtra("title", title)
            putExtra("body", body)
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
}
