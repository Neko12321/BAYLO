package com.zegocloud.uikit.flutter.live_audio_room

import android.content.Context
import com.google.firebase.FirebaseApp
import com.google.firebase.FirebaseOptions
import org.json.JSONObject
import java.io.FileNotFoundException

/**
 * A private build can supply public Firebase client settings when signing the
 * APK, after CI. Only the app's signed assets are considered, never network,
 * intents, the clipboard, shared storage or user-supplied files. Standard
 * google-services resources take precedence.
 */
internal object FirebasePreview {
    private const val ASSET = "baylo-firebase-client.json"

    data class Connection(val app: FirebaseApp?, val webId: String?, val invalid: Boolean = false)

    fun connect(context: Context): Connection {
        val application = context.applicationContext
        val configured = FirebaseApp.getApps(application).firstOrNull { it.name == FirebaseApp.DEFAULT_APP_NAME }
        val id = application.resources.getIdentifier("default_web_client_id", "string", application.packageName)
        if (configured != null && id != 0) return Connection(configured, application.getString(id))
        val raw = try {
            application.assets.open(ASSET).bufferedReader().use { it.readText() }
        } catch (_: FileNotFoundException) {
            return Connection(configured, null)
        } catch (_: Exception) {
            return Connection(null, null, true)
        }
        return try {
            val json = JSONObject(raw)
            require(json.getString("package") == application.packageName)
            val appId = json.getString("app_id")
            val project = json.getString("project_id")
            val sender = json.getString("sender_id")
            val apiKey = json.getString("api_key")
            val client = json.optString("web_id").takeIf { it.isNotBlank() }
            require(sender.all { it.isDigit() } && sender.isNotEmpty())
            require(appId.startsWith("1:" + sender + ":android:") && project.isNotBlank())
            require(apiKey.startsWith("AIza") && apiKey.length == 39)
            require(client == null || (client.startsWith(sender + "-") && client.endsWith(".apps.googleusercontent.com")))
            val opts = FirebaseOptions.Builder().setApplicationId(appId)
                .setApiKey(apiKey).setProjectId(project).setGcmSenderId(sender).build()
            val app = configured ?: FirebaseApp.initializeApp(application,opts)
            require(app.options.applicationId == appId && app.options.projectId == project)
            Connection(app, client)
        } catch (_: Exception) {
            // Never fall back to a device account on an invalid cloud build.
            Connection(null, null, true)
        }
    }
}
