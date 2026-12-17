package com.zegocloud.uikit.flutter.live_audio_room

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var accounts: AccountBridge? = null
    override fun onDestroy() {
        accounts?.dispose()
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        accounts = AccountBridge(this,flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.baylo.social/share")
            .setMethodCallHandler { call, result ->
                val text = call.arguments as? String
                if (call.method != "invite" || text.isNullOrBlank()) {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val share = Intent(Intent.ACTION_SEND).apply {
                    type = "text/plain"
                    putExtra(Intent.EXTRA_TEXT, text)
                }
                try {
                    startActivity(Intent.createChooser(share, "Arkadaşlarını davet et"))
                    result.success(null)
                } catch (_: android.content.ActivityNotFoundException) {
                    result.error("unavailable", "Paylaşım açılamadı.", null)
                }
            }
    }
}
