package com.ruvexi.ruvexi_mobile

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : FlutterActivity() {
    companion object {
        private const val LOCATION_CHANNEL = "com.ruvexi/location"
        private const val REQUEST_LOCATION_PERMISSION = 4109
        private const val FRESH_FIX_MAX_AGE_MS = 60_000L
        private const val FALLBACK_FIX_MAX_AGE_MS = 300_000L
        private const val LOCATION_TIMEOUT_MS = 12_000L
    }

    private var pendingLocationResult: MethodChannel.Result? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LOCATION_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCurrentLocation" -> handleGetCurrentLocation(result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasLocationPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val fine = checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        val coarse = checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED
        return fine || coarse
    }

    private fun handleGetCurrentLocation(result: MethodChannel.Result) {
        if (!hasLocationPermission()) {
            if (pendingLocationResult != null) {
                result.error("BUSY", "Location permission prompt is already open.", null)
                return
            }
            pendingLocationResult = result
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                requestPermissions(
                    arrayOf(
                        Manifest.permission.ACCESS_FINE_LOCATION,
                        Manifest.permission.ACCESS_COARSE_LOCATION
                    ),
                    REQUEST_LOCATION_PERMISSION
                )
            }
            return
        }
        fetchBestLocation(result)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REQUEST_LOCATION_PERMISSION) return
        val pending = pendingLocationResult ?: return
        pendingLocationResult = null
        val granted = grantResults.any { it == PackageManager.PERMISSION_GRANTED }
        if (!granted) {
            pending.error(
                "PERMISSION_DENIED",
                "Location permission is required to verify salon attendance radius.",
                null
            )
            return
        }
        fetchBestLocation(pending)
    }

    @Suppress("MissingPermission")
    private fun fetchBestLocation(result: MethodChannel.Result) {
        val lm = getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        if (lm == null) {
            result.error("UNAVAILABLE", "Location service is unavailable on this device.", null)
            return
        }

        val gpsEnabled = try { lm.isProviderEnabled(LocationManager.GPS_PROVIDER) } catch (_: Exception) { false }
        val netEnabled = try { lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER) } catch (_: Exception) { false }
        if (!gpsEnabled && !netEnabled) {
            result.error(
                "LOCATION_DISABLED",
                "Device GPS / Location is turned off. Please enable Location Services.",
                null
            )
            return
        }

        val nowMs = System.currentTimeMillis()
        val bestLast = listOfNotNull(
            try { if (gpsEnabled) lm.getLastKnownLocation(LocationManager.GPS_PROVIDER) else null } catch (_: SecurityException) { null },
            try { if (netEnabled) lm.getLastKnownLocation(LocationManager.NETWORK_PROVIDER) else null } catch (_: SecurityException) { null }
        ).minByOrNull { loc ->
            val agePenalty = (nowMs - loc.time).coerceAtLeast(0L) / 1000.0
            loc.accuracy + agePenalty
        }

        if (bestLast != null && (nowMs - bestLast.time) <= FRESH_FIX_MAX_AGE_MS && bestLast.accuracy <= 80f) {
            result.success(locationToMap(bestLast))
            return
        }

        val provider = if (gpsEnabled) LocationManager.GPS_PROVIDER else LocationManager.NETWORK_PROVIDER
        val completed = AtomicBoolean(false)
        val cancellationSignal = CancellationSignal()
        var legacyListener: LocationListener? = null

        val timeoutRunnable = Runnable {
            if (!completed.compareAndSet(false, true)) return@Runnable
            cancellationSignal.cancel()
            legacyListener?.let {
                try { lm.removeUpdates(it) } catch (_: Exception) {}
            }
            if (bestLast != null && (System.currentTimeMillis() - bestLast.time) <= FALLBACK_FIX_MAX_AGE_MS) {
                result.success(locationToMap(bestLast))
            } else {
                result.error(
                    "LOCATION_TIMEOUT",
                    "Could not get a GPS fix in time. Move near a window or check Location settings.",
                    null
                )
            }
        }

        mainHandler.postDelayed(timeoutRunnable, LOCATION_TIMEOUT_MS)

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                lm.getCurrentLocation(
                    provider,
                    cancellationSignal,
                    mainExecutor
                ) { loc ->
                    if (!completed.compareAndSet(false, true)) return@getCurrentLocation
                    mainHandler.removeCallbacks(timeoutRunnable)
                    if (loc != null) {
                        result.success(locationToMap(loc))
                    } else if (bestLast != null && (System.currentTimeMillis() - bestLast.time) <= FALLBACK_FIX_MAX_AGE_MS) {
                        result.success(locationToMap(bestLast))
                    } else {
                        result.error("LOCATION_UNAVAILABLE", "Unable to read GPS coordinates.", null)
                    }
                }
            } else {
                val listener = object : LocationListener {
                    override fun onLocationChanged(loc: Location) {
                        if (!completed.compareAndSet(false, true)) return
                        mainHandler.removeCallbacks(timeoutRunnable)
                        try { lm.removeUpdates(this) } catch (_: Exception) {}
                        result.success(locationToMap(loc))
                    }
                    @Deprecated("Deprecated in Java")
                    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
                    override fun onProviderEnabled(provider: String) {}
                    override fun onProviderDisabled(provider: String) {}
                }
                legacyListener = listener
                @Suppress("DEPRECATION")
                lm.requestSingleUpdate(provider, listener, Looper.getMainLooper())
            }
        } catch (e: SecurityException) {
            if (completed.compareAndSet(false, true)) {
                mainHandler.removeCallbacks(timeoutRunnable)
                result.error("PERMISSION_DENIED", e.message ?: "Location permission denied.", null)
            }
        } catch (e: Exception) {
            if (completed.compareAndSet(false, true)) {
                mainHandler.removeCallbacks(timeoutRunnable)
                if (bestLast != null) {
                    result.success(locationToMap(bestLast))
                } else {
                    result.error("LOCATION_ERROR", e.message ?: "Failed to read location.", null)
                }
            }
        }
    }

    private fun locationToMap(loc: Location): Map<String, Any> = mapOf(
        "latitude" to loc.latitude,
        "longitude" to loc.longitude,
        "accuracyMeters" to loc.accuracy.toDouble()
    )
}
