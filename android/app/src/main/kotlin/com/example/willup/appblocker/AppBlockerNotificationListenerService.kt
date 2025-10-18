package com.example.willup.appblocker

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log

/**
 * Notification listener service required so Android surfaces WillUp in the
 * notification access settings. We do not need to intercept notifications yet,
 * but we log lifecycle events to help diagnose OEM quirks.
 */
class AppBlockerNotificationListenerService : NotificationListenerService() {
    override fun onListenerConnected() {
        super.onListenerConnected()
        Log.d(TAG, "Notification listener connected")
        AppBlockerPlugin.onNotificationPermissionChanged(true)
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        Log.d(TAG, "Notification listener disconnected")
        AppBlockerPlugin.onNotificationPermissionChanged(false)
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        // No-op for now; AppBlocker relies on accessibility and usage access.
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification) {
        // No-op.
    }

    companion object {
        private const val TAG = "AppBlockerNotifService"
    }
}
