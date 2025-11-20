package com.example.willup.appblocker

import android.os.Build
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.accessibilityservice.AccessibilityService
import android.util.Log
import android.util.Patterns
import java.util.ArrayDeque
import java.util.Locale

object WebNavigationInspector {
    private val knownUrlFields = listOf(
        "url",
        "address",
        "search",
        "omnibox",
        "location",
        "awesome",
        "toolbar",
        "urlbar",
        "search_or_type",
        "addressbar",
    )

    private val webPackages = setOf(
        "com.android.chrome",
        "com.chrome.beta",
        "com.chrome.dev",
        "com.chrome.canary",
        "com.sec.android.app.sbrowser",
        "org.mozilla.firefox",
        "com.microsoft.emmx",
        "com.opera.browser",
        "com.opera.browser.beta",
        "com.brave.browser",
        "com.vivaldi.browser",
        "com.ecosia.android",
        "com.qwant.liberty",
        "org.chromium.webview_shell",
        "com.google.android.webview",
        // common in-app browsers
        "com.facebook.orca",
        "com.facebook.katana",
        "com.instagram.android",
        "com.whatsapp",
        "jp.naver.line.android",
        "com.snapchat.android",
        "com.twitter.android",
        "com.discord",
        "com.reddit.frontpage",
    )

    fun extractUrl(
        service: AccessibilityService,
        event: AccessibilityEvent,
        packageName: String?,
    ): String? {
        val pkg = packageName?.lowercase(Locale.getDefault()) ?: ""
        val className = event.className?.toString()?.lowercase(Locale.getDefault()) ?: ""
        val canUseLooseInspection = webPackages.contains(pkg)

        // Only accept top-level event text/description if it looks like an address/search field.
        if (isLikelyUrlField(
                viewId = null,
                className = className,
                roleDescription = null,
                relaxed = canUseLooseInspection,
            )
        ) {
            event.text?.forEach { sequence ->
                sequence?.toString()?.let { candidate ->
                    sanitize(candidate)?.let { return it }
                }
            }
            event.contentDescription?.toString()?.let { description ->
                sanitize(description)?.let { return it }
            }
        }

        event.source?.let { source ->
            try {
                maybeExtractFromNode(source, canUseLooseInspection)?.let { return it }
            } finally {
                source.recycle()
            }
        }
        val root = service.rootInActiveWindow ?: return null
        try {
            val queue: ArrayDeque<AccessibilityNodeInfo> = ArrayDeque()
            queue.add(root)
            while (queue.isNotEmpty()) {
                val node = queue.removeFirst()
                maybeExtractFromNode(node, canUseLooseInspection)
                    ?.let { return it }

                for (i in 0 until node.childCount) {
                    val child = node.getChild(i)
                    if (child != null) {
                        queue.add(child)
                    }
                }
                node.recycle()
            }
        } finally {
            root.recycle()
        }
        return null
    }

    private fun maybeExtractFromNode(
        node: AccessibilityNodeInfo,
        relaxed: Boolean,
    ): String? {
        val viewId = node.viewIdResourceName?.lowercase(Locale.getDefault()) ?: ""
        val className = node.className?.toString()?.lowercase(Locale.getDefault()) ?: ""
        val extras = node.extras
        val role = extras?.getCharSequence("AccessibilityNodeInfo.roleDescription")
            ?.toString()
            ?.lowercase(Locale.getDefault())
        if (!isLikelyUrlField(viewId, className, role, relaxed)) {
            return null
        }

        val text = node.text?.toString()
        val desc = node.contentDescription?.toString()
        val hint = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            node.hintText?.toString()
        } else {
            null
        }

        sanitize(text)?.let { return it }
        sanitize(desc)?.let { return it }
        sanitize(hint)?.let { return it }
        sanitize(role)?.let { return it }

        if (AppBlockerPlugin.isDebugLoggingEnabled()) {
            Log.d(
                "AppBlockerWebInspector",
                "url field hit without url viewId=$viewId class=$className text=$text desc=$desc",
            )
        }
        return null
    }

    private fun isLikelyUrlField(
        viewId: String?,
        className: String?,
        roleDescription: String?,
        relaxed: Boolean,
    ): Boolean {
        val viewIdLower = viewId?.lowercase(Locale.getDefault()) ?: ""
        val classLower = className?.lowercase(Locale.getDefault()) ?: ""
        val roleLower = roleDescription?.lowercase(Locale.getDefault()) ?: ""
        val matchesKnownField = knownUrlFields.any { viewIdLower.contains(it) }
        val looksLikeAddress =
            viewIdLower.contains("url") ||
                viewIdLower.contains("address") ||
                viewIdLower.contains("search") ||
                classLower.contains("edittext") ||
                classLower.contains("autocomplete") ||
                classLower.contains("omnibox") ||
                roleLower.contains("address") ||
                roleLower.contains("url")
        if (matchesKnownField || looksLikeAddress) {
            return true
        }
        if (relaxed && (classLower.contains("webview") || classLower.contains("browser"))) {
            return true
        }
        return false
    }

    private fun sanitize(candidate: String?): String? {
        if (candidate.isNullOrBlank()) {
            return null
        }
        val trimmed = candidate
            .trim()
            .trim('<', '>', '"', '\'', '(', ')')
            .replace("\u202E", "") // strip RTL overrides that can break parsing

        val matcher = Patterns.WEB_URL.matcher(trimmed)
        if (matcher.find()) {
            var url = matcher.group()?.trim() ?: return null
            if (url.startsWith("about:blank", true)) {
                return null
            }
            if (!url.startsWith("http", true)) {
                url = "https://$url"
            }
            return url.lowercase(Locale.getDefault())
        }
        return null
    }
}
