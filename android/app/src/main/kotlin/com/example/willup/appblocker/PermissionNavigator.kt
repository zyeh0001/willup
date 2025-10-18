package com.example.willup.appblocker

import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Log

object PermissionNavigator {
    private const val TAG = "PermissionNavigator"

    fun requestUsageAccess(context: Context): Boolean {
        return try {
            val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
            true
        } catch (error: ActivityNotFoundException) {
            Log.e(TAG, "Usage access settings not found", error)
            false
        }
    }

    fun requestNotificationListener(context: Context): Boolean {
        val componentName = ComponentName(
            context,
            AppBlockerNotificationListenerService::class.java,
        )
        val intents = mutableListOf<Intent>()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            intents += Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                putExtra(
                    Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME,
                    componentName.flattenToString(),
                )
            }
        }

        intents += Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }

        intents.forEach { intent ->
            try {
                context.startActivity(intent)
                return true
            } catch (error: ActivityNotFoundException) {
                Log.w(TAG, "Notification listener intent failed: $intent", error)
            }
        }

        // Fallback: open the application details page so the user can find notification access.
        return try {
            val fallback = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:${context.packageName}")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(fallback)
            true
        } catch (error: ActivityNotFoundException) {
            Log.e(TAG, "Notification listener settings not found", error)
            false
        }
    }

    fun requestAccessibility(context: Context): Boolean {
        return try {
            val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
            true
        } catch (error: ActivityNotFoundException) {
            Log.e(TAG, "Accessibility settings not found", error)
            false
        }
    }
}
