package com.example.willup

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.os.Build
import android.view.KeyEvent
import android.util.Log
import androidx.core.app.NotificationManagerCompat

/**
 * Receiver fired by AlarmManager when a sleep timer should complete in background.
 *
 * Stops external media sessions and clears persisted timer state without surfacing a notification.
 */
class SleepTimerCompletionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        Log.i("SleepTimerReceiver", "Sleep timer completion received")

        // Stop in-app white noise foreground service if running.
        SleepTimerWhiteNoiseService.stop(context)

        stopExternalMedia(context)
        clearPersistedState(context)
    }

    private fun stopExternalMedia(context: Context) {
        val hasListenerPermission = NotificationManagerCompat.getEnabledListenerPackages(context)
            .contains(context.packageName)

        // If notification listener is granted, use MediaSessionManager for reliable stops.
        if (hasListenerPermission) {
            try {
                val manager = context.getSystemService(Context.MEDIA_SESSION_SERVICE) as? MediaSessionManager
                    ?: run {
                        Log.w("SleepTimerReceiver", "MediaSessionManager not available")
                        return
                    }

                val componentName = android.content.ComponentName(context, NotificationListenerService::class.java)
                val controllers: List<MediaController> = try {
                    manager.getActiveSessions(componentName)
                } catch (e: SecurityException) {
                    Log.w("SleepTimerReceiver", "No notification listener permission granted")
                    return
                }

                if (controllers.isEmpty()) {
                    Log.i("SleepTimerReceiver", "No active media sessions found")
                    return
                }

                var stopped = 0
                controllers.forEach { controller ->
                    try {
                        controller.transportControls.stop()
                        stopped++
                        Log.i("SleepTimerReceiver", "Stopped media session: ${controller.packageName}")
                    } catch (e: Exception) {
                        Log.e("SleepTimerReceiver", "Failed to stop media session: ${controller.packageName}", e)
                    }
                }
                Log.i("SleepTimerReceiver", "Stopped $stopped media session(s)")
                return
            } catch (e: Exception) {
                Log.e("SleepTimerReceiver", "Error stopping media sessions", e)
            }
        }

        // Fallback: send a media button STOP event for players that honor audio key events.
        try {
            val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            val eventTime = System.currentTimeMillis()
            val downEvent = KeyEvent(eventTime, eventTime, KeyEvent.ACTION_DOWN, KeyEvent.KEYCODE_MEDIA_STOP, 0)
            val upEvent = KeyEvent(eventTime, eventTime, KeyEvent.ACTION_UP, KeyEvent.KEYCODE_MEDIA_STOP, 0)
            audioManager?.dispatchMediaKeyEvent(downEvent)
            audioManager?.dispatchMediaKeyEvent(upEvent)
            Log.i("SleepTimerReceiver", "Dispatched media STOP key event as fallback")
        } catch (e: Exception) {
            Log.e("SleepTimerReceiver", "Failed to dispatch media key event", e)
        }
    }

    private fun clearPersistedState(context: Context) {
        // shared_preferences stores values in FlutterSharedPreferences file with "flutter." prefix
        try {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            prefs.edit().remove("flutter.active_sleep_timer").apply()
            Log.i("SleepTimerReceiver", "Cleared persisted sleep timer state")
        } catch (e: Exception) {
            Log.e("SleepTimerReceiver", "Failed to clear persisted state", e)
        }
    }
}
