package com.example.willup

import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.view.KeyEvent
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class AlarmActivity : FlutterActivity() {
    private val CHANNEL = "com.example.willup/alarm"
    private var methodChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        Log.d("AlarmActivity", "onCreate called")

        // Make this activity persistent and un-dismissable
        setupAlarmWindow()

        Log.d("AlarmActivity", "Lockscreen flags set")
    }

    private fun setupAlarmWindow() {
        // Show when locked and turn screen on
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                        WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            )
        }

        // Additional flags to make alarm persistent
        window.addFlags(
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
            WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD or
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
            WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
        )

        // Dismiss keyguard
        val keyguardManager = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            keyguardManager.requestDismissKeyguard(this, null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Set up the same MethodChannel as MainActivity for alarm control
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "stopAlarmService" -> {
                    val serviceIntent = Intent(this, AlarmForegroundService::class.java).apply {
                        action = AlarmForegroundService.ACTION_STOP_ALARM
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(serviceIntent)
                    } else {
                        startService(serviceIntent)
                    }
                    result.success(true)
                }
                "isAlarmActive" -> {
                    val isActive = AlarmForegroundService.isAlarmActive(this)
                    result.success(isActive)
                }
                "getActiveAlarmId" -> {
                    val alarmId = AlarmForegroundService.getActiveAlarmId(this)
                    result.success(alarmId)
                }
                else -> result.notImplemented()
            }
        }

        Log.d("AlarmActivity", "MethodChannel configured")
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        // Block volume keys during alarm
        when (keyCode) {
            KeyEvent.KEYCODE_VOLUME_UP,
            KeyEvent.KEYCODE_VOLUME_DOWN,
            KeyEvent.KEYCODE_VOLUME_MUTE -> {
                return true
            }
            // Block back button
            KeyEvent.KEYCODE_BACK -> {
                Log.d("AlarmActivity", "Back button blocked during alarm")
                return true
            }
            // Block home button (this might not work on all devices)
            KeyEvent.KEYCODE_HOME -> {
                Log.d("AlarmActivity", "Home button blocked during alarm")
                return true
            }
        }
        return super.onKeyDown(keyCode, event)
    }

    override fun onPause() {
        super.onPause()
        Log.d("AlarmActivity", "onPause - bringing activity back to front")
        // If alarm is still active, bring this activity back to front
        if (AlarmForegroundService.isAlarmActive(this)) {
            val intent = Intent(this, AlarmActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            startActivity(intent)
        }
    }

    override fun onStop() {
        super.onStop()
        Log.d("AlarmActivity", "onStop - bringing activity back to front")
        // If alarm is still active, bring this activity back to front
        if (AlarmForegroundService.isAlarmActive(this)) {
            val intent = Intent(this, AlarmActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            startActivity(intent)
        }
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        Log.d("AlarmActivity", "User tried to leave - bringing activity back")
        // User pressed home or recent apps button
        if (AlarmForegroundService.isAlarmActive(this)) {
            val intent = Intent(this, AlarmActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            startActivity(intent)
        }
    }

    override fun getInitialRoute(): String {
        // Always start at the alarm ringing screen
        Log.d("AlarmActivity", "Routing to /alarm-ringing")
        return "/alarm-ringing"
    }
}
