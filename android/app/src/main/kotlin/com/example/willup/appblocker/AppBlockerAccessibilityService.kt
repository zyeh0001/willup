package com.example.willup.appblocker

import android.accessibilityservice.AccessibilityService
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityEvent.TYPE_VIEW_FOCUSED
import android.view.accessibility.AccessibilityEvent.TYPE_VIEW_SCROLLED
import android.view.accessibility.AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED
import android.view.accessibility.AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
import android.view.accessibility.AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED
import android.view.accessibility.AccessibilityEvent.TYPE_WINDOWS_CHANGED

class AppBlockerAccessibilityService : AccessibilityService() {
    private var hostAppForeground = false
    private val suppressedPackages = mutableMapOf<String, PackageSuppression>()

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
        cleanupSuppression()

        if (eventType == TYPE_WINDOW_STATE_CHANGED) {
            hostAppForeground = packageName == this.packageName
            log("Host foreground=$hostAppForeground package=$packageName")
            handleWindowStateChangeForSuppression(packageName)
        }

        if (isPackageSuppressed(packageName)) {
            log("Suppressing events from $packageName while blocker recovers")
            return
        }

        log(
            "event=${eventTypeName(eventType)} pkg=$packageName class=${event.className} text=${event.text}"
        )

        if (AppBlockerPlugin.shouldBlockApp(packageName)) {
            val decision = AppBlockerPlugin.recordBlockAttempt(packageName, TARGET_APP)
            if (!decision.shouldHandle) {
                log("Skipping duplicate app block for $packageName")
                return
            }
            handleBlock(packageName, TARGET_APP, event, decision.emitTelemetry)
            return
        }

        if (shouldInspectForWeb(eventType)) {
            WebNavigationInspector.extractUrl(this, event)?.let { url ->
                log("urlCandidate=$url")
                if (AppBlockerPlugin.shouldBlockWebsite(url)) {
                    if (hostAppForeground) {
                        log("Skipping website block for $url because host app is foreground")
                        return
                    }
                    val decision = AppBlockerPlugin.recordBlockAttempt(url, TARGET_WEBSITE)
                    if (!decision.shouldHandle) {
                        log("Skipping duplicate website block for $url")
                        return
                    }
                    handleBlock(url, TARGET_WEBSITE, event, decision.emitTelemetry)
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
        event.packageName?.toString()?.let { suppressPackage(it) }
        val attemptedBack = targetType == TARGET_WEBSITE &&
            performGlobalAction(GLOBAL_ACTION_BACK)

        if (targetType == TARGET_WEBSITE && attemptedBack) {
            handler.postDelayed({
                val homeResult = performGlobalAction(GLOBAL_ACTION_HOME)
                log("GLOBAL_ACTION_HOME (post-web) result=$homeResult")
            }, 120L)
        } else {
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

    private fun suppressPackage(packageName: String) {
        suppressedPackages[packageName] = PackageSuppression(
            hasLeftSurface = false,
            lastUpdated = SystemClock.uptimeMillis(),
        )
    }

    private fun isPackageSuppressed(packageName: String): Boolean {
        val suppression = suppressedPackages[packageName] ?: return false
        suppression.lastUpdated = SystemClock.uptimeMillis()
        return true
    }

    private fun handleWindowStateChangeForSuppression(activePackage: String) {
        val now = SystemClock.uptimeMillis()
        val iterator = suppressedPackages.entries.iterator()
        while (iterator.hasNext()) {
            val (packageName, suppression) = iterator.next()
            if (packageName == activePackage) {
                if (suppression.hasLeftSurface) {
                    iterator.remove()
                } else {
                    suppression.lastUpdated = now
                }
            } else {
                suppression.hasLeftSurface = true
                suppression.lastUpdated = now
            }
        }
    }

    private fun cleanupSuppression() {
        val now = SystemClock.uptimeMillis()
        val iterator = suppressedPackages.entries.iterator()
        while (iterator.hasNext()) {
            val entry = iterator.next()
            if (now - entry.value.lastUpdated > SUPPRESSION_MAX_DURATION_MS) {
                iterator.remove()
            }
        }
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
        private const val SUPPRESSION_MAX_DURATION_MS = 30_000L
    }

    private data class PackageSuppression(
        var hasLeftSurface: Boolean,
        var lastUpdated: Long,
    )
}
