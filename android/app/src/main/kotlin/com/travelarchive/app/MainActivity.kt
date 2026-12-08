package com.travelarchive.app

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Bundle
import android.os.Build
import android.os.StatFs
import android.util.AtomicFile
import android.util.Log
import android.webkit.WebView
import com.google.android.play.core.assetpacks.AssetPackManager
import com.google.android.play.core.assetpacks.AssetPackManagerFactory
import com.google.android.play.core.assetpacks.AssetPackState
import com.google.android.play.core.assetpacks.AssetPackStateUpdateListener
import com.google.android.play.core.assetpacks.model.AssetPackStatus
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val ioExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private val assetPackManager: AssetPackManager by lazy(LazyThreadSafetyMode.NONE) {
        AssetPackManagerFactory.getInstance(this)
    }
    private val pendingCjkFontResults = mutableMapOf<String, MutableList<MethodChannel.Result>>()
    private val cjkFontConfirmation = CjkFontDownloadConfirmation(
        show = { accepted, failed ->
            assetPackManager.showConfirmationDialog(this)
                .addOnSuccessListener { accepted(it == RESULT_OK) }
                .addOnFailureListener { failed(it) }
        },
        resume = { packs -> packs.forEach { fetchCjkFontPack(it) } },
        reject = { packs, error ->
            packs.forEach { pack ->
                failPendingCjkFontPack(
                    pack,
                    if (error == null) "cjk_font_download_cancelled" else "cjk_font_confirmation_failed",
                    if (error == null) "The CJK PDF font download was cancelled."
                    else "The CJK PDF font download confirmation could not be shown.",
                    null,
                )
            }
        },
    )
    private val cjkFontPackListener = AssetPackStateUpdateListener { state ->
        runOnUiThread { handleCjkFontPackState(state) }
    }

    private fun handleCjkFontPackState(state: AssetPackState) {
        if (state.name() !in pendingCjkFontResults) return
        when (state.status()) {
            AssetPackStatus.COMPLETED -> resolvePendingCjkFontPack(state.name())
            AssetPackStatus.FAILED -> failPendingCjkFontPack(
                state.name(),
                "cjk_font_download_failed",
                "The CJK PDF font could not be downloaded.",
                state.errorCode(),
            )
            AssetPackStatus.CANCELED -> failPendingCjkFontPack(
                state.name(),
                "cjk_font_download_cancelled",
                "The CJK PDF font download was cancelled.",
                null,
            )
            AssetPackStatus.WAITING_FOR_WIFI,
            AssetPackStatus.REQUIRES_USER_CONFIRMATION -> cjkFontConfirmation.request(state.name())
        }
    }
    private var pendingBackupSaveResult: MethodChannel.Result? = null
    private var pendingBackupSource: File? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        StartupTrace.mark("activity_on_create_begin")
        super.onCreate(savedInstanceState)
        assetPackManager.registerListener(cjkFontPackListener)
        StartupTrace.mark("activity_on_create_end")
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        StartupTrace.mark("configure_flutter_engine_begin")
        super.configureFlutterEngine(flutterEngine)
        StartupTrace.mark("configure_flutter_engine_plugins_registered")

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "memorymap/photo_permissions",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasMediaLocationPermission" -> result.success(
                    Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
                        checkSelfPermission(android.Manifest.permission.ACCESS_MEDIA_LOCATION) ==
                        android.content.pm.PackageManager.PERMISSION_GRANTED
                )
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            GEO_PACKAGES_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                GET_GEO_PACKAGE_LOCATION_METHOD -> {
                    val locale = call.argument<String>("locale")?.lowercase() ?: "en"
                    resultGeoPackageLocation(locale, result)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CJK_FONTS_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                GET_CJK_FONT_PATH_METHOD -> {
                    val locale = call.argument<String>("locale")?.lowercase() ?: ""
                    resultCjkFontPath(locale, result)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BACKUP_FILES_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                SAVE_BACKUP_TO_FILES_METHOD -> {
                    if (pendingBackupSaveResult != null) {
                        result.error("backup_save_busy", "A backup save is already open.", null)
                        return@setMethodCallHandler
                    }
                    val sourcePath = call.argument<String>("sourcePath")
                    val displayName = call.argument<String>("displayName")
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    val source = sourcePath?.let(::File)
                    if (source == null || !source.isFile) {
                        result.error("backup_save_missing", "The prepared backup file is unavailable.", null)
                        return@setMethodCallHandler
                    }
                    pendingBackupSaveResult = result
                    pendingBackupSource = source
                    startActivityForResult(
                        Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = mimeType
                            putExtra(Intent.EXTRA_TITLE, displayName ?: source.name)
                        },
                        BACKUP_SAVE_REQUEST,
                    )
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            OFFLINE_STORAGE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                AVAILABLE_BYTES_METHOD -> result.success(StatFs(filesDir.absolutePath).availableBytes)
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            OFFLINE_NETWORK_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                CURRENT_NETWORK_METHOD -> result.success(currentOfflineNetworkKind())
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PERFORMANCE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                STARTUP_MARK_METHOD -> {
                    val name = call.argument<String>("name")
                    if (name.isNullOrBlank() || !SAFE_PERFORMANCE_MARK.matches(name)) {
                        result.error("startup_mark_invalid", "Invalid startup mark.", null)
                    } else {
                        StartupTrace.markDart(name, call.argument<Number>("dartElapsedMs")?.toLong())
                        result.success(null)
                    }
                }
                STARTUP_TIMELINE_METHOD -> result.success(StartupTrace.snapshot())
                FIRST_USEFUL_HOME_METHOD -> {
                    StartupTrace.mark("first_useful_home")
                    reportFullyDrawn()
                    result.success(null)
                }
                ENABLE_WEBVIEW_DEBUGGING_METHOD -> {
                    val debuggable = applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0
                    WebView.setWebContentsDebuggingEnabled(debuggable)
                    result.success(debuggable)
                }
                SET_ATLAS_FRAME_RATE_MODE_METHOD -> {
                    val mode = call.argument<String>("mode") ?: "idle"
                    if (mode !in ATLAS_FRAME_RATE_MODES) {
                        result.error("atlas_frame_rate_mode_invalid", "Unknown Atlas mode.", null)
                    } else {
                        result.success(applyAtlasFrameRatePreference(mode))
                    }
                }
                GET_ATLAS_CAPABILITIES_METHOD -> result.success(readAtlasCapabilities())
                OPERATION_RECOVERY_MARKER_READ_METHOD -> result.success(
                    operationRecoveryPreferences().getBoolean(
                        OPERATION_RECOVERY_REQUIRED_KEY,
                        false,
                    ),
                )
                OPERATION_RECOVERY_MARKER_SET_METHOD -> result.success(
                    operationRecoveryPreferences()
                        .edit()
                        .putBoolean(OPERATION_RECOVERY_REQUIRED_KEY, true)
                        .commit(),
                )
                OPERATION_RECOVERY_MARKER_CLEAR_METHOD -> result.success(
                    operationRecoveryPreferences()
                        .edit()
                        .putBoolean(OPERATION_RECOVERY_REQUIRED_KEY, false)
                        .commit(),
                )
                OPERATION_RECOVERY_PROTOCOL_READ_METHOD -> result.success(
                    operationRecoveryPreferences().getBoolean(
                        OPERATION_RECOVERY_PROTOCOL_KEY,
                        false,
                    ),
                )
                OPERATION_RECOVERY_PROTOCOL_SET_METHOD -> result.success(
                    operationRecoveryPreferences()
                        .edit()
                        .putBoolean(OPERATION_RECOVERY_PROTOCOL_KEY, true)
                        .commit(),
                )
                else -> result.notImplemented()
            }
        }
        StartupTrace.mark("configure_flutter_engine_channels_ready")
    }

    override fun onFlutterUiDisplayed() {
        super.onFlutterUiDisplayed()
        StartupTrace.mark("flutter_ui_displayed")
    }

    private fun operationRecoveryPreferences() = getSharedPreferences(
        OPERATION_RECOVERY_PREFERENCES,
        Context.MODE_PRIVATE,
    )

    @Suppress("DEPRECATION")
    private fun readAtlasCapabilities(): Map<String, Any> {
        val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val memoryInfo = ActivityManager.MemoryInfo()
        activityManager.getMemoryInfo(memoryInfo)
        val display = windowManager.defaultDisplay
        val currentMode = display.mode
        val supportedRates = display.supportedModes
            .map { it.refreshRate }
            .filter { it > 0f }
        val webViewMajor = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WebView.getCurrentWebViewPackage()?.versionName
                ?.substringBefore('.')
                ?.toIntOrNull() ?: 0
        } else {
            0
        }
        return mapOf(
            "isLowRamDevice" to activityManager.isLowRamDevice,
            "totalMemoryMb" to (memoryInfo.totalMem / (1024L * 1024L)).toInt(),
            "memoryClassMb" to activityManager.memoryClass,
            "apiLevel" to Build.VERSION.SDK_INT,
            "mediaPerformanceClass" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                Build.VERSION.MEDIA_PERFORMANCE_CLASS
            } else {
                0
            },
            "screenWidthPx" to currentMode.physicalWidth,
            "screenHeightPx" to currentMode.physicalHeight,
            "maxRefreshRate" to (supportedRates.maxOrNull() ?: display.refreshRate),
            "cpuCores" to Runtime.getRuntime().availableProcessors(),
            "webViewMajorVersion" to webViewMajor,
        )
    }

    @Suppress("DEPRECATION")
    private fun applyAtlasFrameRatePreference(mode: String): Map<String, Any> {
        val display = windowManager.defaultDisplay
        val supportedRates = display.supportedModes
            .map { it.refreshRate }
            .filter { it > 0f }
        val preferredRate = when (mode) {
            "interactive" -> supportedRates.maxOrNull()?.coerceAtMost(120f) ?: 0f
            "autoRotate" -> supportedRates.minByOrNull { kotlin.math.abs(it - 60f) } ?: 60f
            else -> 0f
        }
        val attributes = window.attributes
        if (kotlin.math.abs(attributes.preferredRefreshRate - preferredRate) >= 0.01f) {
            attributes.preferredRefreshRate = preferredRate
            window.attributes = attributes
        }
        Log.i(
            "AtlasFrameRate",
            "mode=$mode requestedHz=$preferredRate displayHz=${display.refreshRate} " +
                "maxSupportedHz=${supportedRates.maxOrNull() ?: display.refreshRate}",
        )
        return mapOf(
            "requestedHz" to preferredRate,
            "displayHz" to display.refreshRate,
            "maxSupportedHz" to (supportedRates.maxOrNull() ?: display.refreshRate),
        )
    }

    private fun resultGeoPackageLocation(locale: String, result: MethodChannel.Result) {
        // Local development builds can use a sideloaded catalog. Store builds
        // resolve geographic data through their packaged install-time assets.
        val isDebuggable = applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0
        if (isDebuggable) {
            val internalDebugDir = File(filesDir, "geo_vnext_debug")
            val externalDebugDir = getExternalFilesDir("geo_vnext_debug")
            val debugDir = when {
                File(internalDebugDir, GEO_CORE_FILE).isFile -> internalDebugDir
                externalDebugDir != null && File(externalDebugDir, GEO_CORE_FILE).isFile -> externalDebugDir
                else -> internalDebugDir
            }
            val debugCore = File(debugDir, GEO_CORE_FILE)
            val debugEnglish = File(debugDir, GEO_ENGLISH_FILE)

            if (debugCore.isFile && debugEnglish.isFile) {
                var current = debugEnglish
                var resolvedLocale = "en"
                if (locale != "en" && SUPPORTED_LOCALES.contains(locale)) {
                    val candidate = File(debugDir, "geo_locale_$locale.db")
                    if (candidate.isFile) {
                        current = candidate
                        resolvedLocale = locale
                    }
                }
                val seedManifest = File(debugDir, GEO_SEED_MANIFEST_FILE)
                val localeManifest = if (resolvedLocale != "en") {
                    File(debugDir, "geo_locale_${resolvedLocale}_manifest.json")
                } else seedManifest

                result.success(
                    hashMapOf(
                        "corePath" to debugCore.absolutePath,
                        "englishLocalePath" to debugEnglish.absolutePath,
                        "currentLocalePath" to current.absolutePath,
                        "seedManifestPath" to seedManifest.absolutePath,
                        "currentLocaleManifestPath" to localeManifest.absolutePath,
                        "resolvedLocale" to resolvedLocale,
                    ),
                )
                return
            }
        }

        // Install-time asset packs are exposed through Android's AssetManager.
        // The same path also supports opt-in standalone APK builds.
        val bundled = materializeInstallTimeGeoPackage(locale)
        if (bundled != null) {
            result.success(bundled)
            return
        }
        result.error(
            "geo_package_unavailable",
            "The install-time geographic catalog is unavailable.",
            null,
        )
    }

    private fun resultCjkFontPath(locale: String, result: MethodChannel.Result) {
        val packName = CJK_FONT_PACKS[locale]
        if (packName == null) {
            result.error(
                "cjk_font_locale_unsupported",
                "No on-demand PDF font is configured for this locale.",
                locale,
            )
            return
        }
        if (BuildConfig.BUNDLED_CJK_PDF_FONTS) {
            ioExecutor.execute {
                val font = runCatching { materializeBundledCjkFont(packName) }
                runOnUiThread {
                    val path = font.getOrNull()?.absolutePath
                    if (path != null) {
                        result.success(path)
                    } else {
                        result.error(
                            "cjk_font_package_invalid",
                            "The bundled CJK PDF font could not be opened.",
                            null,
                        )
                    }
                }
            }
            return
        }

        val installed = installedCjkFont(packName)
        if (installed != null) {
            result.success(installed.absolutePath)
            return
        }

        val waiters = pendingCjkFontResults.getOrPut(packName) { mutableListOf() }
        waiters.add(result)
        if (waiters.size > 1) return

        fetchCjkFontPack(packName)
    }

    private fun materializeBundledCjkFont(packName: String): File {
        val fileName = CJK_FONT_FILES.getValue(packName)
        val directory = File(cacheDir, "bundled_cjk_fonts")
        check(directory.isDirectory || directory.mkdirs())
        val destination = File(directory, fileName)
        val lastUpdateTime = packageManager.getPackageInfo(packageName, 0).lastUpdateTime
        if (destination.isFile && destination.lastModified() >= lastUpdateTime) {
            return destination
        }
        val atomic = AtomicFile(destination)
        assets.open("cjk_fonts/$fileName").use { input ->
            val output = atomic.startWrite()
            try {
                input.copyTo(output)
                atomic.finishWrite(output)
            } catch (error: Exception) {
                atomic.failWrite(output)
                throw error
            }
        }
        return destination
    }

    private fun fetchCjkFontPack(packName: String) {
        if (packName !in pendingCjkFontResults) return
        assetPackManager.fetch(listOf(packName))
            .addOnSuccessListener { states ->
                runOnUiThread {
                    if (installedCjkFont(packName) != null) {
                        resolvePendingCjkFontPack(packName)
                    } else {
                        // A repeated fetch can return an already-paused pack without
                        // a new listener event. Handle its initial state as well.
                        states.packStates()[packName]?.let(::handleCjkFontPackState)
                    }
                }
            }
            .addOnFailureListener { error ->
                runOnUiThread {
                    failPendingCjkFontPack(
                        packName,
                        "cjk_font_download_failed",
                        error.message ?: "The CJK PDF font could not be downloaded.",
                        null,
                    )
                }
            }
    }

    private fun installedCjkFont(packName: String): File? {
        val fileName = CJK_FONT_FILES[packName] ?: return null
        val location = assetPackManager.getPackLocation(packName) ?: return null
        return File(location.assetsPath(), fileName).takeIf { it.isFile }
    }

    private fun resolvePendingCjkFontPack(packName: String) {
        cjkFontConfirmation.remove(packName)
        val waiters = pendingCjkFontResults.remove(packName) ?: return
        val font = installedCjkFont(packName)
        if (font == null) {
            waiters.forEach { result ->
                result.error(
                    "cjk_font_package_invalid",
                    "The downloaded CJK PDF font package is incomplete.",
                    packName,
                )
            }
            return
        }
        waiters.forEach { it.success(font.absolutePath) }
    }

    private fun failPendingCjkFontPack(
        packName: String,
        code: String,
        message: String,
        details: Any?,
    ) {
        cjkFontConfirmation.remove(packName)
        pendingCjkFontResults.remove(packName)?.forEach { result ->
            result.error(code, message, details)
        }
    }

    private fun materializeInstallTimeGeoPackage(locale: String): HashMap<String, String>? {
        try {
            assets.open(GEO_CORE_FILE).close()
            assets.open(GEO_ENGLISH_FILE).close()
            assets.open(GEO_SEED_MANIFEST_FILE).close()
        } catch (_: Exception) {
            return null
        }

        val directory = File(noBackupFilesDir, "geo_standalone")
        if (!directory.exists() && !directory.mkdirs()) return null

        fun assetText(name: String): String =
            assets.open(name).bufferedReader(Charsets.UTF_8).use { it.readText() }

        fun copyAsset(name: String) {
            val destination = File(directory, name)
            val temporary = File(directory, ".$name.tmp")
            assets.open(name).use { input ->
                temporary.outputStream().buffered().use { output ->
                    input.copyTo(output)
                }
            }
            if (destination.exists() && !destination.delete()) {
                temporary.delete()
                throw IllegalStateException("Cannot replace $name")
            }
            if (!temporary.renameTo(destination)) {
                temporary.delete()
                throw IllegalStateException("Cannot publish $name")
            }
        }

        val seedManifest = File(directory, GEO_SEED_MANIFEST_FILE)
        val seedChanged = !seedManifest.isFile ||
            seedManifest.readText(Charsets.UTF_8) != assetText(GEO_SEED_MANIFEST_FILE)
        if (seedChanged || !File(directory, GEO_CORE_FILE).isFile ||
            !File(directory, GEO_ENGLISH_FILE).isFile) {
            copyAsset(GEO_CORE_FILE)
            copyAsset(GEO_ENGLISH_FILE)
            copyAsset(GEO_SEED_MANIFEST_FILE)
        }

        var resolvedLocale = "en"
        var current = File(directory, GEO_ENGLISH_FILE)
        var currentManifest = seedManifest
        if (locale != "en" && SUPPORTED_LOCALES.contains(locale)) {
            val localeDbName = "geo_locale_$locale.db"
            val localeManifestName = "geo_locale_${locale}_manifest.json"
            try {
                val localeManifest = File(directory, localeManifestName)
                val localeChanged = !localeManifest.isFile ||
                    localeManifest.readText(Charsets.UTF_8) != assetText(localeManifestName)
                if (localeChanged || !File(directory, localeDbName).isFile) {
                    copyAsset(localeDbName)
                    copyAsset(localeManifestName)
                }
                current = File(directory, localeDbName)
                currentManifest = localeManifest
                resolvedLocale = locale
            } catch (_: Exception) {
                // A standalone APK may intentionally include only selected
                // locales. English remains the deterministic fallback.
            }
        }

        return hashMapOf(
            "corePath" to File(directory, GEO_CORE_FILE).absolutePath,
            "englishLocalePath" to File(directory, GEO_ENGLISH_FILE).absolutePath,
            "currentLocalePath" to current.absolutePath,
            "seedManifestPath" to seedManifest.absolutePath,
            "currentLocaleManifestPath" to currentManifest.absolutePath,
            "resolvedLocale" to resolvedLocale,
        )
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != BACKUP_SAVE_REQUEST) return
        val result = pendingBackupSaveResult ?: return
        val source = pendingBackupSource
        pendingBackupSaveResult = null
        pendingBackupSource = null
        val uri = data?.data
        if (resultCode != RESULT_OK || source == null || uri == null) {
            result.success(false)
            return
        }
        ioExecutor.execute {
            runCatching {
                contentResolver.openOutputStream(uri, "w")?.use { output ->
                    FileInputStream(source).use { input -> input.copyTo(output) }
                } ?: error("The selected folder is not writable")
            }.fold(
                onSuccess = { runOnUiThread { result.success(true) } },
                onFailure = {
                    runOnUiThread {
                        result.error(
                            "backup_save_failed",
                            "The backup could not be saved to Files.",
                            null,
                        )
                    }
                },
            )
        }
    }

    private fun currentOfflineNetworkKind(): String {
        val manager = getSystemService(Context.CONNECTIVITY_SERVICE)
            as? ConnectivityManager ?: return "unknown"
        val network = manager.activeNetwork ?: return "offline"
        val capabilities = manager.getNetworkCapabilities(network) ?: return "offline"
        return when {
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "wifi"
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "mobile"
            else -> "unknown"
        }
    }

    override fun onDestroy() {
        cjkFontConfirmation.close()
        applyAtlasFrameRatePreference("idle")
        assetPackManager.unregisterListener(cjkFontPackListener)
        pendingCjkFontResults.values.flatten().forEach { result ->
            result.error(
                "cjk_font_activity_closed",
                "The CJK PDF font request was interrupted.",
                null,
            )
        }
        pendingCjkFontResults.clear()
        ioExecutor.shutdownNow()
        super.onDestroy()
    }

    companion object {
        private const val GEO_PACKAGES_CHANNEL = "com.travelarchive.app/geo_packages"
        private const val GET_GEO_PACKAGE_LOCATION_METHOD = "getGeoPackageLocation"
        private const val CJK_FONTS_CHANNEL = "com.travelarchive.app/cjk_fonts"
        private const val GET_CJK_FONT_PATH_METHOD = "getCjkFontPath"
        private const val GEO_CORE_FILE = "geo_core.db"
        private const val GEO_ENGLISH_FILE = "geo_locale_en.db"
        private const val GEO_SEED_MANIFEST_FILE = "geo_seed_manifest.json"
        private val SUPPORTED_LOCALES = setOf(
            "tr", "de", "fr", "es", "it", "ru", "ja", "zh", "ko", "pt",
        )
        private val CJK_FONT_PACKS = mapOf(
            "ja" to "cjk_font_ja",
            "ko" to "cjk_font_ko",
            "zh" to "cjk_font_zh",
        )
        private val CJK_FONT_FILES = mapOf(
            "cjk_font_ja" to "noto-sans-jp-variable.ttf",
            "cjk_font_ko" to "noto-sans-kr-variable.ttf",
            "cjk_font_zh" to "noto-sans-sc-variable.ttf",
        )

        private const val OFFLINE_STORAGE_CHANNEL = "com.travelarchive.app/offline_storage"
        private const val AVAILABLE_BYTES_METHOD = "availableBytes"
        private const val OFFLINE_NETWORK_CHANNEL = "com.travelarchive.app/offline_network"
        private const val CURRENT_NETWORK_METHOD = "currentNetwork"
        private const val BACKUP_FILES_CHANNEL = "com.travelarchive.app/backup_files"
        private const val SAVE_BACKUP_TO_FILES_METHOD = "saveBackupToFiles"
        private const val BACKUP_SAVE_REQUEST = 9037
        private const val PERFORMANCE_CHANNEL = "memory_map/performance"
        private const val STARTUP_MARK_METHOD = "startupMark"
        private const val STARTUP_TIMELINE_METHOD = "startupTimeline"
        private const val FIRST_USEFUL_HOME_METHOD = "firstUsefulHome"
        private const val ENABLE_WEBVIEW_DEBUGGING_METHOD = "enableWebViewDebugging"
        private const val SET_ATLAS_FRAME_RATE_MODE_METHOD = "setAtlasFrameRateMode"
        private const val GET_ATLAS_CAPABILITIES_METHOD = "getAtlasCapabilities"
        private const val OPERATION_RECOVERY_MARKER_READ_METHOD =
            "operationRecoveryMarkerRead"
        private const val OPERATION_RECOVERY_MARKER_SET_METHOD =
            "operationRecoveryMarkerSet"
        private const val OPERATION_RECOVERY_MARKER_CLEAR_METHOD =
            "operationRecoveryMarkerClear"
        private const val OPERATION_RECOVERY_PROTOCOL_READ_METHOD =
            "operationRecoveryProtocolRead"
        private const val OPERATION_RECOVERY_PROTOCOL_SET_METHOD =
            "operationRecoveryProtocolSet"
        private const val OPERATION_RECOVERY_PREFERENCES =
            "memory_map_operation_recovery"
        private const val OPERATION_RECOVERY_REQUIRED_KEY = "recovery_required"
        private const val OPERATION_RECOVERY_PROTOCOL_KEY = "protocol_initialized"
        private val ATLAS_FRAME_RATE_MODES = setOf("interactive", "autoRotate", "idle")
        private val SAFE_PERFORMANCE_MARK = Regex("^[a-z0-9_]{1,80}$")
    }
}
