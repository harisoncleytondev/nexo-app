package com.example.nexo_app

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "nexo/notifications"
    private val filesChannelName = "nexo/files"
    private val storageChannelName = "nexo/storage"
    private val authPrefsName = "nexo_auth"
    private val tokenKey = "jwt_token"
    private val saveFileRequestCode = 9042
    private val notificationPermissionRequestCode = 9043
    private var pendingSaveResult: MethodChannel.Result? = null
    private var pendingSaveBytes: ByteArray? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        requestNotificationPermissionIfNeeded()
        requestBatteryOptimizationExemptionIfNeeded()
    }

    private fun requestBatteryOptimizationExemptionIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            if (!pm.isIgnoringBatteryOptimizations(packageName)) {
                val prefs = getSharedPreferences(authPrefsName, Context.MODE_PRIVATE)
                if (!prefs.getBoolean("asked_battery_opt", false)) {
                    prefs.edit().putBoolean("asked_battery_opt", true).apply()
                    try {
                        val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                            data = Uri.parse("package:$packageName")
                        }
                        startActivity(intent)
                    } catch (_: Exception) {
                    }
                }
            }
        }
    }

    private fun requestNotificationPermissionIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) {
                ActivityCompat.requestPermissions(
                    this,
                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                    notificationPermissionRequestCode
                )
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "showNow" -> {
                    val title = call.argument<String>("title") ?: "Nexo"
                    val body = call.argument<String>("body") ?: ""
                    NotificationReceiver.showNotification(this, (System.currentTimeMillis() % 100000).toInt(), title, body)
                    result.success(true)
                }
                "scheduleNotification" -> {
                    val id = call.argument<Int>("id") ?: 1001
                    val triggerAt = call.argument<Long>("triggerAtMillis") ?: System.currentTimeMillis()
                    val title = call.argument<String>("title") ?: "Nexo"
                    val body = call.argument<String>("body") ?: ""
                    NotificationReceiver.scheduleAlarm(this, id, triggerAt, title, body)
                    result.success(true)
                }
                "cancelAllNotifications" -> {
                    NotificationReceiver.cancelAllAlarms(this)
                    result.success(true)
                }
                "requestPermission" -> {
                    requestNotificationPermissionIfNeeded()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, storageChannelName).setMethodCallHandler { call, result ->
            val prefs = getSharedPreferences(authPrefsName, Context.MODE_PRIVATE)
            when (call.method) {
                "getToken" -> result.success(prefs.getString(tokenKey, null))
                "saveToken" -> {
                    val token = call.argument<String>("token")
                    if (token.isNullOrEmpty()) {
                        prefs.edit().remove(tokenKey).apply()
                    } else {
                        prefs.edit().putString(tokenKey, token).apply()
                    }
                    result.success(true)
                }
                "clearToken" -> {
                    prefs.edit().remove(tokenKey).apply()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, filesChannelName).setMethodCallHandler { call, result ->
            if (call.method == "saveFile") {
                val fileName = call.argument<String>("fileName") ?: "nexo_export"
                val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                val bytes = call.argument<ByteArray>("bytes") ?: ByteArray(0)
                pendingSaveResult?.error("CANCELLED", "Another save operation started", null)
                pendingSaveResult = result
                pendingSaveBytes = bytes
                val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = mimeType
                    putExtra(Intent.EXTRA_TITLE, fileName)
                }
                startActivityForResult(intent, saveFileRequestCode)
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == saveFileRequestCode) {
            val result = pendingSaveResult
            val bytes = pendingSaveBytes
            pendingSaveResult = null
            pendingSaveBytes = null
            if (resultCode == Activity.RESULT_OK && data?.data != null && bytes != null) {
                try {
                    contentResolver.openOutputStream(data.data!!)?.use { out ->
                        out.write(bytes)
                        out.flush()
                    }
                    result?.success(data.data.toString())
                } catch (e: Exception) {
                    result?.error("WRITE_FAILED", e.message, null)
                }
            } else {
                result?.success(null)
            }
        }
    }
}
