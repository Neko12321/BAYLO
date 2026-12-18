package com.zegocloud.uikit.flutter.live_audio_room

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var accounts: AccountBridge? = null
    private var pendingParty: MethodChannel.Result? = null

    @Deprecated("Flutter activity result")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == 7782) {
            val result = pendingParty
            pendingParty = null
            result?.success(data?.getStringArrayListExtra("finished") ?: emptyList<String>())
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        accounts?.dispose()
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        accounts = AccountBridge(this, messenger)
        MethodChannel(messenger, "com.baylo.social/party").setMethodCallHandler { call, result ->
            if (call.method != "enter") {
                result.notImplemented()
            } else if (pendingParty != null) {
                result.error("busy", "Zaten bir masadasın.", null)
            } else {
                val intent = Intent(this, PartyActivity::class.java)
                for (field in listOf("game","name","code","title","avatar","practice")) {
                    intent.putExtra(field, call.argument<String>(field)?.take(64))
                }
                pendingParty = result
                startActivityForResult(intent, 7782)
            }
        }
        MethodChannel(messenger, "com.baylo.social/share")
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
