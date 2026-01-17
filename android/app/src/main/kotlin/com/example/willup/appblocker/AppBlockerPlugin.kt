package com.example.willup.appblocker

import android.app.AppOpsManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import android.text.TextUtils
import android.util.Log
import android.util.Base64
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import android.os.Handler
import android.os.Looper
import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.content.pm.ResolveInfo
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import java.net.IDN
import java.time.Instant
import java.time.format.DateTimeFormatter
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CopyOnWriteArraySet
import java.util.concurrent.Executors

private const val METHOD_CHANNEL = "com.willup.app_blocker/service"
private const val EVENT_CHANNEL = "com.willup.app_blocker/service/events"
private const val APPS_EVENT_CHANNEL = "com.willup.app_blocker/apps/events"
private const val TAG = "AppBlockerPlugin"
private const val SESSION_NOTIFICATION_TITLE = "Session active"

object AppBlockerPlugin : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
    private lateinit var context: Context
    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel
    private lateinit var appsEventChannel: EventChannel

    private var eventSink: EventChannel.EventSink? = null
    private var appsEventSink: EventChannel.EventSink? = null

    private val blockedApps = CopyOnWriteArraySet<String>()
    private val blockedWebsiteHosts = CopyOnWriteArraySet<String>()
    private val installedAppsCache = ConcurrentHashMap<String, Map<String, Any?>>()
    private val appQueryExecutor = Executors.newSingleThreadExecutor()

    private var activeModeId: String? = null
    private var activeModeName: String? = null
    private var strictMode: Boolean = false
    private var packageObserver: BroadcastReceiver? = null
    private var lastModeSessionLaunch = 0L
    private val recentBlocks = mutableMapOf<String, Long>()
    private var debugLogging = false
    private var defaultDebugLogging = false

    fun register(applicationContext: Context, messenger: BinaryMessenger) {
        context = applicationContext
        defaultDebugLogging =
            (applicationContext.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        debugLogging = defaultDebugLogging
        methodChannel = MethodChannel(messenger, METHOD_CHANNEL)
        methodChannel.setMethodCallHandler(this)

        eventChannel = EventChannel(messenger, EVENT_CHANNEL)
        eventChannel.setStreamHandler(this)

        appsEventChannel = EventChannel(messenger, APPS_EVENT_CHANNEL)
        appsEventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                appsEventSink = events
                ensurePackageObserver()
            }

            override fun onCancel(arguments: Any?) {
                appsEventSink = null
                teardownPackageObserver()
            }
        })
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "initializeService" -> handleInitialize(call, result)
            "updateTargets" -> handleUpdateTargets(call, result)
            "stopService" -> handleStop(call, result)
            "startForegroundNotification" -> handleStartForegroundNotification(call, result)
            "stopForegroundNotification" -> handleStopForegroundNotification(call, result)
            "checkPermissions" -> handleCheckPermissions(result)
            "requestPermissions" -> handleRequestPermissions(call, result)
            "listInstalledApps" -> handleListInstalledApps(call, result)
            "setDebugLoggingEnabled" -> handleSetDebugLogging(call, result)
            else -> result.notImplemented()
        }
    }

    private fun handleInitialize(call: MethodCall, result: MethodChannel.Result) {
        val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any?>()
        val incomingModeId = args["modeId"] as? String
        val sameSession = incomingModeId != null && incomingModeId == activeModeId
        activeModeId = incomingModeId
        activeModeName = args["modeName"] as? String
        strictMode = args["strict"] as? Boolean ?: false
        updateTargetsFromArgs(args["targets"], preserveRecentBlocks = sameSession)
        if (!sameSession) {
            lastModeSessionLaunch = 0L
            recentBlocks.clear()
        }
        log("initializeService modeId=$activeModeId strict=$strictMode apps=${blockedApps.size} websites=${blockedWebsiteHosts.size}")

        val granted = permissionSnapshot()

        if (!activeModeId.isNullOrEmpty()) {
            AppBlockerForegroundService.start(
                context,
                activeModeId,
                activeModeName ?: "Focus mode",
                notificationTitle = SESSION_NOTIFICATION_TITLE,
                strictMode = strictMode,
            )
        }

        result.success(
            mapOf(
                "status" to "ok",
                "granted" to granted,
            ),
        )
    }

    private fun handleUpdateTargets(call: MethodCall, result: MethodChannel.Result) {
        val args = call.arguments as? Map<*, *>
        updateTargetsFromArgs(args?.get("targets"), preserveRecentBlocks = true)
        log("updateTargets apps=${blockedApps.size} websites=${blockedWebsiteHosts.size}")
        result.success(mapOf("status" to "ok"))
    }

    private fun handleStop(call: MethodCall, result: MethodChannel.Result) {
        val modeId = call.argument<String>("modeId")
        performStop(modeId, true)
        clearStoredSession()
        result.success(mapOf("status" to "ok"))
    }

    private fun handleStartForegroundNotification(call: MethodCall, result: MethodChannel.Result) {
        activeModeId = call.argument<String>("modeId")
        activeModeName = call.argument<String>("modeName")
        strictMode = call.argument<Boolean>("strictMode") ?: false
        blockedApps.clear()
        blockedWebsiteHosts.clear()
        lastModeSessionLaunch = 0L
        recentBlocks.clear()
        AppBlockerForegroundService.start(
            context,
            activeModeId,
            activeModeName ?: "Focus mode",
            notificationTitle = SESSION_NOTIFICATION_TITLE,
            strictMode = strictMode,
        )
        result.success(mapOf("status" to "ok"))
    }

    private fun handleStopForegroundNotification(call: MethodCall, result: MethodChannel.Result) {
        val modeId = call.argument<String>("modeId")
        if (modeId == null || modeId == activeModeId) {
            activeModeId = null
            activeModeName = null
            strictMode = false
            blockedApps.clear()
            blockedWebsiteHosts.clear()
            lastModeSessionLaunch = 0L
            recentBlocks.clear()
        }
        AppBlockerForegroundService.stop(context)
        result.success(mapOf("status" to "ok"))
    }

    private fun handleRequestPermissions(call: MethodCall, result: MethodChannel.Result) {
        val permissions = call.argument<List<String>>("permissions") ?: emptyList()
        Log.d(TAG, "handleRequestPermissions called with: $permissions")
        val missing = mutableListOf<String>()
        permissions.forEach { permission ->
            Log.d(TAG, "Requesting permission: $permission")
            when (permission) {
                "usage" -> {
                    val success = PermissionNavigator.requestUsageAccess(context)
                    Log.d(TAG, "Usage access request result: $success")
                    if (!success) missing.add("usage")
                }
                "notification" -> {
                    val success = PermissionNavigator.requestNotificationListener(context)
                    Log.d(TAG, "Notification listener request result: $success")
                    if (!success) missing.add("notification")
                }
                "accessibility" -> {
                    val success = PermissionNavigator.requestAccessibility(context)
                    Log.d(TAG, "Accessibility request result: $success")
                    if (!success) missing.add("accessibility")
                }
                else -> {
                    Log.w(TAG, "Unknown permission: $permission")
                }
            }
        }
        Log.d(TAG, "Request complete - missing: $missing")
        result.success(
            mapOf(
                "status" to "ok",
                "missing" to missing,
            ),
        )
    }

    private fun handleCheckPermissions(result: MethodChannel.Result) {
        result.success(
            mapOf(
                "status" to "ok",
                "granted" to permissionSnapshot(),
            ),
        )
    }

    private fun handleListInstalledApps(call: MethodCall, result: MethodChannel.Result) {
        val includeSystem = call.argument<Boolean>("includeSystemApps") ?: false
        appQueryExecutor.execute {
            try {
                val apps = queryLaunchableApps(includeSystem)
                Handler(Looper.getMainLooper()).post {
                    result.success(
                        mapOf(
                            "status" to "ok",
                            "apps" to apps,
                        ),
                    )
                }
            } catch (error: Exception) {
                Log.e(TAG, "Failed to list installed apps", error)
                Handler(Looper.getMainLooper()).post {
                    result.error(
                        "list_installed_apps_failed",
                        error.message,
                        null,
                    )
                }
            }
        }
    }

    private fun handleSetDebugLogging(call: MethodCall, result: MethodChannel.Result) {
        val enabled = call.argument<Boolean>("enabled") ?: defaultDebugLogging
        debugLogging = enabled
        Log.i(TAG, "Debug logging ${if (enabled) "enabled" else "disabled"}")
        result.success(mapOf("status" to "ok"))
    }

    fun handleStopFromForeground() {
        val modeId = activeModeId
        performStop(modeId, false)
        clearStoredSession()
        notifySessionStopped(modeId)
    }

    private fun updateTargetsFromArgs(raw: Any?, preserveRecentBlocks: Boolean = false) {
        blockedApps.clear()
        blockedWebsiteHosts.clear()
        if (!preserveRecentBlocks) {
            recentBlocks.clear()
        }
        when (raw) {
            is List<*> -> raw.forEach { appendTarget(it) }
            is JSONArray -> {
                for (i in 0 until raw.length()) {
                    appendTarget(raw.getJSONObject(i))
                }
            }
        }
    }

    private fun appendTarget(raw: Any?) {
        val map = when (raw) {
            is Map<*, *> -> raw as Map<*, *>
            is JSONObject -> raw.toMap()
            else -> null
        } ?: return
        val id = map["id"]?.toString() ?: return
        when (map["type"]) {
            "app" -> {
                val normalized = id.lowercase(Locale.getDefault())
                blockedApps.add(normalized)
                log("target(app) added: $normalized")
            }
            "website" -> {
                normalizeDomain(id)?.let { host ->
                    blockedWebsiteHosts.add(host)
                    log("target(website) added: $host (raw=$id)")
                }
            }
        }
    }

    fun shouldBlockApp(packageName: String): Boolean {
        val normalized = packageName.lowercase(Locale.getDefault())
        val blocked = blockedApps.contains(normalized)
        if (debugLogging) {
            log("shouldBlockApp package=$normalized blocked=$blocked")
        }
        return blocked
    }

    fun shouldBlockWebsite(url: String): Boolean {
        val lowerUrl = url.lowercase(Locale.getDefault())
        val host = normalizeDomain(url)
        val blocked = when {
            host != null -> blockedWebsiteHosts.any { candidate ->
                host == candidate || host.endsWith(".$candidate")
            }
            else -> blockedWebsiteHosts.any { lowerUrl.contains(it) }
        }
        if (debugLogging) {
            log("shouldBlockWebsite url=$lowerUrl host=$host blocked=$blocked")
        }
        return blocked
    }

    fun hasActiveMode(): Boolean = activeModeId != null

    fun isStrictMode(): Boolean = strictMode

    fun emitBlockEvent(targetId: String, targetType: String, surface: String) {
        val modeId = activeModeId ?: return
        val payload = mapOf(
            "modeId" to modeId,
            "targetId" to targetId,
            "targetType" to targetType,
            "surface" to surface,
            "timestamp" to DateTimeFormatter.ISO_INSTANT.format(Instant.now()),
        )
        log("emitBlockEvent target=$targetId type=$targetType surface=$surface")
        eventSink?.success(payload)
    }

    fun isUsageAccessGranted(): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = appOps.unsafeCheckOpNoThrow(
            AppOpsManager.OPSTR_GET_USAGE_STATS,
            android.os.Process.myUid(),
            context.packageName,
        )
        return mode == AppOpsManager.MODE_ALLOWED
    }

    fun isNotificationListenerEnabled(): Boolean {
        val flat = Settings.Secure.getString(context.contentResolver, "enabled_notification_listeners")
        if (TextUtils.isEmpty(flat)) {
            return false
        }
        val packageName = context.packageName
        return flat!!.split(":").any {
            val componentName = ComponentName.unflattenFromString(it)
            componentName?.packageName == packageName
        }
    }

    fun isAccessibilityEnabled(): Boolean {
        val serviceId = ComponentName(context, AppBlockerAccessibilityService::class.java)
        val enabledServices = Settings.Secure.getString(
            context.contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
        ) ?: return false
        return enabledServices.split(":").any {
            val component = ComponentName.unflattenFromString(it)
            component == serviceId
        }
    }

    private fun queryLaunchableApps(includeSystemApps: Boolean): List<Map<String, Any?>> {
        val packageManager = context.packageManager
        val intent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val resolveInfos: List<ResolveInfo> = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.queryIntentActivities(
                intent,
                PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_ALL.toLong()),
            )
        } else {
            @Suppress("DEPRECATION")
            packageManager.queryIntentActivities(intent, PackageManager.MATCH_ALL)
        }

        val apps = mutableMapOf<String, LaunchableApp>()
        resolveInfos.forEach { info ->
            buildLaunchableApp(info, packageManager)?.let { app ->
                apps[app.packageName] = app
                installedAppsCache[app.packageName] = app.toMap()
            }
        }

        val ordered = apps.values.sortedWith(
            compareBy<LaunchableApp> { it.isSystemApp }.thenBy { it.label.lowercase(Locale.getDefault()) },
        )

        val filtered = if (includeSystemApps) ordered else ordered.filter { !it.isSystemApp }
        return filtered.map { it.toMap() }
    }

    private fun buildLaunchableApp(info: ResolveInfo, packageManager: PackageManager): LaunchableApp? {
        val activityInfo = info.activityInfo ?: return null
        val applicationInfo = activityInfo.applicationInfo ?: return null
        val packageName = applicationInfo.packageName ?: return null
        val isSystem = (applicationInfo.flags and ApplicationInfo.FLAG_SYSTEM) != 0 ||
            (applicationInfo.flags and ApplicationInfo.FLAG_UPDATED_SYSTEM_APP) != 0
        val label = info.loadLabel(packageManager)?.toString() ?: packageName

        val cached = installedAppsCache[packageName]
        val cachedIcon = cached?.get("iconBase64") as? String
        val iconBase64 = cachedIcon ?: drawableToBase64(info.loadIcon(packageManager))

        return LaunchableApp(
            packageName = packageName,
            label = label,
            isSystemApp = isSystem,
            iconBase64 = iconBase64,
        )
    }

    private fun drawableToBase64(drawable: Drawable?): String? {
        drawable ?: return null
        val bitmap: Bitmap = when (drawable) {
            is BitmapDrawable -> drawable.bitmap
            else -> {
                val width = if (drawable.intrinsicWidth > 0) drawable.intrinsicWidth else 96
                val height = if (drawable.intrinsicHeight > 0) drawable.intrinsicHeight else 96
                val bmp = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(bmp)
                drawable.setBounds(0, 0, canvas.width, canvas.height)
                drawable.draw(canvas)
                bmp
            }
        }

        val output = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 90, output)
        return Base64.encodeToString(output.toByteArray(), Base64.NO_WRAP)
    }

    private fun ensurePackageObserver() {
        if (packageObserver != null) {
            return
        }
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_PACKAGE_ADDED)
            addAction(Intent.ACTION_PACKAGE_REMOVED)
            addAction(Intent.ACTION_PACKAGE_CHANGED)
            addDataScheme("package")
        }
        packageObserver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                val packageName = intent?.data?.schemeSpecificPart ?: return
                when (intent.action) {
                    Intent.ACTION_PACKAGE_ADDED, Intent.ACTION_PACKAGE_CHANGED -> handlePackageAddedOrUpdated(packageName)
                    Intent.ACTION_PACKAGE_REMOVED -> handlePackageRemoved(packageName)
                }
            }
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.registerReceiver(packageObserver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            context.registerReceiver(packageObserver, filter)
        }
    }

    private fun teardownPackageObserver() {
        packageObserver?.let { receiver ->
            try {
                context.unregisterReceiver(receiver)
            } catch (error: IllegalArgumentException) {
                Log.w(TAG, "Package observer already unregistered", error)
            }
        }
        packageObserver = null
    }

    private fun handlePackageAddedOrUpdated(packageName: String) {
        val packageManager = context.packageManager
        val intent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
            setPackage(packageName)
        }
        val resolveInfos: List<ResolveInfo> = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.queryIntentActivities(
                intent,
                PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_ALL.toLong()),
            )
        } else {
            @Suppress("DEPRECATION")
            packageManager.queryIntentActivities(intent, PackageManager.MATCH_ALL)
        }
        if (resolveInfos.isEmpty()) {
            handlePackageRemoved(packageName)
            return
        }
        val existed = installedAppsCache.containsKey(packageName)
        val app = buildLaunchableApp(resolveInfos.first(), packageManager) ?: return
        installedAppsCache[packageName] = app.toMap()
        emitAppInventoryEvent(if (existed) "updated" else "added", packageName, app)
    }

    private fun handlePackageRemoved(packageName: String) {
        installedAppsCache.remove(packageName)
        emitAppInventoryEvent("removed", packageName, null)
    }

    private fun emitAppInventoryEvent(event: String, packageName: String, app: LaunchableApp?) {
        val payload = mutableMapOf<String, Any?>(
            "event" to event,
            "packageName" to packageName,
        )
        if (app != null) {
            payload["app"] = app.toMap()
        }
        appsEventSink?.success(payload)
    }

    private fun permissionSnapshot(): Map<String, Boolean> = mapOf(
        "usageAccessGranted" to isUsageAccessGranted(),
        "notificationListenerGranted" to isNotificationListenerEnabled(),
        "accessibilityGranted" to isAccessibilityEnabled(),
    )

    fun onNotificationPermissionChanged(enabled: Boolean) {
        Log.d(TAG, "Notification listener permission changed: $enabled")
    }

    fun launchModeSession() {
        val modeId = activeModeId ?: run {
            Log.w(TAG, "launchModeSession requested without an active mode")
            return
        }
        val now = SystemClock.uptimeMillis()
        if (now - lastModeSessionLaunch < 500) {
            Log.d(TAG, "Skipping Mode Session launch to avoid rapid repeats")
            return
        }
        lastModeSessionLaunch = now

        val encodedModeId = Uri.encode(modeId)
        val route = "$MODE_SESSION_ROUTE?modeId=$encodedModeId&source=intercept"
        val launchIntent = context.packageManager
            .getLaunchIntentForPackage(context.packageName)
            ?.apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP,
                )
                putExtra("route", route)
                putExtra("modeId", modeId)
            }

        if (launchIntent == null) {
            Log.e(TAG, "Unable to resolve launch intent for package ${context.packageName}")
            return
        }

        try {
            log("launchModeSession route=$route")
            context.startActivity(launchIntent)
            try {
                if (this::methodChannel.isInitialized) {
                    methodChannel.invokeMethod(
                        "navigateToRoute",
                        mapOf("route" to route),
                    )
                }
            } catch (error: Exception) {
                Log.d(TAG, "Flutter engine not ready for navigation callback: ${error.message}")
            }
        } catch (error: Exception) {
            Log.e(TAG, "Failed to launch Mode Session activity: ${error.message}", error)
        }
    }

    fun recordBlockAttempt(targetId: String, targetType: String): BlockAttemptDecision {
        val key = "$targetType::$targetId".lowercase(Locale.getDefault())
        val now = SystemClock.uptimeMillis()

        val iterator = recentBlocks.entries.iterator()
        while (iterator.hasNext()) {
            val entry = iterator.next()
            if (now - entry.value > BLOCK_MEMORY_WINDOW_MS) {
                iterator.remove()
            }
        }

        val last = recentBlocks[key]
        recentBlocks[key] = now

        val actionWindow = when {
            targetType.equals("website", ignoreCase = true) -> BLOCK_WEBSITE_ACTION_WINDOW_MS
            else -> BLOCK_APP_ACTION_WINDOW_MS
        }

        val shouldHandle = last == null || now - last >= actionWindow
        val emitTelemetry = last == null || now - last >= BLOCK_EVENT_DEBOUNCE_MS

        if (!shouldHandle && last != null) {
            log("suppress duplicate handling for $key (delta=${now - last}ms)")
            return BlockAttemptDecision(false, false)
        }

        if (!emitTelemetry && last != null) {
            log("suppress duplicate telemetry for $key (delta=${now - last}ms)")
        }

        return BlockAttemptDecision(true, emitTelemetry)
    }

    fun isDebugLoggingEnabled(): Boolean = debugLogging

    private fun performStop(modeId: String?, stopService: Boolean) {
        val activeBefore = activeModeId
        val resolvedModeId = activeModeId ?: modeId
        if (activeBefore != null) {
            log("stopService for $resolvedModeId (requested=$modeId)")
        } else {
            log("stopService requested without active mode (requested=$modeId)")
        }
        activeModeId = null
        activeModeName = null
        strictMode = false
        blockedApps.clear()
        blockedWebsiteHosts.clear()
        lastModeSessionLaunch = 0L
        recentBlocks.clear()
        if (stopService) {
            AppBlockerForegroundService.stop(context)
        }
    }

    private fun notifySessionStopped(modeId: String?) {
        try {
            if (this::methodChannel.isInitialized) {
                methodChannel.invokeMethod(
                    "sessionStopped",
                    mapOf("modeId" to (modeId ?: "")),
                )
            }
        } catch (error: Exception) {
            Log.d(TAG, "Unable to notify Flutter about stop: ${error.message}")
        }
    }

    private fun clearStoredSession() {
        try {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            prefs.edit().remove("flutter.active_mode_session").apply()
        } catch (error: Exception) {
            Log.w(TAG, "Failed to clear stored session: ${error.message}")
        }
    }

    private fun normalizeDomain(raw: String?): String? {
        if (raw.isNullOrBlank()) return null
        var candidate = raw.trim().lowercase(Locale.getDefault())
        if (!candidate.startsWith("http")) {
            candidate = "https://$candidate"
        }
        return try {
            val uri = Uri.parse(candidate)
            var host = uri.host ?: return null
            host = IDN.toUnicode(host).lowercase(Locale.getDefault())
            if (host.startsWith("www.")) {
                host = host.removePrefix("www.")
            }
            host.trimEnd('.')
        } catch (error: Exception) {
            log("normalizeDomain failed for $raw -> ${error.message}")
            null
        }
    }

    private fun log(message: String) {
        if (debugLogging) {
            Log.d(TAG, message)
        }
    }

    private const val BLOCK_EVENT_DEBOUNCE_MS = 450L
    private const val BLOCK_APP_ACTION_WINDOW_MS = 1500L
    private const val BLOCK_WEBSITE_ACTION_WINDOW_MS = 4500L
    private const val BLOCK_MEMORY_WINDOW_MS = 6000L

    data class BlockAttemptDecision(
        val shouldHandle: Boolean,
        val emitTelemetry: Boolean,
    )

    private data class LaunchableApp(
        val packageName: String,
        val label: String,
        val isSystemApp: Boolean,
        val iconBase64: String?,
    ) {
        fun toMap(): Map<String, Any?> = mapOf(
            "packageName" to packageName,
            "label" to label,
            "isSystemApp" to isSystemApp,
            "iconBase64" to iconBase64,
        )
    }
}

private fun JSONObject.toMap(): Map<String, Any?> {
    val map = mutableMapOf<String, Any?>()
    val iterator = keys()
    while (iterator.hasNext()) {
        val key = iterator.next()
        map[key] = get(key)
    }
    return map
}

private const val MODE_SESSION_ROUTE = "/modes/session"
