package com.example.willup.appblocker

import android.accessibilityservice.AccessibilityService
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityEvent.TYPE_VIEW_FOCUSED
import android.view.accessibility.AccessibilityEvent.TYPE_VIEW_SCROLLED
import android.view.accessibility.AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED
import android.view.accessibility.AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
import android.view.accessibility.AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED
import android.view.accessibility.AccessibilityEvent.TYPE_WINDOWS_CHANGED

class AppBlockerAccessibilityService : AccessibilityService() {
    override fun onServiceConnected() {
        super.onServiceConnected()
        Log.d(TAG, "AppBlockerAccessibilityService connected")
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent) {
        if (!AppBlockerPlugin.hasActiveMode()) {
            return
        }
        val packageName = event.packageName?.toString() ?: return
        if (packageName == this.packageName) {
            log("Ignoring event from self: ${eventTypeName(event.eventType)}")
            return
        }

        val eventType = event.eventType
        log(
            "event=${eventTypeName(eventType)} pkg=$packageName class=${event.className} text=${event.text}"
        )

        if (AppBlockerPlugin.shouldBlockApp(packageName)) {
            val emitTelemetry = AppBlockerPlugin.recordBlockAttempt(packageName, TARGET_APP)
            handleBlock(packageName, TARGET_APP, event, emitTelemetry)
            return
        }

        if (shouldInspectForWeb(eventType)) {
            WebNavigationInspector.extractUrl(this, event)?.let { url ->
                log("urlCandidate=$url")
                if (AppBlockerPlugin.shouldBlockWebsite(url)) {
                    val emitTelemetry = AppBlockerPlugin.recordBlockAttempt(url, TARGET_WEBSITE)
                    handleBlock(url, TARGET_WEBSITE, event, emitTelemetry)
                }
            }
        }
    }

    private fun handleBlock(
        targetId: String,
        targetType: String,
        event: AccessibilityEvent,
        emitTelemetry: Boolean,
    ) {
        val surface = surfaceForEvent(event)
        val handler = Handler(Looper.getMainLooper())
        val attemptedBack = targetType == TARGET_WEBSITE &&
            performGlobalAction(GLOBAL_ACTION_BACK)

        if (targetType != TARGET_WEBSITE || !attemptedBack) {
            // For apps, or when browser back is unavailable, fall back to home.
            val homeResult = performGlobalAction(GLOBAL_ACTION_HOME)
            log("GLOBAL_ACTION_HOME result=$homeResult for $targetType")
        }

        log("blocking target=$targetId type=$targetType surface=$surface attemptedBack=$attemptedBack")
        if (emitTelemetry) {
            AppBlockerPlugin.emitBlockEvent(targetId, targetType, surface)
        }

        // Allow the system action to complete before foregrounding our UI.
        val launchDelay = if (targetType == TARGET_WEBSITE) 180L else 120L
        handler.postDelayed({
            AppBlockerPlugin.launchModeSession()
        }, launchDelay)

        if (AppBlockerPlugin.isStrictMode()) {
            handler.postDelayed({
                performGlobalAction(GLOBAL_ACTION_DISMISS_NOTIFICATION_SHADE)
            }, launchDelay + 80L)
        }
    }

    private fun surfaceForEvent(event: AccessibilityEvent): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
            event.eventType == TYPE_WINDOWS_CHANGED) {
            return SURFACE_SPLIT
        }
        val className = event.className?.toString()?.lowercase()
        if (className?.contains("popup") == true || className?.contains("dialog") == true) {
            return SURFACE_POPUP
        }
        if (className?.contains("webview") == true) {
            return SURFACE_WEBVIEW
        }
        return SURFACE_FULL
    }

    override fun onInterrupt() {
        Log.d(TAG, "AppBlockerAccessibilityService interrupted")
    }

    private fun shouldInspectForWeb(eventType: Int): Boolean {
        return when (eventType) {
            TYPE_WINDOW_STATE_CHANGED,
            TYPE_WINDOWS_CHANGED,
            TYPE_WINDOW_CONTENT_CHANGED,
            TYPE_VIEW_TEXT_CHANGED,
            TYPE_VIEW_FOCUSED,
            TYPE_VIEW_SCROLLED -> true
            else -> false
        }
    }

    private fun eventTypeName(type: Int): String {
        return when (type) {
            TYPE_WINDOW_STATE_CHANGED -> "TYPE_WINDOW_STATE_CHANGED"
            TYPE_WINDOWS_CHANGED -> "TYPE_WINDOWS_CHANGED"
            TYPE_WINDOW_CONTENT_CHANGED -> "TYPE_WINDOW_CONTENT_CHANGED"
            TYPE_VIEW_TEXT_CHANGED -> "TYPE_VIEW_TEXT_CHANGED"
            TYPE_VIEW_FOCUSED -> "TYPE_VIEW_FOCUSED"
            TYPE_VIEW_SCROLLED -> "TYPE_VIEW_SCROLLED"
            else -> "EVENT_$type"
        }
    }

    private fun log(message: String) {
        if (AppBlockerPlugin.isDebugLoggingEnabled()) {
            Log.d(TAG, message)
        }
    }

    companion object {
        private const val TAG = "AppBlockerService"
        private const val TARGET_APP = "app"
        private const val TARGET_WEBSITE = "website"
        private const val SURFACE_FULL = "fullScreen"
        private const val SURFACE_SPLIT = "splitScreen"
        private const val SURFACE_POPUP = "popUp"
        private const val SURFACE_WEBVIEW = "webView"
    }
}
