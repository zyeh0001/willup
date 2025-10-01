package com.example.willup

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.VibrationEffect
import android.os.Vibrator
import android.util.Log

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Log.d("AlarmReceiver", "Alarm received!")

        // Start vibration pattern and store reference
        val vibrator = context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        MainActivity.vibrator = vibrator

        val pattern = longArrayOf(0, 1000, 500, 1000, 500, 1000) // vibrate pattern
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createWaveform(pattern, 0)) // 0 = repeat
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(pattern, 0)
        }

        val alarmIntent = Intent(context, AlarmActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP

            putExtra("alarm_id", intent.getIntExtra("alarm_id", 0))
            putExtra("title", intent.getStringExtra("title"))
            putExtra("body", intent.getStringExtra("body"))
        }

        context.startActivity(alarmIntent)
    }
}
