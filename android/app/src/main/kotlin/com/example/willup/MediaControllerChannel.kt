package com.example.willup

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.os.Build
import android.provider.Settings
import android.util.Log
import androidx.annotation.RequiresApi
import androidx.core.app.NotificationManagerCompat
import io.flutter.plugin.common.MethodChannel

/**
 * Platform channel for controlling external media playback
 *
 * Uses Android MediaSessionManager to enumerate and stop active media sessions
 * (Spotify, YouTube, Netflix, etc.)
 */
class MediaControllerChannel(private val context: Context) {
    companion object {
        private const val TAG = "MediaControllerChannel"
        const val CHANNEL_NAME = "com.willup.app/media_control"
    }

    fun setupChannel(methodChannel: MethodChannel) {
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "stopAllMedia" -> {
                    val success = stopAllMedia()
                    result.success(success)
                }
                "pauseAllMedia" -> {
                    val success = pauseAllMedia()
                    result.success(success)
                }
                "resumeAllMedia" -> {
                    val success = resumeAllMedia()
                    result.success(success)
                }
                "hasNotificationListenerPermission" -> {
                    result.success(hasNotificationListenerPermission())
                }
                "openNotificationListenerSettings" -> {
                    openNotificationListenerSettings()
                    result.success(null)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    /**
     * Stops all active media sessions
     *
     * Returns true if at least one media session was stopped successfully
     * Returns false if no active sessions or permission not granted
     */
    @RequiresApi(Build.VERSION_CODES.LOLLIPOP)
    private fun stopAllMedia(): Boolean = controlMedia(MediaCommand.STOP)

    @RequiresApi(Build.VERSION_CODES.LOLLIPOP)
    private fun pauseAllMedia(): Boolean = controlMedia(MediaCommand.PAUSE)

    @RequiresApi(Build.VERSION_CODES.LOLLIPOP)
    private fun resumeAllMedia(): Boolean = controlMedia(MediaCommand.PLAY)

    @RequiresApi(Build.VERSION_CODES.LOLLIPOP)
    private fun controlMedia(command: MediaCommand): Boolean {
        try {
            val mediaSessionManager = context.getSystemService(Context.MEDIA_SESSION_SERVICE)
                as? MediaSessionManager

            if (mediaSessionManager == null) {
                Log.w(TAG, "MediaSessionManager not available")
                return false
            }

            // Get active media sessions
            // Note: Requires BIND_NOTIFICATION_LISTENER_SERVICE permission
            val componentName = ComponentName(context, NotificationListenerService::class.java)
            val controllers: List<MediaController>

            try {
                controllers = mediaSessionManager.getActiveSessions(componentName)
            } catch (e: SecurityException) {
                Log.w(TAG, "No notification listener permission granted")
                return false
            }

            if (controllers.isEmpty()) {
                Log.i(TAG, "No active media sessions found")
                return false
            }

            var affectedCount = 0
            for (controller in controllers) {
                try {
                    Log.i(TAG, "${command.logPrefix} media session: ${controller.packageName}")
                    when (command) {
                        MediaCommand.STOP -> controller.transportControls.stop()
                        MediaCommand.PAUSE -> controller.transportControls.pause()
                        MediaCommand.PLAY -> controller.transportControls.play()
                    }
                    affectedCount++
                } catch (e: Exception) {
                    Log.e(
                        TAG,
                        "Failed to ${command.logFailure} media session: ${controller.packageName}",
                        e
                    )
                }
            }

            Log.i(TAG, "${command.logSuccess} $affectedCount media session(s)")
            return affectedCount > 0

        } catch (e: Exception) {
            Log.e(TAG, "Error controlling media sessions", e)
            return false
        }
    }

    private enum class MediaCommand(
        val logPrefix: String,
        val logFailure: String,
        val logSuccess: String
    ) {
        STOP("Stopping", "stop", "Stopped"),
        PAUSE("Pausing", "pause", "Paused"),
        PLAY("Resuming", "resume", "Resumed")
    }

    /**
     * Checks whether notification listener permission is granted
     */
    private fun hasNotificationListenerPermission(): Boolean {
        val enabledPackages = NotificationManagerCompat.getEnabledListenerPackages(context)
        return enabledPackages.contains(context.packageName)
    }

    /**
     * Opens system settings for notification listener permission
     */
    private fun openNotificationListenerSettings() {
        try {
            val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to open notification listener settings", e)
        }
    }
}
