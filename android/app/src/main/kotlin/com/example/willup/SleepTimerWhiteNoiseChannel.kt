package com.example.willup

import android.content.Context
import io.flutter.plugin.common.MethodChannel

/**
 * Platform channel to control the white noise foreground service for sleep timer.
 */
class SleepTimerWhiteNoiseChannel(private val context: Context) {
    companion object {
        const val CHANNEL_NAME = "com.willup.app/sleep_timer_white_noise"
    }

    fun setupChannel(channel: MethodChannel) {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "startWhiteNoise" -> {
                    val assetPath = call.argument<String>("assetPath")
                    val volume = (call.argument<Double>("volume") ?: 0.8).toFloat()
                    if (assetPath.isNullOrEmpty()) {
                        result.error("invalid_args", "assetPath is required", null)
                    } else {
                        SleepTimerWhiteNoiseService.start(context, assetPath, volume)
                        result.success(true)
                    }
                }
                "stopWhiteNoise" -> {
                    SleepTimerWhiteNoiseService.stop(context)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
