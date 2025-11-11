package com.example.willup

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * BroadcastReceiver for mission timeout
 * Triggered by AlarmManager when mission idle timeout expires
 */
class MissionTimeoutReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val alarmId = intent.getStringExtra("alarm_id") ?: return
        val alarmHash = intent.getIntExtra("alarm_hash", alarmId.hashCode())

        Log.d("MissionTimeoutReceiver", "Mission timeout triggered for alarm: $alarmId")

        AlarmForegroundService.clearActiveMission(context, alarmHash)

        // Save timeout flag to SharedPreferences
        val timeoutPrefs = context.getSharedPreferences("mission_timeout", Context.MODE_PRIVATE)
        timeoutPrefs.edit().apply {
            putBoolean("timeout_occurred", true)
            putString("timeout_alarm_id", alarmId)
            putLong("timeout_timestamp", System.currentTimeMillis())
            apply()
        }

        // Load saved alarm configuration from SharedPreferences
        val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val title = flutterPrefs.getString("flutter.alarm_${alarmId}_title", null) ?: "WillUp Alarm"
        val soundType = flutterPrefs.getString("flutter.alarm_${alarmId}_sound_type", null) ?: "systemRingtone"
        val soundUri = flutterPrefs.getString("flutter.alarm_${alarmId}_sound_uri", null) ?: "default"
        val soundLoop = flutterPrefs.getBoolean("flutter.alarm_${alarmId}_sound_loop", true)
        val extraLoud = flutterPrefs.getBoolean("flutter.alarm_${alarmId}_extra_loud", false)
        val vibrationEnabled = flutterPrefs.getBoolean("flutter.alarm_${alarmId}_vibration_enabled", true)

        Log.d("MissionTimeoutReceiver", "Loaded alarm config: sound=$soundType, uri=$soundUri, vibration=$vibrationEnabled, extraLoud=$extraLoud")

        // Resume alarm by starting the foreground service with saved configuration
        val serviceIntent = Intent(context, AlarmForegroundService::class.java).apply {
            putExtra("alarm_id", alarmHash)
            putExtra("title", title)
            putExtra("body", "Mission timeout - resuming alarm")
            putExtra("sound_type", soundType)
            putExtra("sound_uri", soundUri)
            putExtra("sound_loop", soundLoop)
            putExtra("extra_loud", extraLoud)
            putExtra("vibration_enabled", vibrationEnabled)
        }

        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }

        // Launch MainActivity with alarm-ringing route
        val activityIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("route", "/alarm-ringing")
            putExtra("alarm_id", alarmHash)
        }

        context.startActivity(activityIntent)

        Log.d("MissionTimeoutReceiver", "Alarm resumed and activity launched")
    }
}
