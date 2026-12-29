package com.faiaz.learnora

import android.os.Build
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "learnora/push_config"
        ).setMethodCallHandler { call, result ->
            if (call.method == "hasFirebaseConfig") {
                result.success(resources.getIdentifier("google_app_id", "string", packageName) != 0)
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "learnora/payment_browser"
        ).setMethodCallHandler { call, result ->
            if (call.method != "open") {
                result.notImplemented()
            } else {
                try {
                    val uri = Uri.parse(call.arguments as? String ?: "")
                    if (uri.scheme != "https" || uri.host.isNullOrBlank() || !uri.userInfo.isNullOrEmpty()) {
                        result.success(false)
                    } else {
                        startActivity(Intent(Intent.ACTION_VIEW, uri))
                        result.success(true)
                    }
                } catch (_: Exception) {
                    result.success(false)
                }
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "learnora/device_info"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getDeviceModel" -> result.success(
                    mapOf(
                        "manufacturer" to Build.MANUFACTURER,
                        "model" to Build.MODEL
                    )
                )
                else -> result.notImplemented()
            }
        }
    }
}
