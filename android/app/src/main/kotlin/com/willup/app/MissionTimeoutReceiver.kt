package com.willup.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import org.json.JSONObject

/**
 * BroadcastReceiver for mission timeout
 * Triggered by AlarmManager when mission idle timeout expires
 */
class MissionTimeoutReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val alarmId = intent.getStringExtra("alarm_id") ?: return
        // Use MainActivity.toNativeId for fallback to match alarm.nativeId in Dart
        val alarmHash = intent.getIntExtra("alarm_hash", MainActivity.toNativeId(alarmId))

        Log.d("MissionTimeoutReceiver", "Mission timeout triggered for alarm: $alarmId")

        AlarmForegroundService.clearActiveMission(context, alarmHash)

        // Load Flutter SharedPreferences (used for both reading config and writing timeout flags)
        // Note: Flutter's shared_preferences package adds "flutter." prefix to all keys
        val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

        // Save timeout flag to FlutterSharedPreferences so Dart can read them
        // Dart reads these via shared_preferences package which uses FlutterSharedPreferences
        flutterPrefs.edit().apply {
            putBoolean("flutter.timeout_occurred", true)
            putString("flutter.timeout_alarm_id", alarmId)
            putLong("flutter.timeout_timestamp", System.currentTimeMillis())
            apply()
        }

        // Load saved alarm configuration from SharedPreferences (JSON format)
        // Dart saves config as: flutter.alarm_{alarmId}_config = JSON object
        val configJson = flutterPrefs.getString("flutter.alarm_${alarmId}_config", null)

        // Parse JSON config or use defaults
        var title = "WillUp Alarm"
        var soundType = "systemRingtone"
        var soundUri = "default"
        var soundLoop = true
        var extraLoud = false
        var vibrationEnabled = true

        if (configJson != null) {
            try {
                val config = JSONObject(configJson)
                title = config.optString("title", "WillUp Alarm")
                soundType = config.optString("soundType", "systemRingtone")
                soundUri = config.optString("soundUri", "default")
                soundLoop = config.optBoolean("soundLoop", true)
                extraLoud = config.optBoolean("extraLoud", false)
                vibrationEnabled = config.optBoolean("vibrationEnabled", true)
                Log.d("MissionTimeoutReceiver", "Parsed JSON config successfully")
            } catch (e: Exception) {
                Log.e("MissionTimeoutReceiver", "Failed to parse config JSON: $e")
            }
        } else {
            Log.w("MissionTimeoutReceiver", "No config found for alarm $alarmId, using defaults")
        }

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

        // Launch MainActivity with alarm-ringing route including alarmId query param
        // The Dart side needs the UUID string alarmId, not the hash
        val activityIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("route", "/alarm-ringing?alarmId=$alarmId")
            putExtra("alarm_id", alarmHash)
            putExtra("alarm_uuid", alarmId)
        }

        context.startActivity(activityIntent)

        Log.d("MissionTimeoutReceiver", "Alarm resumed and activity launched with alarmId=$alarmId")
    }
}
