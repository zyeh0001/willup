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
import java.util.Locale

class AppBlockerAccessibilityService : AccessibilityService() {
    private var hostAppForeground = false
    private var activeWindowPackage: String? = null
    private var activeWindowId: Int? = null
    private var lastWindowUpdateMs: Long = 0L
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
        val eventType = event.eventType
        val windowId =
            event.windowId.takeUnless { it == AccessibilityEvent.INVALID_POSITION }

        if (packageName == this.packageName) {
            if (eventType == TYPE_WINDOW_STATE_CHANGED || eventType == TYPE_WINDOWS_CHANGED) {
                hostAppForeground = true
                activeWindowPackage = packageName
                activeWindowId = windowId
                handleWindowStateChangeForSuppression(packageName, event)
            }
            log("Ignoring event from self: ${eventTypeName(event.eventType)}")
            return
        }

        if (eventType == TYPE_WINDOW_STATE_CHANGED || eventType == TYPE_WINDOWS_CHANGED) {
            updateActiveWindow(packageName, windowId)
            hostAppForeground = packageName == this.packageName
            log("Host foreground=$hostAppForeground package=$packageName")
            handleWindowStateChangeForSuppression(packageName, event)
        } else if (activeWindowPackage == null) {
            updateActiveWindow(packageName, windowId, fallback = true)
        } else if (packageName != activeWindowPackage) {
            maybeAdoptActiveWindow(packageName, windowId)
        }

        val currentForeground = activeWindowPackage
        val isWindowEvent =
            eventType == TYPE_WINDOW_STATE_CHANGED || eventType == TYPE_WINDOWS_CHANGED
        if (currentForeground != null &&
            packageName != currentForeground &&
            !isWindowEvent) {
            log(
                "Ignoring event from background pkg=$packageName active=$currentForeground type=${eventTypeName(eventType)}",
            )
            return
        }
        if (activeWindowId != null &&
            windowId != null &&
            windowId != activeWindowId &&
            !isWindowEvent) {
            log(
                "Ignoring event from background window=$windowId active=${activeWindowId} pkg=$packageName type=${eventTypeName(eventType)}",
            )
            return
        }

        if (shouldSuppressEvent(packageName, event)) {
            log("Suppressing events from $packageName while blocker recovers")
            return
        }

        log(
            "event=${eventTypeName(eventType)} pkg=$packageName class=${event.className} text=${event.text}"
        )

        val inspectApps = shouldInspectAppEvent(eventType)
        val inspectWeb = shouldInspectForWeb(eventType)
        if (!inspectApps && !inspectWeb) {
            return
        }

        if (inspectApps && AppBlockerPlugin.shouldBlockApp(packageName)) {
            val decision = AppBlockerPlugin.recordBlockAttempt(packageName, TARGET_APP)
            if (!decision.shouldHandle) {
                log("Skipping duplicate app block for $packageName")
                return
            }
            handleBlock(packageName, TARGET_APP, event, decision.emitTelemetry)
            return
        }

        if (inspectWeb) {
            WebNavigationInspector.extractUrl(this, event, packageName)?.let { url ->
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
                    handleBlock(
                        url,
                        TARGET_WEBSITE,
                        event,
                        decision.emitTelemetry,
                        packageName,
                    )
                }
            }
        }
    }

    private fun handleBlock(
        targetId: String,
        targetType: String,
        event: AccessibilityEvent,
        emitTelemetry: Boolean,
        sourcePackage: String? = null,
    ) {
        val surface = surfaceForEvent(event)
        val handler = Handler(Looper.getMainLooper())
        if (targetType == TARGET_WEBSITE && sourcePackage != null) {
            suppressWebsitePackage(
                packageName = sourcePackage,
                windowId = event.windowId,
                url = targetId,
            )
        }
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

    private fun suppressWebsitePackage(packageName: String, windowId: Int, url: String) {
        suppressedPackages[packageName] = PackageSuppression(
            windowId = windowId.takeUnless { it == AccessibilityEvent.INVALID_POSITION },
            lastUrl = url.lowercase(Locale.getDefault()),
            hasLeftSurface = false,
        )
    }

    private fun shouldSuppressEvent(
        packageName: String,
        event: AccessibilityEvent,
    ): Boolean {
        val suppression = suppressedPackages[packageName] ?: return false
        val eventType = event.eventType
        val incomingWindowId = event.windowId
        val windowChanged =
            (eventType == TYPE_WINDOW_STATE_CHANGED || eventType == TYPE_WINDOWS_CHANGED) &&
                suppression.windowId != null &&
                incomingWindowId != AccessibilityEvent.INVALID_POSITION &&
                incomingWindowId != suppression.windowId
        var urlChanged = false
        if (!windowChanged &&
            suppression.lastUrl != null &&
            shouldInspectForWeb(eventType)) {
            val candidateUrl = WebNavigationInspector.extractUrl(
                this,
                event,
                packageName,
            )
            if (candidateUrl != null &&
                candidateUrl.lowercase(Locale.getDefault()) != suppression.lastUrl) {
                urlChanged = true
            }
        }
        val canRelease = if (suppression.hasLeftSurface) {
            windowChanged || urlChanged
        } else {
            urlChanged
        }
        if (canRelease) {
            suppressedPackages.remove(packageName)
            log(
                "Cleared suppression for $packageName windowChanged=$windowChanged urlChanged=$urlChanged hasLeft=${suppression.hasLeftSurface}",
            )
            return false
        }
        return true
    }

    private fun handleWindowStateChangeForSuppression(
        activePackage: String,
        event: AccessibilityEvent,
    ) {
        suppressedPackages.forEach { (packageName, suppression) ->
            if (packageName == activePackage) {
                // No action until user leaves and returns with new state.
            } else {
                suppression.hasLeftSurface = true
            }
        }
    }

    private fun shouldInspectAppEvent(eventType: Int): Boolean {
        return when (eventType) {
            TYPE_WINDOW_STATE_CHANGED,
            TYPE_WINDOWS_CHANGED -> true
            else -> false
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

    private fun updateActiveWindow(packageName: String, windowId: Int?, fallback: Boolean = false) {
        activeWindowPackage = packageName
        activeWindowId = windowId
        lastWindowUpdateMs = SystemClock.uptimeMillis()
        if (!fallback) {
            log("Active window -> pkg=$packageName id=$windowId")
        }
    }

    private fun maybeAdoptActiveWindow(packageName: String, windowId: Int?) {
        if (hostAppForeground || activeWindowPackage == this.packageName) {
            log("Skipping fallback adopt while host foreground pkg=$packageName id=$windowId")
            return
        }
        val now = SystemClock.uptimeMillis()
        // Some apps emit only content change events when switching; fall back after a short gap.
        if (now - lastWindowUpdateMs < 350L) {
            return
        }
        updateActiveWindow(packageName, windowId, fallback = true)
        hostAppForeground = packageName == this.packageName
        log("Fallback adopted window pkg=$packageName id=$windowId")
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

    private data class PackageSuppression(
        val windowId: Int?,
        val lastUrl: String?,
        var hasLeftSurface: Boolean,
    )
}
