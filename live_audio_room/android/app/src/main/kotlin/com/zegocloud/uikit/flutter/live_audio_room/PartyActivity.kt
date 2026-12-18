package com.zegocloud.uikit.flutter.live_audio_room

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.app.AlertDialog
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.os.Bundle
import android.view.WindowManager
import android.webkit.*
import org.json.JSONObject
import java.io.ByteArrayInputStream

/** Local assets only. Remote input is data over WebRTC, never page content. */
class PartyActivity : Activity() {
    private lateinit var web: WebView
    private var question: PermissionRequest? = null
    private val finished = arrayListOf<String>()
    private val origin = "https://appassets.androidplatform.net"
    private var focused = true
    private var lastAward = -4000L
    private val params = JSONObject()

    @SuppressLint("SetJavaScriptEnabled")
    @Suppress("DEPRECATION")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        for (key in listOf("code","game","title","name","avatar","practice")) {
            params.put(key,intent.getStringExtra(key).orEmpty())
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        window.statusBarColor = Color.rgb(33,19,78)
        window.navigationBarColor = Color.rgb(33,19,78)
        web = WebView(this)
        web.setBackgroundColor(Color.rgb(33,19,78))
        web.setOnApplyWindowInsetsListener { v, insets ->
            v.setPadding(insets.systemWindowInsetLeft, insets.systemWindowInsetTop,
                insets.systemWindowInsetRight, insets.systemWindowInsetBottom)
            insets.consumeSystemWindowInsets()
        }
        web.settings.apply {
            javaScriptEnabled = true
            allowFileAccess = false
            allowContentAccess = false
            javaScriptCanOpenWindowsAutomatically = false
            mixedContentMode = WebSettings.MIXED_CONTENT_NEVER_ALLOW
            mediaPlaybackRequiresUserGesture = false
        }
        web.webViewClient = object:WebViewClient(){
            override fun shouldOverrideUrlLoading(v:WebView, req:WebResourceRequest):Boolean = true
            override fun shouldInterceptRequest(v:WebView,req:WebResourceRequest):WebResourceResponse? {
                val uri=req.url
                val path=uri.path?.removePrefix("/") ?: ""
                if (uri.scheme=="https" && uri.host=="appassets.androidplatform.net" &&
                    Regex("""[a-zA-Z0-9_-]+\.(html|css|js|webp)""").matches(path)) {
                    val kind=when(path.substringAfterLast(".")){
                        "css"->"text/css"
                        "js"->"application/javascript"
                        "webp"->"image/webp"
                        else->"text/html"
                    }
                    try { return WebResourceResponse(kind,"utf-8",assets.open("baylo/$path")) }
                    catch (_:Exception) { }
                }
                if (uri.scheme=="https" && uri.host=="0.peerjs.com") return null
                return WebResourceResponse("text/plain","utf-8",403,"Blocked",emptyMap(),ByteArrayInputStream(byteArrayOf()))
            }
        }
        web.webChromeClient=object:WebChromeClient() {
            override fun onPermissionRequest(request:PermissionRequest) {
                val r=PermissionRequest.RESOURCE_AUDIO_CAPTURE
                if(!focused || question!=null || request.origin.toString().trimEnd('/')!=origin ||
                    request.resources.toList()!=listOf(r)){
                    request.deny()
                    return
                }
                if(checkSelfPermission(Manifest.permission.RECORD_AUDIO)==PackageManager.PERMISSION_GRANTED){
                    request.grant(arrayOf(r))
                } else {
                    question=request
                    requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), 489)
                }
            }
            override fun onPermissionRequestCanceled(request:PermissionRequest) {
                if(request==question)question=null
            }
        }
        web.addJavascriptInterface(Interface(),"Baylo")
        setContentView(web)
        web.loadUrl("$origin/index.html")
    }

    override fun onRequestPermissionsResult(requestCode:Int,permissions:Array<out String>,grantResults:IntArray) {
        super.onRequestPermissionsResult(requestCode,permissions,grantResults)
        if(requestCode!=489)return
        val request=question ?: return
        question=null
        if(grantResults.firstOrNull()==PackageManager.PERMISSION_GRANTED && !isFinishing)
            request.grant(arrayOf(PermissionRequest.RESOURCE_AUDIO_CAPTURE))
        else request.deny()
    }

    private inner class Interface {
        @JavascriptInterface fun config():String = params.toString()
        @JavascriptInterface fun copy(code:String) {
            if(!code.matches(Regex("[A-Z0-9]{12}")))return
            runOnUiThread {
                val clipboard=getSystemService(CLIPBOARD_SERVICE) as ClipboardManager
                clipboard.setPrimaryClip(ClipData.newPlainText("BAYLO",code))
            }
        }
        @JavascriptInterface fun share(code:String){
            if(!code.matches(Regex("[A-Z0-9]{12}")))return
            runOnUiThread {
                val share=Intent(Intent.ACTION_SEND).apply{
                    type="text/plain"
                    putExtra(Intent.EXTRA_TEXT,"BAYLO’da Sohbet → Kodla katıl menüsünü aç. Davet kodumuz $code")
                }
                runCatching { startActivity(Intent.createChooser(share,"Masana davet et")) }
            }
        }
        @JavascriptInterface fun award(game:String){
            if(game !in setOf("draw","single","mole","song","bingo","cards","chess","ludo","yuzbir","okey"))return
            runOnUiThread {
                val now=android.os.SystemClock.elapsedRealtime()
                if(now-lastAward>=3000 && finished.size<100) {
                    lastAward=now
                    finished.add(game)
                }
            }
        }
        @JavascriptInterface fun leave(){runOnUiThread { leaveRoom() }}
    }

    private fun leaveRoom(){
        if(isFinishing)return
        web.evaluateJavascript("window.stopParty?.()",null)
        setResult(RESULT_OK,Intent().putStringArrayListExtra("finished",finished))
        finish()
    }
    @Deprecated("Activity back")
    override fun onBackPressed() {
        AlertDialog.Builder(this).setTitle(if(params.optString("practice")=="1") "Oyundan çık?" else "Sohbetten ayrıl?")
            .setMessage(if(params.optString("practice")=="1") "Antrenman kapanacak." else if(params.optString("code").isEmpty()) "Sen çıkınca masa herkes için kapanır." else "Ses ve oyun bağlantın kesilecek.")
            .setNegativeButton("Kal",null).setPositiveButton("Ayrıl"){_,_->leaveRoom()}.show()
    }
    override fun onStop(){
        focused=false
        if(::web.isInitialized)web.evaluateJavascript("window.muteForBackground?.()",null)
        super.onStop()
    }
    override fun onResume(){
        super.onResume()
        focused=true
    }
    override fun onDestroy(){
        question?.deny()
        question=null
        if(::web.isInitialized){
            web.removeJavascriptInterface("Baylo")
            web.stopLoading()
            web.destroy()
        }
        super.onDestroy()
    }
}
