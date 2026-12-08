package com.cricscore.app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import android.view.WindowManager
import android.os.BatteryManager
import android.content.Context
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.cricscore.app/app_settings"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "openAppSettings" -> {
                    try {
                        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                            data = Uri.fromParts("package", packageName, null)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("UNAVAILABLE", "Cannot open settings: ${e.localizedMessage}", null)
                    }
                }
                "checkCameraPermission" -> {
                    try {
                        val granted = ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.CAMERA
                        ) == PackageManager.PERMISSION_GRANTED
                        if (granted) {
                            result.success("granted")
                        } else {
                            val prefs = getSharedPreferences("cricscore_prefs", MODE_PRIVATE)
                            val requested = prefs.getBoolean("camera_permission_requested", false)
                            if (!requested) {
                                result.success("not_determined")
                            } else {
                                val shouldShowRationale = ActivityCompat.shouldShowRequestPermissionRationale(
                                    this,
                                    Manifest.permission.CAMERA
                                )
                                result.success(if (shouldShowRationale) "denied" else "permanently_denied")
                            }
                        }
                    } catch (e: Exception) {
                        result.error("ERROR", "Failed to check camera permission: ${e.localizedMessage}", null)
                    }
                }
                "markCameraPermissionRequested" -> {
                    try {
                        val prefs = getSharedPreferences("cricscore_prefs", MODE_PRIVATE)
                        prefs.edit().putBoolean("camera_permission_requested", true).apply()
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "setKeepScreenOn" -> {
                    try {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        if (enabled) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", "Failed to set keepScreenOn: ${e.localizedMessage}", null)
                    }
                }
                "getBatteryLevel" -> {
                    try {
                        val bm = getSystemService(Context.BATTERY_SERVICE) as? BatteryManager
                        val level = bm?.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY) ?: -1
                        result.success(level)
                    } catch (e: Exception) {
                        result.success(-1)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
