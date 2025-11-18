package com.example.willup

import android.service.notification.NotificationListenerService

/**
 * Notification listener service required for media session access
 *
 * This service is needed to get permission to enumerate active media sessions
 * through MediaSessionManager.getActiveSessions().
 *
 * The service itself doesn't need to do anything - its presence is what grants
 * the permission to access media sessions.
 */
class NotificationListenerService : NotificationListenerService() {
    // No implementation needed - service just needs to exist for permission grant
}
