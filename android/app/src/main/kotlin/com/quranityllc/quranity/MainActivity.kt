package com.quranityllc.quranity

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.util.Log

class MainActivity : FlutterActivity() {

    private val CHANNEL = "app/security"
    private val SETTINGS_CHANNEL = "quranity/app_settings"
    private val TAG = "ScreenSecurity"
    private var methodChannel: MethodChannel? = null
    private var settingsChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        Log.d(TAG, "🔒 [Android] Setting up screen security...")
        
        // App-wide: Block screenshot + screen recording
        window.setFlags(
            WindowManager.LayoutParams.FLAG_SECURE,
            WindowManager.LayoutParams.FLAG_SECURE
        )
        
        Log.d(TAG, "✅ [Android] FLAG_SECURE enabled - screenshots and recording blocked")
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        Log.d(TAG, "🔒 [Android] Configuring method channel...")
        
        // Setup method channel for runtime control
        methodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        )
        
        methodChannel?.setMethodCallHandler { call, result ->
            Log.d(TAG, "📞 [Android] Method channel call received: ${call.method}")
            
            when (call.method) {
                "enableSecure" -> {
                    window.setFlags(
                        WindowManager.LayoutParams.FLAG_SECURE,
                        WindowManager.LayoutParams.FLAG_SECURE
                    )
                    Log.d(TAG, "✅ [Android] Screen protection enabled")
                    result.success(true)
                }
                "disableSecure" -> {
                    window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    Log.d(TAG, "✅ [Android] Screen protection disabled")
                    result.success(true)
                }
                else -> {
                    Log.w(TAG, "⚠️ [Android] Method not implemented: ${call.method}")
                    result.notImplemented()
                }
            }
        }
        
        Log.d(TAG, "✅✅✅ [Android] Method channel 'app/security' created successfully! ✅✅✅")

        // App settings channel — used to open battery optimization settings
        settingsChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SETTINGS_CHANNEL
        )
        settingsChannel?.setMethodCallHandler { call, result ->
            if (call.method == "openAppSettings") {
                try {
                    val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                        data = Uri.fromParts("package", packageName, null)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(intent)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("SETTINGS_ERROR", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onResume() {
        super.onResume()
        // Ensure FLAG_SECURE is always active when app resumes
        window.setFlags(
            WindowManager.LayoutParams.FLAG_SECURE,
            WindowManager.LayoutParams.FLAG_SECURE
        )
        Log.d(TAG, "🔒 [Android] Screen protection re-enabled on resume")
    }
}
