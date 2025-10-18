package com.example.willup.appblocker

import android.os.Build
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.accessibilityservice.AccessibilityService
import android.util.Log
import android.util.Patterns
import com.example.willup.appblocker.AppBlockerPlugin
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

    fun extractUrl(service: AccessibilityService, event: AccessibilityEvent): String? {
        event.text?.forEach { sequence ->
            sequence?.toString()?.let { candidate ->
                sanitize(candidate)?.let { return it }
            }
        }
        event.contentDescription?.toString()?.let { description ->
            sanitize(description)?.let { return it }
        }
        event.source?.let { source ->
            try {
                maybeExtractFromNode(source)?.let { return it }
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
                maybeExtractFromNode(node)?.let {
                    if (AppBlockerPlugin.isDebugLoggingEnabled()) {
                        Log.d("AppBlockerWebInspector", "extracted url=$it from tree")
                    }
                    return it
                }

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

    private fun maybeExtractFromNode(node: AccessibilityNodeInfo): String? {
        val viewId = node.viewIdResourceName?.lowercase(Locale.getDefault()) ?: ""
        val matchesKnownField = knownUrlFields.any { viewId.contains(it) }
        val text = node.text?.toString()
        val desc = node.contentDescription?.toString()
        val hint = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            node.hintText?.toString()
        } else {
            null
        }

        if (matchesKnownField) {
            sanitize(text)?.let { return it }
            sanitize(desc)?.let { return it }
            sanitize(hint)?.let { return it }
        } else {
            sanitize(text)?.let { return it }
            sanitize(desc)?.let { return it }
            sanitize(hint)?.let { return it }
        }

        val extras = node.extras
        if (extras != null) {
            sanitize(extras.getCharSequence("AccessibilityNodeInfo.roleDescription")?.toString())
                ?.let { return it }
        }

        if (matchesKnownField && AppBlockerPlugin.isDebugLoggingEnabled()) {
            Log.d("AppBlockerWebInspector", "known field hit without url viewId=$viewId text=$text desc=$desc")
        }
        return null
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
