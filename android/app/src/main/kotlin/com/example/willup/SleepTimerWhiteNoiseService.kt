package com.example.willup

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.res.AssetFileDescriptor
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

/**
 * Foreground service that plays white noise from bundled assets so playback
 * survives app/background kills while the sleep timer runs.
 */
class SleepTimerWhiteNoiseService : Service() {
    companion object {
        const val ACTION_START = "com.example.willup.action.START_WHITE_NOISE"
        const val ACTION_STOP = "com.example.willup.action.STOP_WHITE_NOISE"
        private const val EXTRA_ASSET_PATH = "extra_asset_path"
        private const val EXTRA_VOLUME = "extra_volume"
        private const val CHANNEL_ID = "sleep_timer_white_noise"
        private const val NOTIFICATION_ID = 20240605

        fun start(appContext: Context, assetPath: String, volume: Float) {
            val intent = Intent(appContext, SleepTimerWhiteNoiseService::class.java).apply {
                action = ACTION_START
                putExtra(EXTRA_ASSET_PATH, assetPath)
                putExtra(EXTRA_VOLUME, volume)
            }
            ContextCompat.startForegroundService(appContext, intent)
        }

        fun stop(appContext: Context) {
            // If the service is running, request stop; otherwise no-op.
            val intent = Intent(appContext, SleepTimerWhiteNoiseService::class.java).apply {
                action = ACTION_STOP
            }
            appContext.stopService(intent)
        }
    }

    private var mediaPlayer: MediaPlayer? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START -> handleStart(
                intent.getStringExtra(EXTRA_ASSET_PATH),
                intent.getFloatExtra(EXTRA_VOLUME, 0.8f)
            )
            ACTION_STOP -> handleStop()
            else -> Log.w("SleepTimerWhiteNoise", "Unknown action: ${intent?.action}")
        }
        return START_STICKY
    }

    private fun handleStart(assetPath: String?, volume: Float) {
        if (assetPath.isNullOrEmpty()) {
            Log.w("SleepTimerWhiteNoise", "No asset path provided, stopping")
            stopSelf()
            return
        }

        createNotificationChannel()
            startForeground(NOTIFICATION_ID, buildNotification())

            try {
                mediaPlayer?.release()
                mediaPlayer = MediaPlayer()

                val descriptor: AssetFileDescriptor? = try {
                    assets.openFd("flutter_assets/$assetPath")
                } catch (_: Exception) {
                    null
                }

                if (descriptor != null) {
                    mediaPlayer?.apply {
                        setDataSource(descriptor.fileDescriptor, descriptor.startOffset, descriptor.length)
                        isLooping = true
                        setVolume(volume, volume)
                        prepare()
                        start()
                    }
                    Log.i("SleepTimerWhiteNoise", "Started white noise for $assetPath via openFd")
                } else {
                    // Fallback for compressed assets: stream via AssetManager.open
                    val afd = assets.open("flutter_assets/$assetPath")
                    mediaPlayer?.apply {
                        setDataSource(afd.fd)
                        isLooping = true
                        setVolume(volume, volume)
                        prepare()
                        start()
                    }
                    afd.close()
                    Log.i("SleepTimerWhiteNoise", "Started white noise for $assetPath via stream")
                }
            } catch (e: Exception) {
                Log.e("SleepTimerWhiteNoise", "Failed to start white noise", e)
                stopSelf()
            }
        }

    private fun handleStop() {
        try {
            mediaPlayer?.stop()
        } catch (e: Exception) {
            Log.w("SleepTimerWhiteNoise", "Error stopping player", e)
        }
        mediaPlayer?.release()
        mediaPlayer = null
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    override fun onDestroy() {
        super.onDestroy()
        try {
            mediaPlayer?.release()
        } catch (e: Exception) {
            Log.w("SleepTimerWhiteNoise", "Error releasing player", e)
        }
        mediaPlayer = null
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Sleep Timer White Noise",
                NotificationManager.IMPORTANCE_LOW
            )
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Sleep timer is playing")
            .setContentText("White noise will stop when the timer ends")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }
}
