package com.travelarchive.app

import android.app.Application
import android.content.Context
import android.os.Build
import android.os.Process
import android.os.SystemClock
import android.util.Log
import java.util.concurrent.ConcurrentHashMap

/**
 * Tiny process-lifetime startup clock. It intentionally performs no service or
 * plugin initialization: its only job is to put native and Dart markers on the
 * same elapsed-realtime timebase in debug/profile builds.
 */
class TravelArchiveApplication : Application() {
    override fun attachBaseContext(base: Context) {
        StartupTrace.mark("application_attach_base_context")
        super.attachBaseContext(base)
    }

    override fun onCreate() {
        StartupTrace.mark("application_on_create_begin")
        super.onCreate()
        StartupTrace.mark("application_on_create_end")
    }
}

object StartupTrace {
    private const val TAG = "MMStartup"
    private val marks = ConcurrentHashMap<String, Long>()
    private val dartElapsedMarks = ConcurrentHashMap<String, Long>()
    @Volatile private var estimatedDartMainElapsedMs: Long? = null

    private fun processStartElapsedMs(): Long =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            Process.getStartElapsedRealtime()
        } else {
            marks["application_attach_base_context"] ?: SystemClock.elapsedRealtime()
        }

    private fun processStartRequestedElapsedMs(): Long? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Process.getStartRequestedElapsedRealtime()
        } else {
            null
        }

    fun mark(name: String): Long {
        val now = SystemClock.elapsedRealtime()
        marks[name] = now
        if (BuildConfig.BUILD_TYPE != "release") {
            Log.i(TAG, "$name processMs=${now - processStartElapsedMs()} elapsedRealtimeMs=$now")
        }
        return now
    }

    fun markDart(name: String, dartElapsedMs: Long?) {
        val now = mark("dart_$name")
        if (dartElapsedMs != null && dartElapsedMs >= 0) {
            dartElapsedMarks[name] = dartElapsedMs
            // The MethodChannel hop is intentionally not hidden. This is an
            // estimate whose small positive error is the bridge latency.
            if (estimatedDartMainElapsedMs == null) {
                estimatedDartMainElapsedMs = now - dartElapsedMs
            }
        }
    }

    fun snapshot(): HashMap<String, Any> {
        val now = SystemClock.elapsedRealtime()
        val processStart = processStartElapsedMs()
        return hashMapOf<String, Any>(
            "buildType" to BuildConfig.BUILD_TYPE,
            "processStartElapsedRealtimeMs" to processStart,
            "snapshotElapsedRealtimeMs" to now,
            "snapshotProcessMs" to (now - processStart),
        ).apply {
            processStartRequestedElapsedMs()?.let { requested ->
                put("processStartRequestedElapsedRealtimeMs", requested)
                put("forkRequestToProcessStartMs", processStart - requested)
            }
            estimatedDartMainElapsedMs?.let { estimatedMain ->
                put("estimatedDartMainElapsedRealtimeMs", estimatedMain)
                put("estimatedDartMainProcessMs", estimatedMain - processStart)
            }
            dartElapsedMarks.toSortedMap().forEach { (name, value) ->
                put("dart_${name}ElapsedMs", value)
            }
            marks.toSortedMap().forEach { (name, value) ->
                put(name, value)
                put("${name}ProcessMs", value - processStart)
            }
        }
    }
}
