package com.example.willup.dnd

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

object DoNotDisturbPlugin : MethodChannel.MethodCallHandler {
    private const val CHANNEL = "com.willup/do_not_disturb"
    private const val TAG = "DoNotDisturbPlugin"

    private lateinit var context: Context
    private lateinit var channel: MethodChannel

    fun register(applicationContext: Context, messenger: BinaryMessenger) {
        context = applicationContext
        channel = MethodChannel(messenger, CHANNEL)
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getState" -> result.success(currentState())
            "setEnabled" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                try {
                    if (!ensureAccessGranted()) {
                        result.error("NO_ACCESS", "Notification policy access is not granted", null)
                        return
                    }
                    setEnabled(enabled)
                    result.success(currentState())
                } catch (error: SecurityException) {
                    Log.w(TAG, "Failed to set DND state: ${error.message}")
                    result.error("NO_ACCESS", error.message, null)
                } catch (error: Exception) {
                    Log.e(TAG, "Unexpected error setting DND: ${error.message}", error)
                    result.error("ERROR", error.message, null)
                }
            }
            "setInterruptionFilter" -> {
                val filter = call.argument<Int>("filter")
                if (filter == null) {
                    result.error("INVALID_ARGUMENT", "filter argument is required", null)
                    return
                }
                try {
                    if (!ensureAccessGranted()) {
                        result.error("NO_ACCESS", "Notification policy access is not granted", null)
                        return
                    }
                    setInterruptionFilter(filter)
                    result.success(currentState())
                } catch (error: SecurityException) {
                    Log.w(TAG, "Failed to apply interruption filter: ${error.message}")
                    result.error("NO_ACCESS", error.message, null)
                } catch (error: Exception) {
                    Log.e(TAG, "Unexpected error applying interruption filter: ${error.message}", error)
                    result.error("ERROR", error.message, null)
                }
            }
            "openSettings" -> {
                openSettings()
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    private fun manager(): NotificationManager {
        return context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    }

    private fun ensureAccessGranted(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return true
        }
        return manager().isNotificationPolicyAccessGranted
    }

    private fun currentState(): Map<String, Any?> {
        val supported = Build.VERSION.SDK_INT >= Build.VERSION_CODES.M
        if (!supported) {
            return mapOf(
                "supported" to false,
                "accessGranted" to false,
                "enabled" to false,
                "interruptionFilter" to NotificationManager.INTERRUPTION_FILTER_ALL,
            )
        }

        val notificationManager = manager()
        val accessGranted = notificationManager.isNotificationPolicyAccessGranted
        val filter = notificationManager.currentInterruptionFilter
        val enabled = accessGranted &&
            filter != NotificationManager.INTERRUPTION_FILTER_ALL

        return mapOf(
            "supported" to true,
            "accessGranted" to accessGranted,
            "enabled" to enabled,
            "interruptionFilter" to filter,
        )
    }

    private fun setEnabled(enabled: Boolean) {
        val filter = if (enabled) {
            NotificationManager.INTERRUPTION_FILTER_PRIORITY
        } else {
            NotificationManager.INTERRUPTION_FILTER_ALL
        }
        setInterruptionFilter(filter)
    }

    private fun setInterruptionFilter(filter: Int) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return
        }
        manager().setInterruptionFilter(filter)
    }

    private fun openSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return
        }
        val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    }
}
